// Automated acceptance tests. Test_Run executes them headless on a brand-new data file.
property lines : Collection
property group : Text

Class constructor()
	This.lines:=[]

Function ok($name : Text; $good : Boolean; $detail : Text)
	This.lines.push(($good ? "PASS " : "FAIL ")+This.group+" / "+$name+($good || ($detail="") ? "" : ("  ["+$detail+"]")))

Function near($name : Text; $value : Real; $expected : Real; $tolerance : Real)
	This.ok($name; Abs($value-$expected)<=$tolerance; String($value)+" instead of "+String($expected))

// A service call that must be refused, for the stated reason.
Function refused($name : Text; $r : Object; $because : Text)
	This.ok($name; Not($r.success) && (Position($because; String($r.message))>0); String($r.message))

Function run() : Collection
	var $g : Text
	For each ($g; ["energy"; "finance"; "seed"; "surveys"; "scenarios"; "quotations"; "projects"; "registry"; "contractors"; "stock"; "invoices"; "changes"; "performance"; "api"; "search"; "documents"; "preferences"; "rollback"; "tour"; "reset"])
		This.group:=$g
		Try
			This["_"+$g]()
		Catch
			This.ok("runs without error"; False; cs.Db.me.why()+" "+JSON Stringify(Last errors))
		End try
	End for each
	return This.lines

Function property($code : Text) : 4D.Entity
	return ds.Property.query("code = :1"; $code).first()

Function firm($code : Text) : 4D.Entity
	return ds.Contractor.query("code = :1"; $code).first()

// ------------------------------------------------------------- calculations, checked against hand results
Function box() : Object
	return cs.EnergyModel.me.state({floorArea: 100; storeyHeight: 2.5; hdd: 2500; airChange: 0.5; efficiency: 0.8; fuel: "gas"; elements: [{kind: "wall"; label: "Wall"; area: 100; uValue: 1}]})

Function tariff() : Object
	return {gas: {price: 0.1; co2: 0.2; primary: 1}; electricity: {price: 0.2; co2: 0.1; primary: 2}}

Function _energy()
	var $m : cs.EnergyModel:=cs.EnergyModel.me
	var $r; $s : Object
	var $st : Object
	var $sum : Real
	$r:=$m.compute(This.box(); This.tariff())
	This.near("wall loss 100 W/K × 45"; $r.losses.wall; 4500; 0.001)
	This.near("air loss 42.5 W/K × 45"; $r.losses.air; 1912.5; 0.001)
	This.near("heating after boiler losses"; $r.heating; 8015.625; 0.001)
	This.near("delivered energy"; $r.delivered; 12165.625; 0.001)
	This.near("primary energy per m²"; $r.intensity; 135.65625; 0.0001)
	This.near("carbon"; $r.co2; 2293.125; 0.001)
	This.near("cost"; $r.cost; 1356.5625; 0.001)
	This.ok("band C"; $r.band="C"; $r.band)
	This.ok("limits belong to the worse band"; ($m.band(69.9; 1)="A") && ($m.band(70; 1)="B") && ($m.band(419.9; 1)="F") && ($m.band(420; 1)="G"); "")
	This.ok("carbon can decide the band"; $m.band(10; 40)="D"; $m.band(10; 40))
	$s:=This.box()
	$m.apply($s; {effect: "wall"; targetValue: 0.2; quantity: 50})
	This.near("half the wall insulated"; $m.uValue($s; "wall"); 0.6; 0.0001)
	$m.apply($s; {effect: "wall"; targetValue: 3; quantity: 100})
	This.near("a measure never makes an element worse"; $m.uValue($s; "wall"); 0.6; 0.0001)
	$r:=$m.sequence(This.box(); [{code: "a"; name: "Wall"; effect: "wall"; targetValue: 0.2; quantity: 100}; {code: "b"; name: "Pump"; effect: "plant"; targetValue: 3; fuel: "electricity"; quantity: 5}; {code: "c"; name: "Solar"; effect: "pv"; targetValue: 1000; quantity: 50}]; This.tariff())
	For each ($st; $r.steps)
		$sum+=$st.saving
	End for each
	This.near("step savings add up to the total"; $sum; $r.before.delivered-$r.after.delivered; 0.001)
	This.near("solar covers at most 40 % of electricity"; $r.after.solarUsed; ($r.after.delivered+$r.after.solarUsed)*0.4; 0.001)
	This.ok("the state passed in is not changed"; $m.uValue(This.box(); "wall")=1; "")
	$r:=$m.compute(This.box(); This.tariff())
	This.near("twelve average months make one year"; 12*$m.month($r; 2400; 200); $r.delivered; 0.001)
	This.near("a month without heating keeps the base load"; $m.month($r; 2400; 0); ($r.delivered-$r.heating)/12; 0.001)

Function _finance()
	var $f : cs.FinanceModel:=cs.FinanceModel.me
	This.near("net present value"; $f.npv(1000; 500; 0; 0; 10; 3); 243.426; 0.001)
	This.near("payback"; $f.payback(1000; 500; 0; 0); 2; 0.0001)
	This.near("payback inside a year"; $f.payback(1000; 400; 0; 0); 2.5; 0.0001)
	This.near("rate of return"; $f.irr(1000; 500; 0; 0; 3); 23.3752; 0.001)
	This.near("value is zero at the rate of return"; $f.npv(1000; 500; 20; 2; $f.irr(1000; 500; 20; 2; 5); 5); 0; 0.01)
	This.ok("savings below upkeep never pay back"; ($f.payback(1000; 50; 60; 0)=99) && ($f.irr(1000; 50; 60; 0; 20)=-99); "")

// ------------------------------------------------------------- sample data
Function _seed()
	var $names : Collection:=["Property"; "Survey"; "Assessment"; "Scenario"; "Quotation"; "Project"; "Phase"; "Commitment"; "Invoice"; "ChangeOrder"; "Reservation"; "MeterReading"]
	var $e; $ph; $l : 4D.Entity
	var $n : Text
	var $sum : Real
	var $bad : Collection:=[]
	This.ok("fourteen buildings, six clients, nine firms"; (ds.Property.all().length=14) && (ds.Client.all().length=6) && (ds.Contractor.all().length=9); "")
	For each ($n; $names)
		If (ds[$n].all().length=0)
			$bad.push($n)
		End if
	End for each
	This.ok("every main table has records"; $bad.length=0; $bad.join(", "))
	$bad:=[]
	For each ($e; ds.Quotation.all())
		$sum:=0
		For each ($l; $e.lines)
			$sum+=cs.QuoteService.me.lineTotal($l)
		End for each
		If (Abs($sum-$e.worksTotal)>0.005)
			$bad.push($e.number)
		End if
	End for each
	This.ok("quotation totals equal their lines"; $bad.length=0; $bad.join(", "))
	$bad:=[]
	For each ($e; ds.Project.all())
		If ($e.phases.length#5) || (Abs($e.phases.sum("budget")-$e.quotation.worksTotal)>0.05)
			$bad.push($e.number+" "+String($e.phases.sum("budget")))
		End if
	End for each
	This.ok("phase budgets add up to the works"; $bad.length=0; $bad.join(", "))
	$bad:=[]
	For each ($ph; ds.Phase.all())
		If (cs.ProjectService.me.committed($ph)>(cs.ProjectService.me.allowance($ph)+0.005))
			$bad.push($ph.project.number+" "+$ph.name)
		End if
	End for each
	This.ok("no phase is ordered beyond its budget"; $bad.length=0; $bad.join(", "))
	$bad:=[]
	For each ($e; ds.Material.all())
		If (($e.stockQty<0) || (Abs($e.movements.sum("quantity")-$e.stockQty)>0.005))
			$bad.push($e.name)
		End if
	End for each
	This.ok("stock equals the sum of its movements"; $bad.length=0; $bad.join(", "))
	$bad:=[]
	For each ($e; ds.Commitment.query("status = :1"; "committed"))
		If (cs.ProjectService.me.overlaps($e.contractorID; $e.startOn; $e.endOn; $e.ID)>=$e.contractor.maxParallel)
			$bad.push($e.number)
		End if
	End for each
	This.ok("no contractor is over capacity"; $bad.length=0; $bad.join(", "))
	This.ok("one current assessment per building"; ds.Assessment.query("status = :1"; "issued").length=ds.Assessment.query("status = :1"; "issued").distinct("propertyID").length; "")
	This.ok("nine exceptions of nine kinds"; cs.PerformanceService.me.exceptions().distinct("kind").length=9; cs.PerformanceService.me.exceptions().extract("kind").join(", "))
	This.ok("a second start adds nothing"; cs.Seeder.new().ensure().seeded=False; "")

// ------------------------------------------------------------- workflow
Function _surveys()
	var $p : 4D.Entity:=This.property("LYO-TIL")
	var $s : 4D.Entity:=$p.surveys.first()
	var $svc : cs.SurveyService:=cs.SurveyService.me
	var $data; $r : Object
	var $version : Integer
	$data:={airChange: $s.airChange; heatingSystem: $s.heatingSystem; fuel: $s.fuel; efficiency: $s.efficiency; notes: $s.notes; elements: $s.elements.toCollection("ID,area,uValue,condition")}
	This.refused("one open survey per building"; $svc.schedule({propertyID: $p.ID; engineerID: ds.Staff.query("role = :1"; "Energy engineer").first().ID; on: !2027-02-01!}); "already has an open survey")
	This.refused("an open survey cannot be assessed"; $svc.assess($s.ID); "Complete a survey")
	$data.efficiency:=0.1
	This.refused("impossible efficiency"; $svc.record($s.ID; $data; True); "efficiency")
	$data.efficiency:=0.79
	$data.elements[0].uValue:=9
	This.refused("impossible U-value"; $svc.record($s.ID; $data; True); "U-value")
	This.ok("a refused survey stays open"; ds.Survey.get($s.ID).status="inProgress"; ds.Survey.get($s.ID).status)
	$data.elements[0].uValue:=1.69
	This.ok("complete survey"; $svc.record($s.ID; $data; True).success; "")
	This.refused("a completed survey is frozen"; $svc.record($s.ID; $data; True); "cannot be changed")
	$r:=$svc.assess($s.ID)
	This.ok("issue assessment"; $r.success; String($r.message))
	$version:=$svc.current($p.ID).version
	$r:=$svc.assess($s.ID)
	This.ok("the same facts give the same assessment"; $r.existing && ($p.assessments.length=1); String($r.message))
	$p:=ds.Property.get($p.ID)
	$p.hdd:=2134
	$p.save()
	$r:=$svc.assess($s.ID)
	This.ok("new climate data supersedes the old assessment"; ($svc.current($p.ID).version=($version+1)) && ($p.assessments.query("status = :1"; "superseded").length=1); "")
	This.ok("saved result equals a new calculation"; Abs($svc.current($p.ID).delivered-cs.EnergyModel.me.compute($svc.stateOf(ds.Survey.get($s.ID); $p.hdd); $svc.prices(cs.Clock.me.today())).delivered)<0.01; "")

Function _scenarios()
	var $svc : cs.ScenarioService:=cs.ScenarioService.me
	var $p : 4D.Entity:=This.property("LYO-TIL")
	var $r; $a; $b : Object
	var $s; $m : 4D.Entity
	This.refused("needs an assessment"; $svc.create(This.property("BOU-MAI").ID+9999; "x"; []); "assessment")
	$r:=$svc.create($p.ID; "Test deep"; ["WALL-EXT"; "ROOF-INS"; "WIN-DBL"; "AIRTIGHT"; "MVHR"; "HEATPUMP"])
	This.ok("create"; $r.success; String($r.message))
	$s:=ds.Scenario.get($r.scenarioID)
	This.refused("name is unique"; $svc.create($p.ID; "Test deep"; []); "already a scenario")
	$m:=ds.Measure.query("code = :1"; "WIN-TRI").first()
	$svc.toggle($s.ID; $m.ID)
	This.ok("rival measures replace each other"; $s.items.query("measure.effect = :1"; "window").length=1; "")
	var $net : Real:=$svc.evaluate(ds.Scenario.get($s.ID)).investment
	$svc.toggle($s.ID; ds.Measure.query("code = :1"; "WIN-DBL").first().ID)
	$svc.toggle($s.ID; $m.ID)
	This.near("switching a measure there and back changes nothing"; $svc.evaluate(ds.Scenario.get($s.ID)).investment; $net; 0.01)
	$s:=ds.Scenario.get($s.ID)
	var $before : Real:=$s.items.query("measure.effect = :1"; "plant").first().quantity
	$svc.toggle($s.ID; ds.Measure.query("code = :1"; "WALL-EXT").first().ID)
	$s.reload()
	This.ok("the heat pump grows when insulation is removed"; $s.items.query("measure.effect = :1"; "plant").first().quantity>$before; "")
	This.refused("quantity above zero"; $svc.setQuantity($s.ID; $m.ID; 0); "greater than zero")
	This.refused("grant limit"; $svc.assume($s.ID; {grantPct: 95; discountPct: 3; escalationPct: 3; horizonYears: 25}); "grant")
	$a:=$svc.evaluate($s)
	This.near("investment is works, contingency and fee"; $a.investment; Round($a.works*1.16; 2); 0.02)
	This.near("grant"; $a.net; $a.investment*(1-($s.grantPct/100)); 0.02)
	$b:=$svc.duplicate($s.ID)
	This.ok("a duplicate gives the same result"; Abs($svc.evaluate(ds.Scenario.get($b.scenarioID)).npv-$a.npv)<0.01; "")

Function _quotations()
	var $svc : cs.QuoteService:=cs.QuoteService.me
	var $p : 4D.Entity:=This.property("LYO-TIL")
	var $s : 4D.Entity:=$p.scenarios.query("name = :1"; "Test deep").first()
	var $s2 : 4D.Entity:=$p.scenarios.query("name = :1"; "Test deep 2").first()
	var $r; $first : Object
	var $q; $rival : 4D.Entity
	var $pm : Integer:=ds.Staff.query("role = :1"; "Project manager").first().ID
	var $projects; $res : Integer
	$r:=$svc.create($s.ID)
	$q:=ds.Quotation.get($r.quotationID)
	This.near("total equals the scenario investment"; $q.netTotal; cs.ScenarioService.me.evaluate($s).investment; 0.1)
	This.near("VAT 5.5 %"; $q.grossTotal; Round($q.netTotal*1.055; 2); 0.01)
	This.refused("one draft per scenario"; $svc.create($s.ID); "already a draft")
	This.refused("a draft cannot be accepted"; $svc.accept($q.ID; $pm); "only an issued")
	This.ok("issue"; $svc.issue($q.ID).success; "")
	$q.reload()
	This.refused("no second issue"; $svc.issue($q.ID); "cannot become")
	This.refused("a quoted scenario is frozen"; cs.ScenarioService.me.toggle($s.ID; ds.Measure.all().first().ID); "frozen")
	$rival:=ds.Quotation.get($svc.create($s2.ID).quotationID)
	$svc.issue($rival.ID)
	cs.Clock.me.pretend($q.validUntil+1)
	This.refused("an expired offer cannot be accepted"; $svc.accept($q.ID; $pm); "expired")
	cs.Clock.me.release()
	$projects:=ds.Project.all().length
	$first:=$svc.accept($q.ID; $pm)
	This.ok("accept"; $first.success; String($first.message))
	$res:=ds.Reservation.all().length
	$r:=$svc.accept($q.ID; $pm)
	This.ok("accepting twice creates one project"; ($r.projectID=$first.projectID) && (ds.Project.all().length=($projects+1)) && (ds.Reservation.all().length=$res); "")
	This.refused("the rival offer is closed"; $svc.accept($rival.ID; $pm); "only an issued")
	This.ok("five phases in sequence"; This._ordered(ds.Project.get($first.projectID)); "")

Function _ordered($p : 4D.Entity) : Boolean
	var $ph : 4D.Entity
	var $end : Date
	var $good : Boolean:=$p.phases.length=5
	For each ($ph; $p.phases.orderBy("seq"))
		$good:=$good && ($ph.plannedStart>$end) && ($ph.plannedEnd>=$ph.plannedStart)
		$end:=$ph.plannedEnd
	End for each
	return $good

Function live() : 4D.Entity
	return This.property("LYO-TIL").projects.query("status in :1"; ["planned"; "onSite"]).first()

Function phase($seq : Integer) : 4D.Entity
	return This.live().phases.query("seq = :1"; $seq).first()

Function _contractors()
	var $svc : cs.ProjectService:=cs.ProjectService.me
	var $ph : 4D.Entity:=This.phase(1)
	var $r : Object
	var $f : 4D.Entity
	This.refused("wrong trade"; $svc.commit({phaseID: $ph.ID; contractorID: This.firm("ISO").ID; amount: 100}); "not Site works")
	This.refused("no free crew"; $svc.commit({phaseID: $ph.ID; contractorID: This.firm("ECH").ID; amount: 100}); "no free crew")
	This.refused("beyond the budget"; $svc.commit({phaseID: $ph.ID; contractorID: This.firm("ALP").ID; amount: $ph.budget+0.01}); "budget is free")
	$f:=This.firm("ALP")
	$f.insuredUntil:=$ph.plannedEnd-1
	$f.save()
	This.refused("insurance ends too early"; $svc.commit({phaseID: $ph.ID; contractorID: $f.ID; amount: 100}); "insured only until")
	$f.insuredUntil:=$ph.plannedEnd
	$f.save()
	$r:=$svc.commit({phaseID: $ph.ID; contractorID: $f.ID; amount: $ph.budget-1000})
	This.ok("insurance to the last day is enough"; $r.success; String($r.message))
	This.refused("no duplicate order"; $svc.commit({phaseID: $ph.ID; contractorID: $f.ID; amount: 100}); "already has an order")

Function _registry()
	var $svc : cs.RegistryService:=cs.RegistryService.me
	var $f : 4D.Entity:=This.firm("ECH")
	var $r : Object
	var $data : Object
	This.refused("client needs a contact"; $svc.saveClient({name: "New Owner"; contactName: ""; email: ""}); "contact person")
	This.refused("incomplete e-mail"; $svc.saveClient({name: "New Owner"; contactName: "A B"; email: "a@b"}); "e-mail")
	$r:=$svc.saveClient({name: "New Owner"; contactName: "A B"; email: "a@example.org"; phone: ""; segment: "Health"; city: "Lyon"})
	This.ok("new client"; $r.success && (ds.Client.get($r.clientID).code#""); String($r.message))
	This.refused("no second client of that name"; $svc.saveClient({name: "New Owner"; contactName: "A B"; email: ""}); "already a client")
	$data:={name: $f.name; trade: "Joinery"; contactName: $f.contactName; city: $f.city; insuredUntil: $f.insuredUntil; maxParallel: 1}
	This.refused("a firm with orders keeps its trade"; $svc.saveContractor($f.ID; $data); "trade cannot change")
	$data.trade:=$f.trade
	This.ok("contractor is updated"; $svc.saveContractor($f.ID; $data).success; "")
	$data.name:="Second Firm"
	$r:=$svc.saveContractor(0; $data)
	This.ok("new contractor"; $r.success; String($r.message))
	ds.Contractor.get($r.contractorID).drop()
	ds.Client.query("name = :1"; "New Owner").drop()

Function _projects()
	var $svc : cs.ProjectService:=cs.ProjectService.me
	This.refused("a phase needs an order"; $svc.startPhase(This.phase(1).ID); "Place an order")
	This.refused("phases start in sequence"; $svc.startPhase(This.phase(2).ID); "first")
	This.refused("a planned phase cannot be completed"; $svc.completePhase(This.phase(1).ID); "cannot become")
	This.refused("a completed project cannot be cancelled"; $svc.cancelProject(ds.Project.query("status = :1"; "completed").first().ID); "completed")

Function _stock()
	var $svc : cs.StockService:=cs.StockService.me
	var $m : 4D.Entity:=ds.Material.query("code = :1"; "TGU").first()
	var $r : Object
	var $stock : Real:=$m.stockQty
	This.refused("nothing cannot be received"; $svc.receive($m.ID; 0; ""); "greater than zero")
	This.ok("a shortage exists"; $m.reservations.query("status = :1"; "short").length>0; "")
	$r:=$svc.receive($m.ID; 2000; "Test")
	$m.reload()
	This.near("delivery raises stock"; $m.stockQty; $stock+2000; 0.001)
	This.ok("delivery covers the shortage"; $m.reservations.query("status = :1"; "short").length=0; "")
	This.near("available is stock less reserved"; $svc.available($m); $m.stockQty-$svc.reserved($m.ID); 0.001)
	// start the live project: material leaves stock exactly once
	For each ($m; ds.Material.all())
		$svc.receive($m.ID; 5000; "Test")
	End for each
	This.ok("start phase 1"; cs.ProjectService.me.startPhase(This.phase(1).ID).success; "")
	This.ok("complete phase 1"; cs.ProjectService.me.completePhase(This.phase(1).ID).success; "")
	cs.ProjectService.me.commit({phaseID: This.phase(2).ID; contractorID: This.firm("LNV").ID; amount: 1000})
	cs.ProjectService.me.commit({phaseID: This.phase(2).ID; contractorID: This.firm("ISO").ID; amount: 1000})
	var $need : Real:=This.phase(2).reservations.sum("quantity")
	var $all : Real:=ds.Material.all().sum("stockQty")
	$r:=cs.ProjectService.me.startPhase(This.phase(2).ID)
	This.ok("start phase 2"; $r.success; String($r.message))
	This.near("reserved material is issued"; $all-ds.Material.all().sum("stockQty"); $need; 0.001)
	This.refused("a phase starts once"; cs.ProjectService.me.startPhase(This.phase(2).ID); "cannot become")

Function _invoices()
	var $svc : cs.ProjectService:=cs.ProjectService.me
	var $c : 4D.Entity:=This.phase(1).commitments.first()
	var $r; $two : Object
	$r:=$svc.invoice({commitmentID: $c.ID; reference: "T-1"; amount: $c.amount-10})
	This.ok("record"; $r.success; String($r.message))
	This.refused("the same reference is refused"; $svc.invoice({commitmentID: $c.ID; reference: "T-1"; amount: 5}); "already recorded")
	$two:=$svc.invoice({commitmentID: $c.ID; reference: "T-2"; amount: 10.01})
	This.ok("approve"; $svc.approveInvoice($r.invoiceID).success; JSON Stringify($r))
	This.refused("invoices cannot exceed the order"; $svc.approveInvoice($two.invoiceID); "would exceed")
	This.refused("no second approval"; $svc.approveInvoice($r.invoiceID); "cannot become")
	This.refused("an invoiced order cannot be cancelled"; $svc.cancelCommitment($c.ID); "has invoices")

Function _changes()
	var $svc : cs.ProjectService:=cs.ProjectService.me
	var $ph : 4D.Entity:=This.phase(3)
	var $before; $after; $r : Object
	var $end : Date
	var $manager : 4D.Entity:=ds.Staff.query("role = :1"; "Project manager").orderBy("approvalLimit").first()
	var $director : 4D.Entity:=ds.Staff.query("code = :1"; "CMA").first()
	$before:=$svc.position(This.live())
	$end:=This.phase(5).plannedEnd
	$r:=$svc.raiseChange({phaseID: $ph.ID; title: "Test"; reason: "Test"; costImpact: 20000; clientImpact: 26000; daysImpact: 10})
	$after:=$svc.position(This.live())
	This.near("an open change lowers the forecast margin"; $after.margin; $before.margin-20000; 0.01)
	This.near("but not the contract"; $after.contract; $before.contract; 0.01)
	This.refused("approval limit"; $svc.approveChange($r.changeID; $manager.ID); "may approve up to")
	This.ok("the director approves"; $svc.approveChange($r.changeID; $director.ID).success; "")
	$after:=$svc.position(This.live())
	This.near("contract rises by the price"; $after.contract; $before.contract+26000; 0.01)
	This.near("margin rises by price less cost"; $after.margin; $before.margin+6000; 0.01)
	This.ok("later phases move by ten days"; This.phase(5).plannedEnd=($end+10); String(This.phase(5).plannedEnd))
	This.ok("the programme stays in sequence"; This._ordered(This.live()); "")
	This.refused("a decision is final"; $svc.rejectChange($r.changeID; $director.ID); "cannot become")
	This.refused("an empty change"; $svc.raiseChange({phaseID: $ph.ID; title: "Nothing"; reason: ""; costImpact: 0; clientImpact: 0; daysImpact: 0}); "needs a cost")
	This.near("position balances"; $after.contract-$after.forecast; $after.margin; 0.01)

Function _performance()
	var $p : 4D.Entity
	var $v : Object
	$v:=cs.PerformanceService.me.verify(This.property("CHA-ATE").projects.first())
	This.ok("Chambéry is under-performing"; ($v.verdict="underperforming") && ($v.gapPct>20) && ($v.gapPct<26); String($v.gapPct))
	This.near("gap follows from the totals"; $v.gapPct; 100*($v.actual-$v.expected)/$v.expected; 0.001)
	This.near("series adds up"; $v.series.sum("actual"); $v.actual; 0.001)
	$v:=cs.PerformanceService.me.verify(This.property("GRE-BEL").projects.first())
	This.ok("Grenoble is confirmed"; $v.verdict="confirmed"; String($v.gapPct))
	This.ok("an identical month cannot be stored twice"; This._duplicateReading(); "")

Function _duplicateReading() : Boolean
	var $a : 4D.Entity:=ds.MeterReading.all().first()
	var $r : Object:=cs.Db.me.atomic(This; This._copyReading; [$a])
	return Not($r.success)

Function _copyReading($a : 4D.Entity) : Object
	cs.Db.me.create("MeterReading"; {propertyID: $a.propertyID; period: $a.period; kWh: 1; hdd: 1; source: "x"; dedupeKey: $a.dedupeKey})
	return {}

// ------------------------------------------------------------- recorded service answers
Function fixture($name : Text) : Variant
	return JSON Parse(File("/RESOURCES/fixtures/"+$name+".json").getText())

Function _api()
	var $c : Collection
	var $r : Object
	var $p : 4D.Entity:=This.property("LYO-TIL")
	$c:=cs.GeoAPI.new().parse(This.fixture("nominatim"))
	This.ok("address answer"; ($c.length=3) && ($c[0].city="Annecy") && ($c[0].postcode="74000") && (Abs($c[0].latitude-45.9038771)<0.0001); JSON Stringify($c[0]))
	This.ok("address query is encoded"; cs.GeoAPI.new().encode("é a&b")="%C3%A9%20a%26b"; cs.GeoAPI.new().encode("é a&b"))
	$r:=cs.ClimateAPI.new().parse(This.fixture("open-meteo"))
	This.ok("two months"; $r.months.length=2; "")
	This.near("degree days of December"; $r.months[0].hdd; 125.3; 0.01)
	This.near("degree days of January"; $r.months[1].hdd; 138; 0.01)
	This.near("yearly value"; $r.yearly; 6869; 0.5)
	$c:=cs.BenchmarkAPI.new().parse(This.fixture("ademe"))
	This.ok("seven bands in order"; ($c.extract("band").join("")="ABCDEFG") && ($c[2].total=17453) && ($c.sum("total")=37978); "")
	This.ok("damaged answers are refused"; This._throws("climate"; {daily: {time: ["2026-01-01"]; temperature_2m_mean: [900]}}) && This._throws("climate"; {error: True}) && This._throws("ademe"; {aggs: []}) && This._throws("ademe"; {}); "")
	cs.BenchmarkAPI.new()._store("69003"; $c)
	cs.BenchmarkAPI.new()._store("69003"; $c)
	This.ok("storing twice keeps one set"; ds.BenchmarkBand.query("postcode = :1"; "69003").length=7; "")
	This.near("share of better neighbours"; cs.BenchmarkAPI.new().standing("69003"; "C").betterPct; 100*704/37978; 0.001)
	$r:=cs.BenchmarkAPI.new().refresh("69003"; False)
	This.ok("a fresh cache needs no request"; $r.cached; $r.message)
	$r:=cs.Http.new().getJSON("offline"; "http://127.0.0.1:9/")
	This.ok("an unreachable service gives a message"; Not($r.success) && ($r.message#"") && (ds.ApiLog.query("service = :1"; "offline").length=1); String($r.message))

Function _throws($which : Text; $json : Object) : Boolean
	Try
		If ($which="climate")
			cs.ClimateAPI.new().parse($json)
		Else
			cs.BenchmarkAPI.new().parse($json)
		End if
	Catch
		return True
	End try
	return False

Function _search()
	var $s : cs.SearchService:=cs.SearchService.me
	var $q; $r : Object
	var $file : 4D.File
	$q:={text: ""; type: ""; status: ""; from: !00-00-00!; to: !00-00-00!; min: 0; max: 0}
	$q.text:="moulin"
	$r:=$s.run($q)
	This.ok("finds a building and its records"; ($r.counts.length>=8) && ($r.rows.query("type = :1"; "Building").length=1); JSON Stringify($r.counts))
	$q:={text: ""; type: "Invoice"; status: "approved"; from: !2026-08-01!; to: !2026-10-31!; min: 50000; max: 90000}
	$r:=$s.run($q)
	This.ok("combines type, status, dates and amounts"; $r.rows.length=ds.Invoice.query("status = :1 and receivedOn >= :2 and receivedOn <= :3 and amount >= :4 and amount <= :5"; "approved"; !2026-08-01!; !2026-10-31!; 50000; 90000).length; String($r.rows.length))
	This.ok("and the result is not empty"; $r.rows.length>0; "")
	$file:=Folder(Storage.run.exports).file("search.csv")
	$s.export($r.rows; $file)
	This.ok("CSV has a header and one line per row"; Split string($file.getText(); "\n"; sk ignore empty strings).length=($r.rows.length+1); "")

Function _documents()
	var $svc : cs.DocumentService:=cs.DocumentService.me
	var $pages; $blocks; $page : Collection
	var $r; $again : Object
	var $d; $a : 4D.Entity
	var $i : Integer
	var $ok : Boolean
	var $b : Object
	$a:=cs.SurveyService.me.current(This.property("VIL-ECO").ID)
	$r:=$svc.issue("dossier"; $a.ID)
	This.ok("dossier is written as PDF"; $r.success && ($r.file#Null); String($r.message))
	This.ok("dossier has several pages"; $r.pages>=2; String($r.pages))
	$again:=$svc.issue("dossier"; $a.ID)
	This.ok("unchanged content gives the same document"; $again.existing && ($again.documentID=$r.documentID); "")
	$d:=ds.Client.get(This.property("VIL-ECO").clientID)
	$d.contactName:="New Contact"
	$d.save()
	$again:=$svc.issue("dossier"; $a.ID)
	This.ok("changed content gives version 2"; ds.IssuedDocument.get($again.documentID).version=2; "")
	This.ok("the first version keeps its content"; Position("New Contact"; ds.IssuedDocument.get($r.documentID).snapshot.party)=0; "")
	$d:=This.property("CLF-CLI").quotations.query("status = :1"; "accepted").first()
	$r:=$svc.issue("proposal"; $d.ID)
	This.ok("proposal shows the quoted total"; Position(cs.Fmt.me.cents($d.grossTotal); JSON Stringify(ds.IssuedDocument.get($r.documentID).snapshot))>0; String($r.message))
	This.ok("order document"; $svc.issue("order"; ds.Commitment.query("status = :1"; "committed").first().ID).success; "")
	This.ok("change order document"; $svc.issue("change"; ds.ChangeOrder.all().first().ID).success; "")
	This.ok("verification report"; $svc.issue("verification"; This.property("GRE-BEL").projects.first().ID).success; "")
	This.refused("only finished projects are verified"; $svc.issue("verification"; This.property("CLF-CLI").projects.first().ID); "completed project")
	This.refused("drafts are not printed"; $svc.issue("proposal"; This._draft().ID); "Issue the quotation first")
	$blocks:=[{t: "h"}; {t: "head"}]
	For ($i; 1; 100)
		$blocks.push({t: "row"})
	End for
	$blocks.push({t: "total"})
	$pages:=cs.PdfRenderer.new().paginate($blocks; 618; 702)
	$ok:=True
	For ($i; 1; $pages.length-1)
		$page:=$pages[$i]
		$b:=$page[0]
		If ($b.t#"head")
			$ok:=False
		End if
	End for
	This.ok("table heads repeat on every page"; $ok && ($pages.length=3); String($pages.length))
	This.ok("no line is lost between pages"; $pages.flat().query("t = :1"; "row").length=100; "")

Function _draft() : 4D.Entity
	var $s : 4D.Entity
	$s:=ds.Scenario.query("status = :1 and assessment.status = :2 and items.quantity > 0"; "draft"; "issued").first()
	return ds.Quotation.get(cs.QuoteService.me.create($s.ID).quotationID)

Function _preferences()
	var $p : cs.Prefs:=cs.Prefs.new()
	var $audit : Integer:=ds.AuditEntry.all().length
	var $i : Integer
	$p.set("theme"; "limewash")
	For ($i; 1; 10)
		$p.remember("history"; {label: "q"+String($i); q: {}}; 8)
	End for
	$p.remember("history"; {label: "q5"; q: {}}; 8)
	$p:=cs.Prefs.new()
	This.ok("kept in a file"; ($p.current.theme="limewash") && $p.file.exists; "")
	This.ok("history is limited and without doubles"; ($p.current.history.length=8) && ($p.current.history[0].label="q5"); JSON Stringify($p.current.history))
	This.ok("business data is untouched"; ds.AuditEntry.all().length=$audit; "")
	$p.file.setText("{broken")
	This.ok("a damaged file falls back to defaults"; cs.Prefs.new().current.theme="drafting"; cs.Prefs.new().current.theme)
	This.ok("documents use fixed ink"; cs.DocumentService.me.draw().c.card="#FFFFFF"; "")

Function _rollback()
	var $counts : Text:=This._counts()
	var $r : Object
	$r:=cs.Db.me.atomic(This; This._half; [])
	This.ok("a failure half-way is reported"; $r.message="Stop half-way"; String($r.message))
	This.ok("and leaves nothing behind"; This._counts()=$counts; This._counts()+" / "+$counts)

Function _half() : Object
	var $m : 4D.Entity:=ds.Material.all().first()
	cs.StockService.me._receive($m.ID; 100; "Half")
	cs.Db.me.nextNumber("DOC")
	cs.Db.me.fail("Stop half-way")
	return {}

Function _counts() : Text
	return [ds.StockMovement.all().length; ds.Material.all().sum("stockQty"); ds.Counter.all().sum("current"); ds.AuditEntry.all().length].join("|")

Function _tour()
	This.ok("eight steps with text"; (cs.Tour.me.steps().length=8) && (cs.Tour.me.steps().query("text = :1"; "").length=0); "")
	This.ok("every step has its building"; (This.property("LYO-TIL")#Null) && (This.property("VIL-ECO")#Null) && (This.property("CHA-ATE")#Null); "")
	This.ok("building needs an address"; Not(cs.BuildingService.me.create({name: "X"; clientID: ds.Client.all().first().ID; type: "House"; area: 100; storeys: 2; year: 1950; place: Null}).success); "")

Function _reset()
	var $r : Object
	var $first; $second : Text
	$r:=cs.Seeder.new().reset()
	This.ok("reset restores the demonstration data"; $r.success && (ds.Property.all().length=14); String($r.message))
	$first:=This._fingerprint()
	cs.Seeder.new().reset()
	$second:=This._fingerprint()
	This.ok("two resets give identical figures"; $first=$second; $first+" / "+$second)

Function _fingerprint() : Text
	return [ds.MeterReading.all().sum("kWh"); ds.Quotation.all().sum("netTotal"); ds.Commitment.all().sum("amount"); ds.Invoice.all().sum("amount"); ds.Material.all().sum("stockQty"); ds.Assessment.all().sum("delivered")].join("|")
