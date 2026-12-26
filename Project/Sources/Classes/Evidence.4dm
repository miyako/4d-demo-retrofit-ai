// Self-driving acceptance inside the real windows (tools/evidence.sh). Calls the same handlers as the
// buttons, checks the stored result and captures the window. It does not synthesise mouse or keyboard.
property index : Integer
property lines : Collection
property pending : Text
property plan : Object

singleton Class constructor()
	This.index:=0
	This.lines:=[]
	This.pending:=""

Function out() : 4D.Folder
	return Folder("/PACKAGE/validation-out/gui")

Function check($name : Text; $ok : Boolean; $detail : Text)
	This.lines.push(($ok ? "PASS " : "FAIL ")+$name+($detail#"" ? (" ["+$detail+"]") : ""))

Function shot($name : Text)
	var $pic : Picture
	FORM SCREENSHOT($pic)
	This.out().folder("screens").create()
	WRITE PICTURE FILE(This.out().folder("screens").file($name+".png").platformPath; $pic; ".png")

Function step($w : cs.Workspace)
	var $script : Collection
	var $s : Object
	// capture one tick after the action, when the window has repainted
	If (This.pending#"")
		This.shot(This.pending)
		This.pending:=""
		SET TIMER(6)
		return 
	End if
	$script:=Storage.run.mode="verify" ? This.reopened() : This.script()
	If (This.index>=$script.length)
		This.finish()
		return 
	End if
	$s:=$script[This.index]
	This.index+=1
	Try
		This[$s.do]($w; $s)
	Catch
		This.check("step "+String(This.index)+" "+$s.do; False; cs.Db.me.why())
	End try
	This.pending:=$s.shot=Null ? "" : $s.shot
	SET TIMER(This.pending="" ? 6 : 25)

Function finish()
	var $l : Text
	var $bad : Integer
	For each ($l; This.lines)
		$bad+=Position("FAIL"; $l)=1 ? 1 : 0
	End for each
	This.lines.push("TOTAL "+String(This.lines.length)+" failed "+String($bad))
	This.out().file(Storage.run.mode="verify" ? "reopen.txt" : "gui.txt").setText(This.lines.join("\n")+"\n")
	QUIT 4D

Function script() : Collection
	return [\
		{do: "live"}; {do: "goto"; page: 1; shot: "01-street"}; {do: "hits"}; \
		{do: "tour"; n: 0}; {do: "tour"; n: 1; shot: "02-building-assessed"}; {do: "pick"; shot: "02a-walls-picked"}; {do: "tour"; n: 2; shot: "03-scenarios"}; {do: "toggle"}; {do: "tour"; n: 3; shot: "04-proposal-issued"}; {do: "tour"; n: 4; shot: "05-project-created"}; {do: "tour"; n: 5; shot: "06-order-refused-then-placed"}; {do: "tour"; n: 6; shot: "07-cost-control"}; {do: "tour"; n: 7; shot: "08-performance"}; {do: "workflow"}; {do: "endTour"}; \
		{do: "goto"; page: 7; shot: "09-resources"}; {do: "receive"}; {do: "goto"; page: 8; shot: "10-documents"}; {do: "search"; shot: "11-search"}; {do: "csv"}; {do: "goto"; page: 10; shot: "12-settings"}; \
		{do: "sheet"; kind: "client"; name: "13a-sheet-client"}; {do: "sheet"; kind: "firm"; name: "13b-sheet-contractor"}; {do: "sheet"; kind: "building"; name: "13-sheet-building"}; {do: "newBuilding"; shot: "14-new-building"}; {do: "sheet"; kind: "survey"; name: "15-sheet-survey"}; {do: "sheet"; kind: "findings"; name: "16-sheet-findings"}; {do: "sheet"; kind: "commit"; name: "17-sheet-order"}; {do: "sheet"; kind: "change"; name: "18-sheet-change"}; {do: "sheet"; kind: "invoice"; name: "19-sheet-invoice"}; {do: "sheet"; kind: "scenario"; name: "20-sheet-scenario"}; \
		{do: "look"; theme: 0; mode: 2; page: 1; shot: "21-blueprint-street"}; {do: "showProperty"; code: "CLF-CLI"; page: 3; shot: "22-blueprint-scenarios"}; {do: "goto"; page: 4; shot: "23-blueprint-works"}; {do: "look"; theme: 1; mode: 1; page: 2; shot: "24-limewash-building"}; {do: "look"; theme: 2; mode: 2; page: 6; shot: "25-kiln-performance"}; {do: "look"; theme: 2; mode: 1; page: 1; shot: "26-terracotta-street"}]

Function reopened() : Collection
	return [{do: "persisted"}; {do: "goto"; page: 4; shot: "27-reopened"}]

Function goto($w : cs.Workspace; $s : Object)
	$w.go($s.page)

Function showProperty($w : cs.Workspace; $s : Object)
	$w.openAt(ds.Property.query("code = :1"; $s.code).first().ID; $s.page)
	This.check("an accepted offer cannot be accepted again"; Not(OBJECT Get enabled(*; "btnAccept")) && (Form.lb_quo_item.status="accepted"); String(Form.lb_quo_item.number))

Function live($w : cs.Workspace)
	var $p : 4D.Entity
	var $r : Object
	For each ($p; ds.Property.query("code in :1"; ["LYO-TIL"; "CHA-ATE"; "ANN-LAC"]))
		$r:=cs.BenchmarkAPI.new().refresh($p.postcode; True)
		This.check("live ADEME register for "+$p.postcode; $r.success; $r.message)
	End for each
	$r:=cs.ClimateAPI.new().refresh(cs.Tour.me.lyon(); True)
	This.check("live Open-Meteo climate for Lyon"; $r.success; $r.message)

Function hits($w : cs.Workspace)
	var $id : Integer:=Form.streetIDs[4]
	var $slot : Real:=1310/Form.streetIDs.length
	This.check("street picture maps a point to its building"; $w.idOf(SVG Find element ID by coordinates(*; "streetPic"; Round(($slot*4)+($slot/2); 0); 180); "prop-")=$id; SVG Find element ID by coordinates(*; "streetPic"; Round(($slot*4)+($slot/2); 0); 180))
	This.check("navigation picture maps a point to its page"; Position("nav-"; SVG Find element ID by coordinates(*; "navPic"; 30; 30))=1; SVG Find element ID by coordinates(*; "navPic"; 30; 30))

Function pick($w : cs.Workspace)
	var $hit : Text:=SVG Find element ID by coordinates(*; "sectionPic"; 470; 182)
	This.check("section picture maps a point to the walls"; $hit="el-wall"; $hit)
	$w.picked:=Substring($hit; 4)
	$w.showSection(cs.SurveyService.me.current($w.propertyID))
	$w.showElements(ds.Survey.get(Form.surveyID))
	This.check("only wall findings remain"; Form.lb_elements_rows.length=2; String(Form.lb_elements_rows.length))
	$w.picked:=""

Function tour($w : cs.Workspace; $s : Object)
	$w.tour($s.n)
	cs.Tour.me.perform($w; $s.n)
	This.check("tour step "+String($s.n+1); $w.tourStep=$s.n; Form.tourText)

Function toggle($w : cs.Workspace)
	var $row : Object:=Form.lb_meas_rows.query("name = :1"; "Triple-glazed windows")[0]
	$row.on:=True
	$w.changed("lb_meas")
	This.check("ticking triple glazing replaces double glazing"; ds.Scenario.get($w.scenarioID).items.query("measure.effect = :1"; "window").first().measure.code="WIN-TRI"; Form.tourText)
	$row:=Form.lb_meas_rows.query("name = :1"; "Double-glazed windows")[0]
	$row.on:=True
	$w.changed("lb_meas")
	This.check("and back"; ds.Scenario.get($w.scenarioID).items.query("measure.effect = :1"; "window").first().measure.code="WIN-DBL"; "")

Function workflow($w : cs.Workspace)
	var $p : 4D.Entity:=cs.Tour.me.lyon()
	This.check("scenario: project exists with five phases"; $p.projects.first().phases.length=5; $p.projects.first().number)
	This.check("scenario: order went to the second firm"; $p.projects.first().commitments.first().contractor.code="ALP"; "")
	This.check("scenario: change approved by the director"; ds.ChangeOrder.query("title = :1"; "Larger plant room").first().status="approved"; "")
	This.check("scenario: two documents issued as PDF"; (ds.IssuedDocument.all().length>=2) && (cs.DocumentService.me.folder().files().length>=2); String(cs.DocumentService.me.folder().files().length))
	var $c : 4D.Entity
	var $r : Object:=cs.DocumentService.me.issue("dossier"; cs.SurveyService.me.current($p.ID).ID)
	This.check("assessment dossier"; $r.success; $r.message)
	cs.DocumentService.me.issue("order"; $p.projects.first().commitments.first().ID)
	cs.DocumentService.me.issue("change"; ds.ChangeOrder.query("title = :1"; "Larger plant room").first().ID)
	This.check("all five document types written"; cs.DocumentService.me.folder().files().length=5; String(cs.DocumentService.me.folder().files().length))

Function endTour($w : cs.Workspace)
	$w.endTour()

Function receive($w : cs.Workspace)
	Form.lb_stock_item:=Form.lb_stock_rows.query("name = :1"; "Triple glazing unit")[0]
	Form.receiveQty:=300
	$w.clicked("btnReceive")
	This.check("a delivery covers the glazing shortage"; ds.Reservation.query("status = :1 and material.code = :2"; "short"; "TGU").length=0; Form.tourText)

Function search($w : cs.Workspace)
	$w.go(9)
	Form.q.text:="heat pump"
	$w.clicked("btnSearch")
	This.check("search finds scenarios by measure"; Form.lb_results_rows.query("type = :1"; "Scenario").length>=4; Form.resultTitle)
	Form.q.text:="moulin"
	$w.clicked("btnSave")
	This.check("search is saved"; $w.prefs.current.savedSearches.length=1; "")

Function csv($w : cs.Workspace)
	$w.clicked("btnCSV")
	This.check("results exported"; cs.DocumentService.me.folder().files().query("extension = :1"; ".csv").length=1; Form.tourText)

Function look($w : cs.Workspace; $s : Object)
	Form.dd_theme.index:=$s.theme
	Form.dd_appearance.index:=$s.mode
	$w.savePreferences()
	$w.selectProperty(ds.Property.query("code = :1"; "GRE-BEL").first().ID)
	$w.go($s.page)
	This.check("theme "+$w.theme.name; $w.theme.dark=($s.mode=2); "")

Function newBuilding($w : cs.Workspace)
	$w.loadProperties()
	$w.selectProperty(ds.Property.query("name = :1"; "Villa Test").first().ID)
	$w.go(2)

// Opens a real dialog; sheetStep() then works inside it.
Function sheet($w : cs.Workspace; $s : Object)
	var $data; $r : Object
	var $p : 4D.Entity:=cs.Tour.me.lyon()
	$data:={projectID: $p.projects.first().ID; phaseID: $p.projects.first().phases.query("seq = 2").first().ID; propertyID: $p.ID; surveyID: 0; contractorID: ds.Contractor.query("code = :1"; "VTR").first().ID}
	If (($s.kind="survey") || ($s.kind="findings"))
		$data.propertyID:=ds.Property.query("name = :1"; "Villa Test").first().ID
		$data.surveyID:=ds.Survey.query("propertyID = :1"; $data.propertyID).length>0 ? ds.Survey.query("propertyID = :1"; $data.propertyID).first().ID : 0
	End if
	This.plan:={kind: $s.kind; name: $s.name; phase: 0}
	$r:=$w.sheet($s.kind; $data)
	This.check("dialog “"+$s.kind+"” stores its record"; $r#Null; $r=Null ? "" : $r.message)

Function sheetStep($d : cs.Sheet)
	var $n : Integer:=This.plan.phase
	This.plan.phase:=$n+1
	Try
		Case of
			: ($n=0)
				// first try a wrong entry, which must be refused in place
				This.fill($d; False)
				$d.submit(False)
				This.check("dialog “"+This.plan.kind+"” explains a wrong entry"; Form.message#""; Form.message)
				This.fill($d; True)
			: ($n=1)
				This.shot(This.plan.name)
				$d.submit(This.plan.kind="findings")
				If (Form.result=Null)
					This.check("dialog “"+This.plan.kind+"” accepts a right entry"; False; Form.message)
					CANCEL
				End if
				return 
		End case
		SET TIMER(20)
	Catch
		This.check("dialog "+This.plan.kind; False; cs.Db.me.why())
		CANCEL
	End try

Function put($d : cs.Sheet; $key : Text; $v : Variant)
	var $i : Integer:=$d.fields.extract("key").indexOf($key)
	Form[$d.slot($i)]:=$v

Function fill($d : cs.Sheet; $right : Boolean)
	Case of
		: (This.plan.kind="building")
			If ($right)
				This.put($d; "name"; "Villa Test")
				This.put($d; "area"; 210)
				This.put($d; "query"; "Rue de la Paix, Annecy")
				$d.find()
				This.check("live OpenStreetMap address search"; Form.lb_hits_rows.length>0; Form.message)
			End if
		: (This.plan.kind="client")
			This.put($d; "name"; $right ? "Test Owners" : "")
			This.put($d; "contactName"; "Test Person")
		: (This.plan.kind="firm")
			This.put($d; "insuredUntil"; $right ? !2027-12-31! : !00-00-00!)
		: (This.plan.kind="survey")
			This.put($d; "on"; $right ? cs.Clock.me.today()+3 : !00-00-00!)
		: (This.plan.kind="findings")
			Form.lb_el_rows[0].uValue:=$right ? 1.4 : 12
		: (This.plan.kind="commit")
			This.put($d; "amount"; $right ? 90000 : 9900000)
		: (This.plan.kind="change")
			This.put($d; "title"; $right ? "Extra scaffold week" : "")
			This.put($d; "reason"; "Neighbour asked for a covered passage")
			This.put($d; "cost"; 3200)
			This.put($d; "client"; 3900)
		: (This.plan.kind="invoice")
			This.put($d; "reference"; $right ? "AA-2026-77" : "")
			This.put($d; "amount"; 4000)
		: (This.plan.kind="scenario")
			This.put($d; "name"; $right ? "Heat first" : "")
	End case

Function persisted($w : cs.Workspace)
	var $p : 4D.Entity:=cs.Tour.me.lyon()
	This.check("after reopening: project and phases"; $p.projects.first().phases.length=5; "")
	This.check("after reopening: order"; $p.projects.first().commitments.first().contractor.code="ALP"; "")
	This.check("after reopening: documents"; ds.IssuedDocument.all().length=5; String(ds.IssuedDocument.all().length))
	This.check("after reopening: added building"; ds.Property.query("name = :1"; "Villa Test").length=1; "")
	This.check("after reopening: demonstration data not repeated"; ds.Property.all().length=15; String(ds.Property.all().length))
	This.check("after reopening: theme and saved search"; ($w.prefs.current.theme="terracotta") && ($w.prefs.current.savedSearches.length=1); $w.theme.name)
	This.check("after reopening: cached register"; ds.BenchmarkBand.all().length>=21; String(ds.BenchmarkBand.all().length))
