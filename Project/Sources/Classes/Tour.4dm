// Guided walkthrough: one building from survey to signed contract, then a finished one against its meters.
singleton Class constructor()

Function steps() : Collection
	return [\
		{title: "Read the street"; text: "Each façade is one building: size and storeys are to scale, colour is its energy band, scaffolding means works on site. Résidence Les Tilleuls has a dashed outline: it is not assessed yet."}; \
		{title: "Finish the survey"; text: "The engineer has measured every element. “Do it for me” completes the survey and issues the assessment, so the section shows where heat escapes."}; \
		{title: "Model two scenarios"; text: "Compare a light package with a deep retrofit. Each measure is calculated after the previous ones; the heat pump is sized for the insulated building."}; \
		{title: "Send the proposal"; text: "The deep retrofit becomes a priced quotation. Issuing it freezes the scenario and writes the investment proposal as a PDF."}; \
		{title: "Win the contract"; text: "Accepting the offer is one transaction: project, phases, budgets and material reservations are created together, and rival offers close."}; \
		{title: "Place the first order"; text: "Échafaudages Rhodaniens is rated best but has one crew, already booked in Clermont-Ferrand. Watch the refusal, then the order goes to Alpes Accès."}; \
		{title: "Decide a change"; text: "At École du Vieux Moulin a change of €21,500 waits. The project manager may approve only €15,000; the director can. Budget, contract and programme move together."}; \
		{title: "Check the promise"; text: "Ateliers de la Leysse uses 23 % more energy than projected, after correction for the weather. The verification report documents it. This closes the loop."}]

Function lyon() : 4D.Entity
	return ds.Property.query("code = :1"; "LYO-TIL").first()

Function show($w : cs.Workspace; $n : Integer)
	var $pages : Collection:=[1; 2; 3; 3; 4; 4; 5; 6]
	var $codes : Collection:=["LYO-TIL"; "LYO-TIL"; "LYO-TIL"; "LYO-TIL"; "LYO-TIL"; "LYO-TIL"; "VIL-ECO"; "CHA-ATE"]
	var $p : 4D.Entity:=ds.Property.query("code = :1"; $codes[$n]).first()
	If ($p=Null)
		$w.say("Tour"; "The demonstration buildings are not in this data file. Restore them in Settings.")
	Else
		$w.openAt($p.ID; $pages[$n])
	End if

// Carries out the step through the same services and handlers as the buttons. Repeating a step is safe.
Function perform($w : cs.Workspace; $n : Integer)
	var $p : 4D.Entity:=This.lyon()
	var $s; $q; $ph; $c : 4D.Entity
	var $r : Object
	If ($p=Null)
		$w.say("Tour"; "The demonstration buildings are not in this data file. Restore them in Settings.")
		return 
	End if
	Case of
		: ($n=0)
			$w.selectProperty($p.ID)
			$w.showStreet()
			$w.say("Selected"; $p.name+": "+cs.PerformanceService.me.stage($p).text+".")
		: ($n=1)
			$s:=$p.surveys.orderBy("ID desc").first()
			If ($s.status#"completed")
				cs.SurveyService.me.record($s.ID; {airChange: $s.airChange; heatingSystem: $s.heatingSystem; fuel: $s.fuel; efficiency: $s.efficiency; notes: $s.notes; elements: $s.elements.toCollection("ID,area,uValue,condition")}; True)
			End if
			$w.after(cs.SurveyService.me.assess($s.ID))
		: ($n=2)
			If (cs.SurveyService.me.current($p.ID)=Null)
				This.perform($w; 1)
			End if
			$r:={success: True; message: "Both scenarios are ready. Click a row in the comparison to switch."}
			If ($p.scenarios.query("name = :1"; "Light touch").length=0)
				$r:=cs.ScenarioService.me.create($p.ID; "Light touch"; ["ROOF-INS"; "CONTROLS"; "BOILER"])
			End if
			If ($p.scenarios.query("name = :1"; "Warm homes").length=0)
				$r:=cs.ScenarioService.me.create($p.ID; "Warm homes"; ["WALL-EXT"; "ROOF-INS"; "WIN-DBL"; "AIRTIGHT"; "MVHR"; "HEATPUMP"; "PV"])
			End if
			$w.scenarioID:=ds.Scenario.query("propertyID = :1 and name = :2"; $p.ID; "Warm homes").first().ID
			$w.after($r)
		: ($n=3)
			$s:=ds.Scenario.query("propertyID = :1 and name = :2"; $p.ID; "Warm homes").first()
			If ($s=Null)
				This.perform($w; 2)
				$s:=ds.Scenario.query("propertyID = :1 and name = :2"; $p.ID; "Warm homes").first()
			End if
			$w.scenarioID:=$s.ID
			$q:=$s.quotations.orderBy("ID desc").first()
			If ($q=Null)
				$q:=ds.Quotation.get(cs.QuoteService.me.create($s.ID).quotationID)
			End if
			Form.lb_quo_item:={ID: $q.ID}
			If ($q.status="draft")
				$w.issueQuote($q.ID)
			Else
				$w.refresh()
				$w.publish("proposal"; $q.ID)
			End if
		: ($n=4)
			$q:=ds.Quotation.query("propertyID = :1 and status in :2"; $p.ID; ["issued"; "accepted"]).orderBy("ID desc").first()
			If ($q=Null)
				This.perform($w; 3)
				$q:=ds.Quotation.query("propertyID = :1 and status = :2"; $p.ID; "issued").orderBy("ID desc").first()
			End if
			$w.acceptQuote($q.ID)
		: ($n=5)
			If ($p.projects.length=0)
				This.perform($w; 4)
				$p.reload()
			End if
			$ph:=ds.Project.query("propertyID = :1"; $p.ID).orderBy("ID desc").first().phases.query("seq = 1").first()
			$r:=cs.ProjectService.me.commit({phaseID: $ph.ID; contractorID: ds.Contractor.query("code = :1"; "ECH").first().ID; amount: Round($ph.budget*0.9; -1)})
			var $refusal : Text:=$r.success ? "" : ("Refused: "+$r.message+" ")
			$r:=cs.ProjectService.me.commit({phaseID: $ph.ID; contractorID: ds.Contractor.query("code = :1"; "ALP").first().ID; amount: Round($ph.budget*0.9; -1)})
			$w.phaseID:=$ph.ID
			$w.refresh()
			$w.say("Order"; $refusal+$r.message)
		: ($n=6)
			$c:=ds.ChangeOrder.query("title = :1"; "Larger plant room").first()
			$r:=cs.ProjectService.me.approveChange($c.ID; ds.Staff.query("code = :1"; "INA").first().ID)
			$refusal:=$r.success ? "" : ("Refused: "+$r.message+" ")
			$r:=cs.ProjectService.me.approveChange($c.ID; ds.Staff.query("code = :1"; "CMA").first().ID)
			$w.refresh()
			$w.say("Decision"; $refusal+$r.message)
		: ($n=7)
			$w.publish("verification"; ds.Project.query("property.code = :1 and status = :2"; "CHA-ATE"; "completed").first().ID)
	End case
