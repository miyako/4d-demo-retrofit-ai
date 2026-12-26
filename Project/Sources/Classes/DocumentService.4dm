// Business documents. Content is assembled from the database once, stored as a snapshot and printed from it.
singleton Class constructor()

Function folder() : 4D.Folder
	If ((Storage.run#Null) && (Storage.run.exports#Null))
		return Folder(Storage.run.exports)
	End if
	return Folder(fk documents folder).folder("Retrofit")

Function kinds() : Object
	return {dossier: "Assessment dossier"; proposal: "Investment proposal"; order: "Contractor order"; change: "Change order"; verification: "Verification report"}

// Stores a document and writes its PDF. Unchanged content returns the document already issued.
Function issue($kind : Text; $refID : Integer) : Object
	var $r : Object:=cs.Db.me.atomic(This; This._issue; [$kind; $refID])
	var $pdf : Object
	If ($r.success)
		$pdf:=This.save($r.documentID)
		If ($pdf.success)
			$r.file:=$pdf.file
			$r.pages:=$pdf.pages
			$r.message:=$r.message+" "+$pdf.message
		Else
			// the document exists; only the file is missing and can be written again
			$r.message:=$r.message+" The PDF could not be written: "+$pdf.message
			$r.fileMissing:=True
		End if
	End if
	return $r

Function _issue($kind : Text; $refID : Integer) : Object
	var $snap : Object
	var $last; $d : 4D.Entity
	cs.Db.me.require(This.kinds()[$kind]#Null; "Unknown document type "+$kind+".")
	$snap:=This["_"+$kind]($refID)
	$last:=ds.IssuedDocument.query("kind = :1 and refID = :2"; $kind; $refID).orderBy("version desc").first()
	If ($last#Null)
		If (JSON Stringify($last.snapshot)=JSON Stringify($snap))
			return {documentID: $last.ID; existing: True; message: $last.number+" is unchanged."}
		End if
	End if
	$d:=cs.Db.me.create("IssuedDocument"; {number: cs.Db.me.nextNumber("DOC"); kind: $kind; title: $snap.title; propertyID: $snap.propertyID; refID: $refID; version: $last=Null ? 1 : ($last.version+1); issuedOn: cs.Clock.me.today(); snapshot: $snap})
	cs.Db.me.audit($d; "issued"; ""; "issued"; $snap.title)
	return {documentID: $d.ID; existing: False; message: $d.number+" issued."}

Function save($documentID : Integer) : Object
	var $d : 4D.Entity:=ds.IssuedDocument.get($documentID)
	If ($d=Null)
		return {success: False; message: "Choose a document."}
	End if
	return cs.PdfRenderer.new().render($d; This.folder().file($d.number+" "+This.kinds()[$d.kind]+".pdf"))

// ------------------------------------------------------------- building blocks
Function h($t : Text) : Object
	return {t: "h"; text: $t}

Function p($t : Text) : Object
	return {t: Length($t)>210 ? "p4" : "p2"; text: $t}

Function kv($l : Text; $v : Text) : Object
	return {t: "kv"; label: $l; value: $v}

Function kpi($a : Collection) : Object
	return {t: "kpi"; items: $a}

Function row($t : Text; $c : Collection) : Object
	While ($c.length<6)
		$c.push("")
	End while
	return {t: $t; cols: $c}

Function draw() : cs.Drawing
	return cs.Drawing.new(cs.Drawing.new({}).ink())

Function party($p : 4D.Entity) : Text
	return $p.client.name+"\r"+$p.client.contactName

Function address($p : 4D.Entity) : Text
	return $p.address+", "+$p.postcode+" "+$p.city

// ------------------------------------------------------------- 1. assessment dossier
Function _dossier($assessmentID : Integer) : Object
	var $a; $p; $s; $e; $x : 4D.Entity
	var $f : cs.Fmt:=cs.Fmt.me
	var $b : Collection
	var $r : Object
	var $names : Object:={wall: "Walls"; window: "Windows"; roof: "Roof"; floor: "Ground floor"; air: "Air leaks"}
	var $sum : Real
	var $u; $part : Text
	$a:=ds.Assessment.get($assessmentID)
	cs.Db.me.require($a#Null; "Issue an assessment first.")
	$p:=$a.property
	$s:=$a.survey
	$r:=$a.results
	$b:=[This.kpi([{label: "Energy band"; value: $a.band}; {label: "Primary energy"; value: $f.num($a.intensity)+" kWh/m²"}; {label: "CO₂e a year"; value: $f.tonnes($a.co2)}; {label: "Energy cost a year"; value: $f.money($a.cost)}])]
	$b.push({t: "pic"; svg: This.draw().section($r; Null; $p.storeys; 620; 420; "")})
	$b.push({t: "chart"; svg: This.draw().ladder($r; Null; 620; 110)})
	$b.push(This.h("The building"))
	$b.push(This.kv("Use and year"; $p.buildingType+", "+String($p.yearBuilt)))
	$b.push(This.kv("Size"; $f.num($p.floorArea)+" m² on "+String($p.storeys)+" storeys, "+String($p.occupants)+" occupants"))
	$b.push(This.kv("Climate"; $f.num($a.hdd)+" degree days a year. "+$p.hddSource))
	$b.push(This.kv("Heating"; $s.heatingSystem+", "+$f.dec($s.efficiency*100; 0)+" % efficient"))
	$b.push(This.kv("Air changes"; $f.dec($s.airChange; 2)+" per hour"))
	$b.push(This.h("Where the heat goes"))
	$sum:=$r.heatDemand
	$b.push(This.row("head"; ["Part"; ""; "MWh a year"; "Share"; "U-value"]))
	For each ($part; ["wall"; "window"; "roof"; "floor"; "air"])
		$u:=""
		If ($part#"air")
			$u:=$f.dec($r.uValues[$part]; 2)
		End if
		$b.push(This.row("row"; [$names[$part]; ""; $f.dec($r.losses[$part]/1000; 1); $f.dec(100*$r.losses[$part]/$sum; 0)+" %"; $u]))
	End for each
	$b.push(This.row("total"; ["Heat demand"; ""; $f.dec($sum/1000; 1); "100 %"]))
	$b.push(This.h("Survey findings"))
	$b.push(This.p("Visit "+$s.number+" by "+$s.engineer.name+", completed "+$f.day($s.completedOn)+". "+$s.notes))
	$b.push(This.row("head"; ["Element"; "Remark"; "Area m²"; "U-value"; "Condition"]))
	For each ($e; $s.elements.orderBy("ID"))
		$b.push(This.row("row"; [$e.label; $e.remark; $f.num($e.area); $f.dec($e.uValue; 2); String($e.condition)+" of 5"]))
	End for each
	$b.push(This.h("Assessment history"))
	$b.push(This.row("head"; ["Assessment"; "Issued"; "kWh/m²"; "Band"; "Model"; "Status"]))
	For each ($x; $p.assessments.query("version <= :1"; $a.version).orderBy("version"))
		$u:="superseded"
		If ($x.ID=$a.ID)
			$u:="this one"
		End if
		$b.push(This.row("row"; [$x.number; $f.day($x.issuedOn); $f.num($x.intensity); $x.band; $x.modelVersion; $u]))
	End for each
	$b.push(This.h("Method"))
	$b.push(This.p("Steady-state degree-day calculation "+$a.modelVersion+". Primary energy uses the factors in force on the issue date. The band follows the French thresholds for energy and carbon but is not a regulated certificate."))
	return {title: "Building assessment dossier"; subtitle: $p.name+", "+This.address($p); party: This.party($p); propertyID: $p.ID; blocks: $b}

// ------------------------------------------------------------- 2. investment proposal
Function _proposal($quotationID : Integer) : Object
	var $q; $p; $s; $l; $o : 4D.Entity
	var $f : cs.Fmt:=cs.Fmt.me
	var $r; $e : Object
	var $b; $rows; $steps : Collection
	var $phase; $st : Object
	$q:=ds.Quotation.get($quotationID)
	cs.Db.me.require($q#Null; "Choose a quotation.")
	cs.Db.me.require($q.status#"draft"; "Issue the quotation first.")
	$p:=$q.property
	$s:=$q.scenario
	$r:=cs.ScenarioService.me.evaluate($s)
	$b:=[This.p("We propose “"+$s.name+"”. It takes "+$p.name+" from band "+$r.before.band+" to band "+$r.after.band+", cuts metered energy by "+$f.dec($r.savingPct; 0)+" % and avoids "+$f.tonnes($r.co2Saving)+" of CO₂e every year.")]
	$b.push(This.kpi([{label: "Investment before VAT"; value: $f.money($q.netTotal)}; {label: "After assumed grant"; value: $f.money($r.net)}; {label: "Saved in year one"; value: $f.money($r.saving)}; {label: "Payback"; value: $r.payback>=99 ? "not reached" : ($f.dec($r.payback; 1)+" years")}]))
	$b.push({t: "pic"; svg: This.draw().section($r.after; $r.before; $p.storeys; 620; 420; "")})
	$b.push({t: "chart"; svg: This.draw().ladder($r.before; $r.after; 620; 118)})
	$b.push(This.h("What each measure saves"))
	$steps:=[{label: "Today"; value: $r.before.delivered/1000; kind: "total"; text: $f.num($r.before.delivered/1000); tone: "ink"}]
	For each ($st; $r.steps)
		$steps.push({label: $st.name; value: -$st.saving/1000; kind: "delta"; text: "−"+$f.num($st.saving/1000); tone: "good"})
	End for each
	$steps.push({label: "After works"; value: $r.after.delivered/1000; kind: "total"; text: $f.num($r.after.delivered/1000); tone: ""})
	$b.push({t: "chart"; svg: This.draw().waterfall($steps; 760; 238)})
	$b.push(This.p("Delivered energy in MWh a year. Measures are applied in building order, so each saving already allows for the ones before it."))
	$rows:=[]
	For each ($o; ds.Scenario.query("assessmentID = :1"; $s.assessmentID).orderBy("ID"))
		If ($o.items.length>0)
			$e:=cs.ScenarioService.me.evaluate($o)
			$rows.push({ID: $o.ID; name: $o.name; band: $e.after.band; net: $e.net; saving: $e.savingPct; co2: $e.co2Saving; npv: $e.npv; payback: $e.payback})
		End if
	End for each
	If ($rows.length>1)
		$b.push(This.h("Options compared"))
		$b.push({t: "chart"; svg: This.draw().compare($rows; $s.ID; 660; 200)})
	End if
	$b.push({t: "break"})
	$b.push(This.h("Price"))
	$b.push(This.row("head"; ["Work"; "Phase"; "Quantity"; "Unit"; "Unit price"; "Total"]))
	For each ($phase; cs.QuoteService.me.phases())
		For each ($l; $q.lines.query("phaseSeq = :1"; $phase.seq).orderBy("seq"))
			$b.push(This.row("row"; [$l.description; $phase.name; $f.num($l.quantity); $l.unit; $f.cents($l.unitCost); $f.cents(cs.QuoteService.me.lineTotal($l))]))
		End for each
	End for each
	$b.push(This.row("total"; ["Works"; ""; ""; ""; ""; $f.cents($q.worksTotal)]))
	$b.push(This.row("row"; ["Contingency, "+$f.dec($q.contingencyPct; 0)+" %"; ""; ""; ""; ""; $f.cents(Round($q.worksTotal*$q.contingencyPct/100; 2))]))
	$b.push(This.row("row"; ["Engineering and site supervision, "+$f.dec($q.feePct; 0)+" %"; ""; ""; ""; ""; $f.cents(Round($q.worksTotal*$q.feePct/100; 2))]))
	$b.push(This.row("total"; ["Total before VAT"; ""; ""; ""; ""; $f.cents($q.netTotal)]))
	$b.push(This.row("row"; ["VAT, "+$f.dec($q.vatPct; 1)+" %"; ""; ""; ""; ""; $f.cents($q.grossTotal-$q.netTotal)]))
	$b.push(This.row("total"; ["Total including VAT"; ""; ""; ""; ""; $f.cents($q.grossTotal)]))
	$b.push(This.h("Return on investment"))
	$b.push(This.kv("Assumed grant"; $f.dec($s.grantPct; 0)+" % of the investment, "+$f.money($r.grant)+". Subject to approval by the funding body."))
	$b.push(This.kv("Net present value"; $f.money($r.npv)+" over "+String($s.horizonYears)+" years at "+$f.dec($s.discountPct; 1)+" % discount"))
	$b.push(This.kv("Internal rate of return"; $r.irr<=-99 ? "not reached" : $f.pct($r.irr)))
	$b.push(This.kv("Energy price growth"; $f.dec($s.escalationPct; 1)+" % a year, assumed"))
	$b.push(This.kv("Upkeep of new systems"; $f.money($r.upkeep)+" a year"))
	$b.push(This.h("Agreement"))
	$b.push(This.p("This offer is valid until "+$f.day($q.validUntil)+". Savings are projections; after completion we compare them with metered energy, corrected for the weather, and report the result."))
	$b.push({t: "sign"; left: "For the client, date and signature"; right: "For Retrofit, date and signature"})
	return {title: "Investment proposal"; subtitle: $p.name+", "+This.address($p); party: This.party($p); propertyID: $p.ID; reference: $q.number+", version "+String($q.version); blocks: $b}

// ------------------------------------------------------------- 3. contractor order
Function _order($commitmentID : Integer) : Object
	var $c; $p; $l; $m : 4D.Entity
	var $f : cs.Fmt:=cs.Fmt.me
	var $b : Collection
	$c:=ds.Commitment.get($commitmentID)
	cs.Db.me.require($c#Null; "Choose an order.")
	cs.Db.me.require($c.status#"cancelled"; $c.number+" is cancelled.")
	$p:=$c.project.property
	$b:=[This.kpi([{label: "Order value before VAT"; value: $f.money($c.amount)}; {label: "Start"; value: $f.day($c.startOn)}; {label: "Finish"; value: $f.day($c.endOn)}; {label: "Phase"; value: String($c.phase.seq)+" of "+String($c.project.phases.length)}])]
	$b.push(This.h("Order"))
	$b.push(This.kv("Contractor"; $c.contractor.name+", "+$c.contractor.city+", attention "+$c.contractor.contactName))
	$b.push(This.kv("Site"; $p.name+", "+This.address($p)))
	$b.push(This.kv("Project"; $c.project.number+", managed by "+$c.project.manager.name))
	$b.push(This.kv("Trade"; $c.contractor.trade+"; insured until "+$f.day($c.contractor.insuredUntil)))
	$b.push(This.h("Scope: "+$c.phase.name))
	$b.push(This.row("head"; ["Work"; ""; "Quantity"; "Unit"]))
	For each ($l; $c.project.quotation.lines.query("phaseSeq = :1"; $c.phase.seq).orderBy("seq"))
		$b.push(This.row("row"; [$l.description; ""; $f.num($l.quantity); $l.unit]))
	End for each
	If ($c.phase.reservations.query("status # :1"; "released").length>0)
		$b.push(This.h("Material supplied by Retrofit"))
		$b.push(This.row("head"; ["Material"; ""; "Quantity"; "Unit"]))
		For each ($m; $c.phase.reservations.query("status # :1"; "released"))
			$b.push(This.row("row"; [$m.material.name; ""; $f.num($m.quantity); $m.material.unit]))
		End for each
	End if
	$b.push(This.h("Terms"))
	$b.push(This.p("The order value is fixed. Extra work needs a change order approved in writing before it starts. Invoices state the order number "+$c.number+" and cannot exceed the order value. Insurance must stay valid until the work is finished."))
	$b.push({t: "sign"; left: "For the contractor, date and signature"; right: "For Retrofit, date and signature"})
	return {title: "Contractor order"; subtitle: $c.phase.name+", "+$p.name; party: $c.contractor.name+"\r"+$c.contractor.contactName; propertyID: $p.ID; reference: $c.number; blocks: $b}

// ------------------------------------------------------------- 4. change order
Function _change($changeID : Integer) : Object
	var $o; $p; $who : 4D.Entity
	var $f : cs.Fmt:=cs.Fmt.me
	var $b : Collection
	$o:=ds.ChangeOrder.get($changeID)
	cs.Db.me.require($o#Null; "Choose a change order.")
	$p:=$o.project.property
	$who:=ds.Staff.get($o.decidedByID)
	$b:=[This.kpi([{label: "Price to client"; value: $f.money($o.clientImpact)}; {label: "Cost"; value: $f.money($o.costImpact)}; {label: "Delay"; value: String($o.daysImpact)+" days"}; {label: "Status"; value: $o.status}])]
	$b.push(This.h($o.title))
	$b.push(This.p($o.reason))
	$b.push(This.kv("Project"; $o.project.number+", "+$o.project.name))
	$b.push(This.kv("Phase"; $o.phase.name))
	$b.push(This.kv("Raised"; $f.day($o.raisedOn)))
	$b.push(This.kv("Decided"; $who=Null ? "Open" : ($f.day($o.decidedOn)+" by "+$who.name)))
	$b.push({t: "sign"; left: "For the client, date and signature"; right: "For Retrofit, date and signature"})
	return {title: "Change order"; subtitle: $p.name; party: This.party($p); propertyID: $p.ID; reference: $o.number; blocks: $b}

// ------------------------------------------------------------- 5. verification report
Function _verification($projectID : Integer) : Object
	var $p; $b4 : 4D.Entity
	var $f : cs.Fmt:=cs.Fmt.me
	var $v; $m : Object
	var $b : Collection
	$p:=ds.Project.get($projectID)
	cs.Db.me.require(($p#Null) && ($p.status="completed"); "Only a completed project can be verified.")
	$v:=cs.PerformanceService.me.verify($p)
	cs.Db.me.require($v.months>=3; "Verification needs at least three full months of meter readings.")
	$b4:=$p.property
	$b:=[This.p($v.verdict="confirmed" ? ("The meters confirm the projection for "+$b4.name+". Corrected for the weather, the building used "+$f.dec(Abs($v.gapPct); 1)+" % "+($v.gapPct>0 ? "more" : "less")+" energy than projected over "+String($v.months)+" months.") : ($b4.name+" uses "+$f.dec($v.gapPct; 1)+" % more energy than projected over "+String($v.months)+" months, after correction for the weather. We recommend a follow-up visit to check heating controls, ventilation settings and occupancy."))]
	$b.push(This.kpi([{label: "Metered"; value: $f.energy($v.actual)}; {label: "Projected"; value: $f.energy($v.expected)}; {label: "Gap"; value: $f.pct($v.gapPct)}; {label: "Promised saving achieved"; value: $f.dec($v.realisedPct; 0)+" %"}]))
	$b.push({t: "chart"; svg: This.draw().monthly($v.series; 900; 280)})
	$b.push(This.h("Works"))
	$b.push(This.kv("Project"; $p.number+", completed "+$f.day($p.completedOn)))
	$b.push(This.kv("Scenario"; $p.quotation.scenario.name+", band "+$v.evaluation.before.band+" to "+$v.evaluation.after.band))
	$b.push(This.h("Monthly readings"))
	$b.push(This.row("head"; ["Month"; "Degree days"; "Metered"; "Projected"; "Difference"; "Without works"]))
	For each ($m; $v.series)
		$b.push(This.row("row"; [$f.periodLabel($m.period); $f.num($m.hdd); $f.num($m.actual); $f.num($m.expected); $f.dec(100*($m.actual-$m.expected)/$m.expected; 0)+" %"; $f.num($m.baseline)]))
	End for each
	$b.push(This.row("total"; ["Total, kWh"; ""; $f.num($v.actual); $f.num($v.expected); $f.dec($v.gapPct; 1)+" %"; $f.num($v.baseline)]))
	$b.push(This.h("Method"))
	$b.push(This.p("The weather-dependent share of the projection is scaled by the degree days of each month. A gap above "+$f.dec(cs.PerformanceService.me.tolerance(); 0)+" % counts as under-performance."))
	return {title: "Performance verification report"; subtitle: $b4.name+", "+This.address($b4); party: This.party($b4); propertyID: $b4.ID; reference: $p.number; blocks: $b}
