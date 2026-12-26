// Quotations: versions, issue, decision, and the conversion of an accepted offer into a project.
singleton Class constructor()

Function phases() : Collection
	return [{seq: 1; name: "Site set-up"; trade: "Site works"}; {seq: 2; name: "Insulation"; trade: "Insulation"}; {seq: 3; name: "Windows and airtightness"; trade: "Joinery"}; {seq: 4; name: "Heating, ventilation, solar"; trade: "Building services"}; {seq: 5; name: "Commissioning"; trade: "Commissioning"}]

Function create($scenarioID : Integer) : Object
	return cs.Db.me.atomic(This; This._create; [$scenarioID])

Function _create($scenarioID : Integer) : Object
	var $db : cs.Db:=cs.Db.me
	var $s; $q; $item : 4D.Entity
	var $r; $rate : Object
	var $n : Integer
	$s:=ds.Scenario.get($scenarioID)
	$db.require($s#Null; "Choose a scenario.")
	$db.require(["draft"; "quoted"].indexOf($s.status)>=0; $s.number+" is "+$s.status+".")
	$db.require($s.assessment.status="issued"; "This scenario is based on a superseded assessment. Create a new one from the current assessment.")
	$db.require($s.items.length>0; "The scenario has no measures to quote.")
	$db.require(ds.Quotation.query("scenarioID = :1 and status = :2"; $s.ID; "draft").length=0; "There is already a draft quotation for this scenario.")
	$r:=cs.ScenarioService.me.evaluate($s)
	$rate:=cs.ScenarioService.me.rates()
	$q:=$db.create("Quotation"; {number: $db.nextNumber("QUO"); propertyID: $s.propertyID; scenarioID: $s.ID; version: $s.quotations.length+1; status: "draft"; createdOn: cs.Clock.me.today(); contingencyPct: $rate.contingency; feePct: $rate.fee; vatPct: $rate.vat})
	$n:=1
	This._line($q; $n; 1; 0; "Site set-up, access and protection"; 1; "lot"; Round($r.measures*$rate.setup/100; 2))
	For each ($item; $s.items.orderBy("seq"))
		$n+=1
		This._line($q; $n; $item.measure.phaseSeq; $item.measureID; $item.measure.name; $item.quantity; $item.measure.unit; $item.unitCost)
	End for each
	This._line($q; $n+1; 5; 0; "Commissioning, metering and handover"; 1; "lot"; Round($r.measures*$rate.commissioning/100; 2))
	This._total($q)
	If ($s.status="draft")
		$db.move($s; ["draft"]; "quoted"; $q.number)
	End if
	$db.audit($q; "created"; ""; "draft"; cs.Fmt.me.cents($q.netTotal)+" net")
	return {quotationID: $q.ID; message: $q.number+" drafted: "+cs.Fmt.me.money($q.netTotal)+" before VAT."}

Function _line($q : 4D.Entity; $seq : Integer; $phase : Integer; $measureID : Integer; $text : Text; $qty : Real; $unit : Text; $cost : Real)
	cs.Db.me.create("QuotationLine"; {quotationID: $q.ID; measureID: $measureID; seq: $seq; phaseSeq: $phase; description: $text; quantity: $qty; unit: $unit; unitCost: $cost})

Function lineTotal($l : 4D.Entity) : Real
	return Round($l.quantity*$l.unitCost; 2)

Function _total($q : 4D.Entity)
	var $l : 4D.Entity
	var $sum : Real
	For each ($l; $q.lines)
		$sum+=This.lineTotal($l)
	End for each
	$q.worksTotal:=Round($sum; 2)
	$q.netTotal:=Round($sum+Round($sum*$q.contingencyPct/100; 2)+Round($sum*$q.feePct/100; 2); 2)
	$q.grossTotal:=Round($q.netTotal*(1+($q.vatPct/100)); 2)
	cs.Db.me.save($q)

Function issue($quotationID : Integer) : Object
	return cs.Db.me.atomic(This; This._issue; [$quotationID])

Function _issue($quotationID : Integer) : Object
	var $q; $old : 4D.Entity
	$q:=ds.Quotation.get($quotationID)
	cs.Db.me.require($q#Null; "Choose a quotation.")
	cs.Db.me.require($q.netTotal>0; "An empty quotation cannot be issued.")
	For each ($old; ds.Quotation.query("scenarioID = :1 and status = :2"; $q.scenarioID; "issued"))
		cs.Db.me.move($old; ["issued"]; "superseded"; "Replaced by "+$q.number)
	End for each
	$q.issuedOn:=cs.Clock.me.today()
	$q.validUntil:=$q.issuedOn+60
	cs.Db.me.move($q; ["draft"]; "issued"; "Valid until "+cs.Fmt.me.day($q.validUntil))
	return {quotationID: $q.ID; message: $q.number+" issued, valid until "+cs.Fmt.me.day($q.validUntil)+"."}

Function decline($quotationID : Integer; $why : Text) : Object
	return cs.Db.me.atomic(This; This._decline; [$quotationID; $why])

Function _decline($quotationID : Integer; $why : Text) : Object
	var $q : 4D.Entity:=ds.Quotation.get($quotationID)
	cs.Db.me.require($q#Null; "Choose a quotation.")
	$q.decidedOn:=cs.Clock.me.today()
	cs.Db.me.move($q; ["issued"]; "declined"; $why)
	cs.Db.me.move($q.scenario; ["quoted"]; "declined"; $why)
	return {message: $q.number+" is declined."}

// Marks offers past their validity date. Runs at start-up and can be repeated safely.
Function expire() : Integer
	var $q : 4D.Entity
	var $n : Integer
	For each ($q; ds.Quotation.query("status = :1 and validUntil < :2"; "issued"; cs.Clock.me.today()))
		cs.Db.me.move($q; ["issued"]; "expired"; "Validity ended "+cs.Fmt.me.day($q.validUntil))
		$n+=1
	End for each
	return $n

Function accept($quotationID : Integer; $managerID : Integer) : Object
	return cs.Db.me.atomic(This; This._accept; [$quotationID; $managerID])

// One transaction: decision, rival offers, project, phases and material reservations. Accepting twice returns the same project.
Function _accept($quotationID : Integer; $managerID : Integer) : Object
	var $db : cs.Db:=cs.Db.me
	var $q; $p; $other; $l; $ph; $bom; $s : 4D.Entity
	var $phase : Object
	var $lines : 4D.EntitySelection
	var $start; $end : Date
	var $budget : Real
	var $weeks; $short : Integer
	$q:=ds.Quotation.get($quotationID)
	$db.require($q#Null; "Choose a quotation.")
	If ($q.status="accepted")
		return {projectID: $q.projects.first().ID; message: $q.number+" was already accepted."; existing: True}
	End if
	$db.require($q.status="issued"; $q.number+" is "+$q.status+"; only an issued quotation can be accepted.")
	$db.require($q.validUntil>=cs.Clock.me.today(); $q.number+" expired on "+cs.Fmt.me.day($q.validUntil)+".")
	$db.require(ds.Staff.get($managerID)#Null; "Choose a project manager.")
	$db.require(ds.Project.query("propertyID = :1 and status in :2"; $q.propertyID; ["planned"; "onSite"]).length=0; "This building already has a live project.")
	$q.decidedOn:=cs.Clock.me.today()
	$db.move($q; ["issued"]; "accepted"; cs.Fmt.me.cents($q.netTotal))
	$s:=$q.scenario
	$db.move($s; ["quoted"]; "accepted"; $q.number)
	For each ($other; ds.Quotation.query("propertyID = :1 and status in :2 and ID # :3"; $q.propertyID; ["draft"; "issued"]; $q.ID))
		$db.move($other; ["draft"; "issued"]; "superseded"; "Client chose "+$q.number)
	End for each
	$start:=cs.Clock.me.today()+21
	$p:=$db.create("Project"; {number: $db.nextNumber("PRJ"); propertyID: $q.propertyID; quotationID: $q.ID; managerID: $managerID; name: $q.property.name+" — "+$s.name; status: "planned"; startOn: $start; contractValue: $q.netTotal})
	For each ($phase; This.phases())
		$lines:=$q.lines.query("phaseSeq = :1"; $phase.seq)
		If ($lines.length>0)
			$budget:=0
			For each ($l; $lines)
				$budget+=This.lineTotal($l)
			End for each
			$weeks:=Int($budget/40000)+2
			$weeks:=$weeks>9 ? 9 : $weeks
			$end:=$start+($weeks*7)-1
			$ph:=$db.create("Phase"; {projectID: $p.ID; seq: $phase.seq; name: $phase.name; trade: $phase.trade; status: "planned"; plannedStart: $start; plannedEnd: $end; budget: Round($budget; 2)})
			$start:=$end+1
			For each ($l; $lines.query("measureID > 0"))
				For each ($bom; $l.measure.materials)
					$short+=cs.StockService.me._reserve($bom.materialID; $ph; Round($l.quantity*$bom.qtyPerUnit; 1))
				End for each
			End for each
		End if
	End for each
	$p.plannedEnd:=$end
	$db.save($p)
	$db.audit($p; "created"; ""; "planned"; "From "+$q.number)
	return {projectID: $p.ID; existing: False; message: $p.number+" created with "+String($p.phases.length)+" phases."+($short>0 ? (" "+String($short)+" material line(s) are short.") : "")}
