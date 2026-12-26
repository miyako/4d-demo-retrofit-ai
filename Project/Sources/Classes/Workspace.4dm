// Presentation logic of the main window. Business rules live in the services.
property prefs : cs.Prefs
property theme : cs.Theme
property f : cs.Fmt
property d : cs.Drawing
property page : Integer
property propertyID : Integer
property scenarioID : Integer
property projectID : Integer
property phaseID : Integer
property picked : Text
property tourStep : Integer
property lists : Collection

Class constructor()
	This.f:=cs.Fmt.me
	This.prefs:=cs.Prefs.new()
	This.tourStep:=-1
	This.scenarioID:=0
	This.projectID:=0
	This.phaseID:=0
	This.picked:=""
	This.lists:=["lb_exc"; "lb_surveys"; "lb_asm"; "lb_elements"; "lb_scn"; "lb_quo"; "lb_meas"; "lb_phases"; "lb_orders"; "lb_res"; "lb_chg"; "lb_inv"; "lb_done"; "lb_firms"; "lb_stock"; "lb_lib"; "lb_docs"; "lb_facets"; "lb_results"; "lb_api"; "lb_audit"]
	Form.filter:=""
	Form.receiveQty:=0
	Form.q:=This.emptyQuery()
	Form.assume:={}
	This.initDrops()
	This.propertyID:=This.prefs.current.lastProperty
	If (ds.Property.get(This.propertyID)=Null)
		This.propertyID:=ds.Property.query("code = :1"; "LYO-TIL").first()#Null ? ds.Property.query("code = :1"; "LYO-TIL").first().ID : (ds.Property.all().length>0 ? ds.Property.all().first().ID : 0)
	End if
	This.applyTheme()
	This.welcome()
	This.go(This.prefs.current.landing)

Function pages() : Collection
	return ["The street"; "Building"; "Scenarios"; "Works"; "Cost control"; "Performance"; "Resources"; "Documents"; "Search"; "Settings"]

Function emptyQuery() : Object
	return {text: ""; type: ""; status: ""; from: !00-00-00!; to: !00-00-00!; min: 0; max: 0}

Function drop($values : Collection; $index : Integer) : Object
	return {values: $values; index: $index<0 ? 0 : $index}

Function initDrops()
	var $p : Object:=This.prefs.current
	Form.dd_band:=This.drop(["All bands"; "A"; "B"; "C"; "D"; "E"; "F"; "G"; "Not assessed"]; 0)
	Form.dd_order:=This.drop(["Order by name"; "Order by band"; "Order by size"]; ["name"; "band"; "size"].indexOf($p.streetOrder))
	Form.dd_qType:=This.drop(["Any record"].combine(cs.SearchService.me.types()); 0)
	Form.dd_qStatus:=This.drop(["Any status"; "planned"; "inProgress"; "onSite"; "completed"; "cancelled"; "draft"; "quoted"; "issued"; "accepted"; "declined"; "expired"; "superseded"; "committed"; "received"; "approved"; "disputed"; "raised"; "rejected"]; 0)
	Form.dd_theme:=This.drop(["Drafting paper / Blueprint"; "Limewash / Slate"; "Terracotta / Kiln"]; ["drafting"; "limewash"; "terracotta"].indexOf($p.theme))
	Form.dd_appearance:=This.drop(["Follow the system"; "Light"; "Dark"]; ["system"; "light"; "dark"].indexOf($p.appearance))
	Form.dd_accent:=This.drop(["Brick"; "Glazing teal"; "Amber"; "Indigo"]; ["brick"; "teal"; "amber"; "indigo"].indexOf($p.accent))
	Form.dd_density:=This.drop(["Comfortable"; "Compact"]; $p.density="compact" ? 1 : 0)
	Form.dd_landing:=This.drop(This.pages(); $p.landing-1)
	Form.dd_approver:=This.drop(ds.Staff.query("approvalLimit > 0").orderBy("approvalLimit").toCollection("name").extract("name"); 0)
	Form.showLabels:=$p.showLabels
	This.loadProperties()
	This.loadSaved()

Function loadProperties()
	var $rows : Collection:=ds.Property.all().orderBy("name").toCollection("ID,name")
	Form.propertyIDs:=$rows.extract("ID")
	Form.dd_property:=This.drop($rows.extract("name"); Form.propertyIDs.indexOf(This.propertyID))

Function loadSaved()
	Form.dd_saved:=This.drop(["Saved searches"].combine(This.prefs.current.savedSearches.extract("label")); 0)
	Form.dd_recent:=This.drop(["Recent searches"].combine(This.prefs.current.history.extract("label")); 0)

// ------------------------------------------------------------- appearance
Function applyTheme()
	var $p : Object:=This.prefs.current
	var $n : Text
	SET APPLICATION COLOR SCHEME($p.appearance="system" ? "inherited" : $p.appearance)
	This.theme:=cs.Theme.new($p.theme; $p.appearance; $p.accent)
	This.theme.c.dark:=This.theme.dark
	This.d:=cs.Drawing.new(This.theme.c)
	Use (Storage)
		Storage.look:=New shared object("theme"; $p.theme; "appearance"; $p.appearance; "accent"; $p.accent)
	End use
	This.theme.apply()
	For each ($n; This.lists)
		LISTBOX SET ROWS HEIGHT(*; $n; $p.density="compact" ? 20 : 25; lk pixels)
	End for each

Function img($svg : Text) : Picture
	return This.d.picture($svg)

// ------------------------------------------------------------- navigation
Function go($page : Integer)
	This.page:=(($page<1) || ($page>10)) ? 1 : $page
	FORM GOTO PAGE(This.page)
	This.refresh()

Function property() : 4D.Entity
	return ds.Property.get(This.propertyID)

Function selectProperty($id : Integer)
	If ($id#This.propertyID)
		This.scenarioID:=0
		This.projectID:=0
		This.phaseID:=0
		This.picked:=""
	End if
	This.propertyID:=$id
	Form.dd_property.index:=Form.propertyIDs.indexOf($id)
	This.prefs.set("lastProperty"; $id)

Function openAt($propertyID : Integer; $page : Integer)
	If ($propertyID>0)
		This.selectProperty($propertyID)
	End if
	This.go($page)

Function refresh()
	var $titles : Collection:=["Every building in our care, coloured by energy band"; "Where the heat goes, and how we know"; "What to change, what it costs, what it saves"; "Phases, contractors and material"; "From quotation to forecast margin"; "Did the building deliver what we promised?"; "Contractors, material and measures"; "Everything we issued"; "Find any record"; "Settings"]
	var $p : 4D.Entity:=This.property()
	Form.asOf:=cs.Clock.me.isSystem() ? cs.Fmt.me.day(Current date) : ("Demo date "+This.f.day(cs.Clock.me.today()))
	Form.navPic:=This.img(This.d.tabs(This.pages(); This.page; 1150; 54))
	Form.title:=$titles[(This.page-1)]
	Form.crumb:=((This.page>=2) && (This.page<=6) && ($p#Null)) ? ("The street  ›  "+$p.name+"  ›  "+This.pages()[(This.page-1)]) : This.pages()[(This.page-1)]
	OBJECT SET VISIBLE(*; "dd_property"; (This.page>=2) && (This.page<=6))
	Case of
		: (This.page=1)
			This.showStreet()
		: (This.page=2)
			This.showBuilding()
		: (This.page=3)
			This.showScenarios()
		: (This.page=4)
			This.showWorks()
		: (This.page=5)
			This.showCosts()
		: (This.page=6)
			This.showPerformance()
		: (This.page=7)
			This.showResources()
		: (This.page=8)
			This.showDocuments()
		: (This.page=9)
			This.showSearch()
		: (This.page=10)
			This.showSettings()
	End case

Function enable($names : Collection; $on : Boolean)
	var $n : Text
	For each ($n; $names)
		OBJECT SET ENABLED(*; $n; $on)
	End for each

// Shows a service result in the status strip. Refusals also raise an alert, so they are never missed.
Function report($r : Object) : Boolean
	This.say($r.success ? "Done" : "Not possible"; String($r.message))
	If (Not($r.success) && (Storage.run=Null))
		ALERT(String($r.message))
	End if
	return $r.success

Function say($title : Text; $text : Text)
	If (This.tourStep<0)
		Form.tourTitle:=$title
		Form.tourText:=$text
	Else
		// keep the tour visible; add the message to it
		Form.tourText:=$title+": "+$text
	End if

Function ask($question : Text; $yes : Text) : Boolean
	If (Storage.run#Null)
		return True  // scripted acceptance run
	End if
	CONFIRM($question; $yes; "Cancel")
	return OK=1

// ------------------------------------------------------------- 1 the street
Function showStreet()
	var $rows; $shown : Collection
	var $p : 4D.Entity
	var $stage; $r : Object
	var $like : Text:="@"+Replace string(Form.filter; "@"; "")+"@"
	var $band : Text
	var $area; $kwh; $co2 : Real
	var $a : 4D.Entity
	$rows:=[]
	$band:=Form.dd_band.index=0 ? "" : (Form.dd_band.index=8 ? "?" : Form.dd_band.values[Form.dd_band.index])
	For each ($p; ds.Property.query("name = :1 or city = :1 or client.name = :1 or code = :1"; $like).orderBy("name"))
		$stage:=cs.PerformanceService.me.stage($p)
		$r:={ID: $p.ID; name: $p.name; storeys: $p.storeys; floorArea: $p.floorArea; yearBuilt: $p.yearBuilt; type: $p.buildingType; band: cs.PerformanceService.me.bandNow($p); site: $stage.key="onSite"}
		If (($band="") || ($r.band=$band))
			$rows.push($r)
			$area+=$p.floorArea
			$a:=cs.SurveyService.me.current($p.ID)
			If ($a#Null)
				$kwh+=$a.delivered
				$co2+=$a.co2
			End if
		End if
	End for each
	Case of
		: (Form.dd_order.index=1)
			$rows:=$rows.orderBy("band asc, name asc")
		: (Form.dd_order.index=2)
			$rows:=$rows.orderBy("floorArea desc")
	End case
	$shown:=$rows.slice(0; 18)
	Form.streetIDs:=$shown.extract("ID")
	Form.streetPic:=This.img(This.d.street($shown; This.propertyID; 1310; 290; This.prefs.current.showLabels))
	Form.streetSummary:=String($rows.length)+" buildings, "+This.f.num($area)+" m². Assessed use "+This.f.energy($kwh)+" and "+This.f.tonnes($co2)+" CO₂e a year."+($rows.length>18 ? (" Showing the first 18; narrow the filter to see others.") : "")
	Form.lb_exc_rows:=cs.PerformanceService.me.exceptions()
	Form.excNote:=String(Form.lb_exc_rows.length)+" items, double-click to solve"
	This.showPlaque()

Function showPlaque()
	var $p : 4D.Entity:=This.property()
	var $a : 4D.Entity
	var $stage; $after : Object
	var $w : 4D.Entity
	If ($p=Null)
		Form.plaque:={name: "No building yet"; address: "Add the first building to begin."; stage: ""; text: ""}
		Form.plaquePic:=This.img(This.d.ladder(Null; Null; 500; 104))
		return 
	End if
	$a:=cs.SurveyService.me.current($p.ID)
	$stage:=cs.PerformanceService.me.stage($p)
	Form.stage:=$stage
	$w:=$p.projects.query("status # :1"; "cancelled").orderBy("ID desc").first()
	If ($w#Null)
		$after:=cs.ScenarioService.me.evaluate($w.quotation.scenario).after
	End if
	Form.plaquePic:=This.img(This.d.ladder($a=Null ? Null : $a.results; $after; 500; 104))
	Form.plaque:={name: $p.name; address: $p.address+", "+$p.postcode+" "+$p.city+"\r"+$p.client.name+", "+$p.client.contactName; stage: $stage.text; text: $p.buildingType+" of "+String($p.yearBuilt)+", "+This.f.num($p.floorArea)+" m² on "+String($p.storeys)+" storeys.\r"+($a=Null ? "No energy assessment yet." : ("Uses "+This.f.energy($a.delivered)+" a year, "+This.f.money($a.cost)+", "+This.f.tonnes($a.co2)+" CO₂e."))}

// ------------------------------------------------------------- 2 building
Function showBuilding()
	var $p : 4D.Entity:=This.property()
	var $e; $a; $s : 4D.Entity
	var $rows : Collection
	If ($p=Null)
		return 
	End if
	$rows:=[]
	For each ($e; $p.surveys.orderBy("scheduledOn desc, ID desc"))
		$rows.push({ID: $e.ID; number: $e.number; status: This.words($e.status); date: This.f.day($e.scheduledOn)})
	End for each
	Form.lb_surveys_rows:=$rows
	$rows:=[]
	For each ($e; $p.assessments.orderBy("version desc"))
		$rows.push({ID: $e.ID; number: $e.number; band: $e.band; intensity: This.f.num($e.intensity); status: This.words($e.status)})
	End for each
	Form.lb_asm_rows:=$rows
	$a:=cs.SurveyService.me.current($p.ID)
	This.showSection($a)
	Form.ladderTitle:=$a=Null ? "Energy band: not assessed" : ("Band "+$a.band+", "+This.f.num($a.intensity)+" kWh of primary energy per m²"+((cs.EnergyModel.me.bandOf($a.intensity; cs.EnergyModel.me.energyLimits())<cs.EnergyModel.me.bands().indexOf($a.band)) ? "; carbon decides the band" : ""))
	Form.ladderPic:=This.img(This.d.ladder($a=Null ? Null : $a.results; Null; 640; 104))
	Form.facts:=$p.name+", "+$p.address+", "+$p.postcode+" "+$p.city+"\rClimate: "+This.f.num($p.hdd)+" degree days a year. "+$p.hddSource+($a=Null ? "" : (($a.hdd=$p.hdd) ? "." : (". The current assessment used "+This.f.num($a.hdd)+"; issue a new one to update it.")))
	If ($a#Null)
		Form.facts:=Form.facts+"\rYearly use "+This.f.energy($a.delivered)+", "+This.f.money($a.cost)+", "+This.f.tonnes($a.co2)+" CO₂e. Assessment "+$a.number+" of "+This.f.day($a.issuedOn)+"."
	End if
	This.showNear($p; $a)
	$s:=$p.surveys.orderBy("scheduledOn desc, ID desc").first()
	This.showElements($s)

Function words($status : Text) : Text
	Case of
		: ($status="inProgress")
			return "in progress"
		: ($status="onSite")
			return "on site"
	End case
	return $status

Function showSection($a : 4D.Entity)
	Form.sectionPic:=This.img(This.d.section($a=Null ? Null : $a.results; Null; This.property().storeys; 650; 436; This.picked))

Function showElements($s : 4D.Entity)
	var $e : 4D.Entity
	var $rows : Collection:=[]
	var $names : Collection:=["failed"; "poor"; "worn"; "fair"; "sound"]
	Form.surveyID:=$s=Null ? 0 : $s.ID
	Form.elementsTitle:=$s=Null ? "Findings: no survey yet" : ("Findings of "+$s.number+", "+$s.engineer.name+": "+$s.heatingSystem+", "+This.f.dec($s.airChange; 2)+" air changes/h")
	If ($s#Null)
		For each ($e; $s.elements.orderBy("ID"))
			If ((This.picked="") || ($e.kind=This.picked))
				$rows.push({label: $e.label; area: This.f.num($e.area); u: This.f.dec($e.uValue; 2); condition: String($e.condition)+", "+$names[($e.condition-1)]; remark: $e.remark})
			End if
		End for each
	End if
	Form.lb_elements_rows:=$rows
	This.enable(["btnRecord"]; ($s#Null) && (["planned"; "inProgress"].indexOf($s=Null ? "" : $s.status)>=0))
	This.enable(["btnAssess"]; ($s#Null) && (($s=Null ? "" : $s.status)="completed"))
	This.enable(["btnDossier"]; cs.SurveyService.me.current(This.propertyID)#Null)

Function showNear($p : 4D.Entity; $a : 4D.Entity)
	var $n : Object:=cs.BenchmarkAPI.new().standing($p.postcode; $a=Null ? "?" : $a.band)
	Form.nearTitle:="Homes around "+$p.postcode+" "+$p.city
	Form.nearPic:=This.img(This.d.neighbours($n.rows; $a=Null ? "" : $a.band; 630; 146))
	Form.nearNote:=$n.total=0 ? "Source: ADEME register of energy certificates for existing dwellings." : (This.f.num($n.total)+" certificates, ADEME open data, fetched "+$n.fetchedAt+($a=Null ? "." : (". "+This.f.dec($n.betterPct; 0)+" % have a better band. Dwellings only, for orientation.")))

// ------------------------------------------------------------- 3 scenarios
Function showScenarios()
	var $s; $q : 4D.Entity
	var $rows; $cmp : Collection
	var $r : Object
	var $a : 4D.Entity:=cs.SurveyService.me.current(This.propertyID)
	$rows:=[]
	$cmp:=[]
	Form.evaluated:={}
	For each ($s; ds.Scenario.query("propertyID = :1"; This.propertyID).orderBy("ID desc"))
		$r:=cs.ScenarioService.me.evaluate($s)
		Form.evaluated[String($s.ID)]:=$r
		$rows.push({ID: $s.ID; name: $s.name; bands: $r.before.band+" → "+$r.after.band; status: $s.status})
		If ($s.items.length>0)
			$cmp.push({ID: $s.ID; name: $s.name; band: $r.after.band; net: $r.net; saving: $r.savingPct; co2: $r.co2Saving; npv: $r.npv; payback: $r.payback})
		End if
	End for each
	Form.lb_scn_rows:=$rows
	If ((ds.Scenario.get(This.scenarioID)=Null) && ($rows.length>0))
		This.scenarioID:=$rows[0].ID
	End if
	Form.lb_scn_item:=$rows.query("ID = :1"; This.scenarioID).first()
	This.selectRow("lb_scn"; $rows; This.scenarioID)
	Form.cmpPic:=This.img(This.d.compare($cmp.slice(0; 4); This.scenarioID; 482; 228))
	$rows:=[]
	For each ($q; ds.Quotation.query("propertyID = :1"; This.propertyID).orderBy("ID desc"))
		$rows.push({ID: $q.ID; number: $q.number; net: This.f.money($q.netTotal); status: $q.status})
	End for each
	Form.lb_quo_rows:=$rows
	// keep the selected quotation, or fall back to the newest one of this building
	var $keep : Integer:=Form.lb_quo_item=Null ? 0 : Num(Form.lb_quo_item.ID)
	Form.lb_quo_item:=Null
	If ($rows.length>0)
		Form.lb_quo_item:=$rows[0]
	End if
	If ($rows.extract("ID").indexOf($keep)>0)
		Form.lb_quo_item:=$rows[$rows.extract("ID").indexOf($keep)]
	End if
	This.selectRow("lb_quo"; $rows; Form.lb_quo_item=Null ? 0 : Form.lb_quo_item.ID)
	This.enable(["btnScnNew"]; $a#Null)
	This.showScenario()
	This.enableQuotes()

Function selectRow($list : Text; $rows : Collection; $id : Integer)
	var $i : Integer:=$rows.extract("ID").indexOf($id)
	If ($i>=0)
		LISTBOX SELECT ROW(*; $list; $i+1; lk replace selection)
		// the command writes the item of the list as it was last drawn; store the new one after it
		Form[$list+"_item"]:=$rows[$i]
	Else
		LISTBOX SELECT ROW(*; $list; 0; lk remove from selection)
	End if

Function enableQuotes()
	var $st : Text:=Form.lb_quo_item=Null ? "" : Form.lb_quo_item.status
	This.enable(["btnIssueQ"]; $st="draft")
	This.enable(["btnAccept"; "btnDecline"]; $st="issued")
	This.enable(["btnProposal"]; ($st#"") && ($st#"draft"))

Function showScenario()
	var $s; $m; $item : 4D.Entity
	var $r; $st : Object
	var $rows; $steps : Collection
	var $draft : Boolean
	$s:=ds.Scenario.get(This.scenarioID)
	$rows:=[]
	If (($s=Null) || ($s.propertyID#This.propertyID))
		Form.measuresTitle:="Measures"
		Form.lb_meas_rows:=$rows
		Form.warning:=cs.SurveyService.me.current(This.propertyID)=Null ? "This building needs an energy assessment first." : "Create a scenario to choose measures."
		Form.scnPic:=This.img(This.d.section(Null; Null; 3; 482; 326; ""))
		Form.scenarioText:=""
		Form.wfPic:=This.img(This.d.waterfall([]; 478; 230))
		Form.assume:={}
		This.enable(["btnScnCopy"; "btnQuote"; "btnAssume"]; False)
		return 
	End if
	$r:=Form.evaluated[String($s.ID)]
	$draft:=$s.status="draft"
	Form.measuresTitle:=$s.name+($draft ? ": tick measures, change quantities" : (": "+$s.status+", read only"))
	For each ($m; ds.Measure.all().orderBy("seq"))
		$item:=$s.items.query("measureID = :1"; $m.ID).first()
		$rows.push({ID: $m.ID; on: $item#Null; name: $m.name; quantity: $item=Null ? 0 : Round($item.quantity; 0); unit: $m.unit; unitCost: $item=Null ? This.f.dec(cs.ScenarioService.me.unitCost($m; cs.Clock.me.today()); 0) : This.f.dec($item.unitCost; 0); cost: $item=Null ? "" : This.f.num($item.quantity*$item.unitCost)})
	End for each
	Form.lb_meas_rows:=$rows
	OBJECT SET ENTERABLE(*; "lb_meas_c0"; $draft)
	OBJECT SET ENTERABLE(*; "lb_meas_c2"; $draft)
	Form.warning:=$r.warnings.join(" ")
	Form.assume:={grantPct: $s.grantPct; discountPct: $s.discountPct; escalationPct: $s.escalationPct; horizonYears: $s.horizonYears}
	Form.scnPic:=This.img(This.d.section($r.after; $r.before; This.property().storeys; 482; 326; ""))
	Form.scenarioText:="Invest "+This.f.money($r.investment)+", "+This.f.money($r.net)+" after grant. Save "+This.f.money($r.saving)+" in year one.\rPayback "+($r.payback>=99 ? "not reached" : (This.f.dec($r.payback; 1)+" years"))+", net present value "+This.f.money($r.npv)+", return "+($r.irr<=-99 ? "not reached" : This.f.pct($r.irr))+"."
	$steps:=[{label: "Today"; value: $r.before.delivered/1000; kind: "total"; text: This.f.num($r.before.delivered/1000); tone: "ink"}]
	For each ($st; $r.steps)
		$steps.push({label: $st.name; value: -$st.saving/1000; kind: "delta"; text: ($st.saving>=0 ? "−" : "+")+This.f.num(Abs($st.saving)/1000); tone: $st.saving>=0 ? "good" : "bad"})
	End for each
	$steps.push({label: "After works"; value: $r.after.delivered/1000; kind: "total"; text: This.f.num($r.after.delivered/1000); tone: ""})
	Form.wfPic:=This.img(This.d.waterfall($steps; 478; 230))
	This.enable(["btnScnCopy"]; True)
	This.enable(["btnQuote"]; ($draft || ($s.status="quoted")) && ($s.items.length>0))
	This.enable(["btnAssume"]; $draft)

// ------------------------------------------------------------- 4 works
Function project() : 4D.Entity
	var $p : 4D.Entity
	If (This.projectID=0)
		$p:=ds.Project.query("propertyID = :1 and status # :2"; This.propertyID; "cancelled").orderBy("ID desc").first()
		This.projectID:=$p=Null ? 0 : $p.ID
	End if
	return ds.Project.get(This.projectID)

Function showWorks()
	var $p; $ph; $c; $r : 4D.Entity
	var $rows; $bars : Collection
	var $live : 4D.EntitySelection
	var $today : Date:=cs.Clock.me.today()
	var $svc : cs.ProjectService:=cs.ProjectService.me
	$p:=This.project()
	$live:=ds.Project.query("status in :1"; ["planned"; "onSite"])
	If ($p#Null)
		$live:=$live.or($p)
	End if
	$rows:=[]
	For each ($r; $live.orderBy("startOn, ID"))
		$bars:=[]
		For each ($ph; $r.phases.orderBy("seq"))
			$c:=$ph.commitments.query("status # :1"; "cancelled").first()
			$bars.push({ID: $ph.ID; seq: $ph.seq; name: $ph.name; status: $ph.status; from: $ph.status="planned" ? $ph.plannedStart : $ph.actualStart; to: $ph.status="completed" ? $ph.actualEnd : $ph.plannedEnd; firm: $c=Null ? "" : $c.contractor.name; late: ($ph.status#"completed") && ($ph.plannedEnd<$today)})
		End for each
		$rows.push({name: $r.property.name; note: $r.number+", "+This.words($r.status); picked: $r.ID=This.projectID; phases: $bars})
	End for each
	Form.ganttPic:=This.img(This.d.gantt($rows; This.phaseID; $today; 1310; 268))
	$rows:=[]
	Form.lb_orders_rows:=[]
	Form.lb_res_rows:=[]
	If ($p=Null)
		Form.phasesTitle:="No project for this building yet"
		Form.phaseNote:="Accept a quotation on the Scenarios page to create one."
		Form.lb_phases_rows:=$rows
		This.enable(["btnPhStart"; "btnPhDone"; "btnPrjCancel"; "btnCommit"; "btnOrdCancel"; "btnOrdPDF"]; False)
		return 
	End if
	Form.phasesTitle:=$p.number+", managed by "+$p.manager.name+", "+This.words($p.status)
	For each ($ph; $p.phases.orderBy("seq"))
		$rows.push({ID: $ph.ID; name: String($ph.seq)+". "+$ph.name; status: This.words($ph.status); when: This.f.shortDay($ph.plannedStart)+" – "+This.f.shortDay($ph.plannedEnd); budget: This.f.num($svc.allowance($ph)); ordered: This.f.num($svc.committed($ph))})
	End for each
	Form.lb_phases_rows:=$rows
	If ($rows.query("ID = :1"; This.phaseID).length=0)
		$ph:=$p.phases.query("status # :1"; "completed").orderBy("seq").first()
		This.phaseID:=$ph=Null ? $rows[0].ID : $ph.ID
	End if
	This.selectRow("lb_phases"; $rows; This.phaseID)
	$rows:=[]
	For each ($c; $p.commitments.orderBy("ID"))
		$rows.push({ID: $c.ID; firm: $c.contractor.name; phase: String($c.phase.seq)+". "+$c.phase.name; amount: This.f.num($c.amount); status: $c.status})
	End for each
	Form.lb_orders_rows:=$rows
	Form.lb_orders_item:=Null
	$rows:=[]
	For each ($r; $p.reservations.query("status # :1"; "released").orderBy("phaseID, ID"))
		$rows.push({materialID: $r.materialID; name: $r.material.name; quantity: This.f.num($r.quantity); status: $r.status})
	End for each
	Form.lb_res_rows:=$rows
	This.enablePhase()

Function enablePhase()
	var $ph : 4D.Entity:=ds.Phase.get(This.phaseID)
	var $live : Boolean
	var $free : Real
	If ($ph=Null)
		return 
	End if
	$live:=["planned"; "onSite"].indexOf($ph.project.status)>=0
	This.enable(["btnPhStart"]; $live && ($ph.status="planned"))
	This.enable(["btnPhDone"]; $live && ($ph.status="inProgress"))
	This.enable(["btnCommit"]; $live && ($ph.status#"completed"))
	This.enable(["btnPrjCancel"]; $ph.project.status="planned")
	This.enable(["btnOrdPDF"; "btnOrdCancel"]; Form.lb_orders_item#Null)
	$free:=cs.ProjectService.me.allowance($ph)-cs.ProjectService.me.committed($ph)
	Form.phaseNote:=$ph.name+": trade "+$ph.trade+". "+This.f.money($free)+" of the budget is not ordered."+($ph.reservations.query("status = :1"; "short").length>0 ? " Material is short." : "")

// ------------------------------------------------------------- 5 cost control
Function showCosts()
	var $p; $o; $i : 4D.Entity
	var $r : Object
	var $rows : Collection
	$p:=This.project()
	Form.lb_chg_rows:=[]
	Form.lb_inv_rows:=[]
	Form.lb_chg_item:=Null
	Form.lb_inv_item:=Null
	This.enableCosts()
	If ($p=Null)
		Form.costTitle:="No project for this building yet"
		Form.costPic:=This.img(This.d.waterfall([]; 890; 298))
		Form.costHead:="Nothing to control"
		Form.costSub:="Accept a quotation on the Scenarios page to create a project."
		Form.costText:=""
		return 
	End if
	$r:=cs.ProjectService.me.position($p)
	Form.costTitle:="From quotation to forecast margin, "+$p.number+" (€ thousand)"
	Form.costPic:=This.img(This.d.waterfall(This.costSteps($r); 890; 298))
	Form.costHead:="Margin "+This.f.money($r.margin)+", "+This.f.pct($r.marginPct)
	Form.costSub:=$p.property.name+", "+This.words($p.status)+". The margin covers engineering, supervision and contingency."
	Form.costText:="Contract\r   Quotation "+This.f.money($r.original)+"\r   Approved changes "+This.f.money($r.changes)+"\r   Revised contract "+This.f.money($r.contract)+"\r\rCost\r   Ordered "+This.f.money($r.committed)+"\r   Still to order "+This.f.money($r.toCommit)+"\r   Changes waiting for a decision "+This.f.money($r.pending)+"\r   Forecast "+This.f.money($r.forecast)+"\r\rInvoices\r   Approved "+This.f.money($r.invoiced)+"\r   Waiting "+This.f.money($r.waiting)
	$rows:=[]
	For each ($o; $p.changes.orderBy("ID desc"))
		$rows.push({ID: $o.ID; number: $o.number; title: $o.title; phase: $o.phase.name; cost: This.f.num($o.costImpact); client: This.f.num($o.clientImpact); days: String($o.daysImpact); status: $o.status})
	End for each
	Form.lb_chg_rows:=$rows
	$rows:=[]
	For each ($i; ds.Invoice.query("commitment.projectID = :1"; $p.ID).orderBy("ID desc"))
		$rows.push({ID: $i.ID; reference: $i.reference; firm: $i.contractor.name; order: $i.commitment.number; amount: This.f.num($i.amount); received: This.f.shortDay($i.receivedOn); status: $i.status})
	End for each
	Form.lb_inv_rows:=$rows
	This.enable(["btnChgNew"]; ["planned"; "onSite"].indexOf($p.status)>=0)
	This.enable(["btnInvNew"]; $p.commitments.query("status # :1"; "cancelled").length>0)

Function costSteps($r : Object) : Collection
	var $s : Collection:=[{label: "Works quoted"; value: $r.works; kind: "total"; tone: "ink"}; {label: "Contingency"; value: $r.contingency; kind: "delta"; tone: "soft"}; {label: "Engineering fee"; value: $r.fee; kind: "delta"; tone: "soft"}; {label: "Approved changes"; value: $r.changes; kind: "delta"; tone: "good"}; {label: "Revised contract"; value: $r.contract; kind: "total"; tone: "ink"}; {label: "Ordered"; value: -$r.committed; kind: "delta"; tone: ""}; {label: "Still to order"; value: -$r.toCommit; kind: "delta"; tone: "soft"}; {label: "Undecided changes"; value: -$r.pending; kind: "delta"; tone: "warn"}; {label: "Forecast margin"; value: $r.margin<0 ? 0 : $r.margin; kind: "total"; tone: $r.margin<0 ? "bad" : "good"}]
	var $o : Object
	For each ($o; $s)
		$o.text:=($o.value<0 ? "−" : "")+This.f.dec(Abs($o.value)/1000; 1)
	End for each
	return $s

Function enableCosts()
	This.enable(["btnChgNew"; "btnInvNew"]; False)
	This.enableDecisions()

Function enableDecisions()
	This.enable(["btnChgOK"; "btnChgNo"]; (Form.lb_chg_item=Null ? "" : Form.lb_chg_item.status)="raised")
	This.enable(["btnInvOK"; "btnInvNo"]; (Form.lb_inv_item=Null ? "" : Form.lb_inv_item.status)="received")

// ------------------------------------------------------------- 6 performance
Function showPerformance()
	var $p; $e : 4D.Entity
	var $v; $m : Object
	var $rows; $series : Collection
	var $r : 4D.Entity
	$rows:=[]
	For each ($e; ds.Project.query("status = :1"; "completed").orderBy("completedOn desc"))
		$m:=cs.PerformanceService.me.verify($e)
		$rows.push({ID: $e.ID; propertyID: $e.propertyID; name: $e.property.name; scenario: $e.quotation.scenario.name; completed: This.f.day($e.completedOn); bands: $m.evaluation.before.band+" → "+$m.evaluation.after.band; months: String($m.months); expected: This.f.energy($m.expected); actual: This.f.energy($m.actual); gap: ($m.gapPct>0 ? "+" : "")+This.f.pct($m.gapPct); verdict: $m.verdict="confirmed" ? "Projection confirmed" : ($m.verdict="collecting" ? "Collecting readings" : "Uses more than projected")})
	End for each
	Form.lb_done_rows:=$rows
	$p:=This.project()
	If (($p#Null) && (($p=Null ? "" : $p.status)="completed"))
		$v:=cs.PerformanceService.me.verify($p)
		Form.perfTitle:=$p.property.name+": metered energy since completion on "+This.f.day($p.completedOn)
		Form.perfPic:=This.img(This.d.monthly($v.series; 890; 344))
		This.enable(["btnVerify"]; $v.months>=3)
		Form.verdict:={head: $v.verdict="confirmed" ? "Projection confirmed" : ($v.verdict="collecting" ? "Collecting readings" : "Uses more than projected"); sub: "Corrected for the degree days of each month. A gap above "+This.f.dec(cs.PerformanceService.me.tolerance(); 0)+" % raises an exception."; text: String($v.months)+" months of readings\r\rMetered "+This.f.energy($v.actual)+"\rProjected "+This.f.energy($v.expected)+"\rGap "+($v.gapPct>0 ? "+" : "")+This.f.pct($v.gapPct)+"\r\rWithout the works "+This.f.energy($v.baseline)+"\rSaved so far "+This.f.energy($v.saved)+"\rThat is "+This.f.dec($v.realisedPct; 0)+" % of the promised saving."+($v.verdict="underperforming" ? "\r\rNext: plan a survey to check controls, ventilation and occupancy." : "")}
	Else
		// before works: show the metered history next to the assessed use
		$series:=[]
		$e:=cs.SurveyService.me.current(This.propertyID)
		If ($e#Null)
			For each ($r; ds.MeterReading.query("propertyID = :1"; This.propertyID).orderBy("period"))
				$series.push({period: $r.period; actual: $r.kWh; expected: cs.EnergyModel.me.month($e.results; $e.hdd; $r.hdd); baseline: cs.EnergyModel.me.month($e.results; $e.hdd; $r.hdd)})
			End for each
		End if
		Form.perfTitle:=This.property().name+": metered energy against the assessment, before works"
		Form.perfPic:=This.img(This.d.monthly($series; 890; 344))
		This.enable(["btnVerify"]; False)
		Form.verdict:={head: "Not renovated yet"; sub: "Select a renovated building below to check its projection."; text: $series.length=0 ? "No meter readings or no assessment for this building." : (String($series.length)+" months of readings\r\rMetered "+This.f.energy($series.sum("actual"))+"\rAssessment model "+This.f.energy($series.sum("expected"))+"\r\rA close match means the assessment is a sound base for projections.")}
	End if

// ------------------------------------------------------------- 7 resources
Function showResources()
	var $e; $price : 4D.Entity
	var $rows : Collection
	var $res; $short : Real
	var $live : 4D.EntitySelection
	$rows:=[]
	For each ($e; ds.Contractor.all().orderBy("trade, name"))
		$live:=$e.commitments.query("status = :1"; "committed")
		$rows.push({ID: $e.ID; name: $e.name; trade: $e.trade; rating: This.f.dec($e.rating; 1); insured: This.f.day($e.insuredUntil); crews: String($e.maxParallel); live: $live.length=0 ? "free" : (String($live.length)+", until "+This.f.shortDay($live.max("endOn")))})
	End for each
	Form.lb_firms_rows:=$rows
	$rows:=[]
	For each ($e; ds.Material.all().orderBy("name"))
		$res:=cs.StockService.me.reserved($e.ID)
		$short:=Num($e.reservations.query("status = :1"; "short").sum("quantity"))
		$rows.push({ID: $e.ID; name: $e.name; unit: $e.unit; stock: This.f.num($e.stockQty); reserved: This.f.num($res); free: This.f.num($e.stockQty-$res); short: $short=0 ? "" : This.f.num($short); state: $short>0 ? "order now" : (($e.stockQty-$res)<=$e.reorderLevel ? "reorder" : "sufficient")})
	End for each
	Form.lb_stock_rows:=$rows
	If (Form.lb_stock_item#Null)
		This.selectRow("lb_stock"; $rows; Form.lb_stock_item.ID)
		Form.lb_stock_item:=$rows.query("ID = :1"; Form.lb_stock_item.ID).first()
	End if
	$rows:=[]
	For each ($e; ds.Measure.all().orderBy("seq"))
		$price:=$e.prices.query("validFrom <= :1"; cs.Clock.me.today()).orderBy("validFrom desc").first()
		$rows.push({code: $e.code; name: $e.name; category: $e.category; unit: $e.unit; effect: This.effectText($e); life: String($e.lifeYears)+" yrs"; price: This.f.cents($price.unitCost); since: This.f.day($price.validFrom); description: $e.description})
	End for each
	Form.lb_lib_rows:=$rows

Function effectText($m : 4D.Entity) : Text
	Case of
		: (cs.EnergyModel.me.kinds().indexOf($m.effect)>=0)
			return "U-value down to "+This.f.dec($m.targetValue; 2)
		: ($m.effect="air")
			return This.f.dec($m.targetValue; 1)+" air changes/h"
		: ($m.effect="hrv")
			return "Ventilation loss × "+This.f.dec($m.targetValue; 1)
		: ($m.effect="controls")
			return "Heat demand × "+This.f.dec($m.targetValue; 2)
		: ($m.effect="pv")
			return This.f.num($m.targetValue)+" kWh a year per kWp"
	End case
	return "Efficiency "+This.f.dec($m.targetValue; 2)+", "+$m.fuel

// ------------------------------------------------------------- 8 documents
Function showDocuments()
	var $e : 4D.Entity
	var $rows : Collection:=[]
	For each ($e; ds.IssuedDocument.all().orderBy("ID desc"))
		$rows.push({ID: $e.ID; number: $e.number; kind: cs.DocumentService.me.kinds()[$e.kind]; title: $e.title+($e.snapshot.reference=Null ? "" : (", "+$e.snapshot.reference)); site: $e.property.name; version: String($e.version); issued: This.f.day($e.issuedOn)})
	End for each
	Form.lb_docs_rows:=$rows
	Form.lb_docs_item:=Null
	This.enable(["btnReprint"]; False)

Function publish($kind : Text; $id : Integer) : Object
	var $r : Object:=cs.DocumentService.me.issue($kind; $id)
	This.report($r)
	If ($r.success && ($r.file#Null) && (Storage.run=Null))
		OPEN URL($r.file.platformPath)
	End if
	return $r

// ------------------------------------------------------------- 9 search
Function showSearch()
	If (Form.lb_results_rows=Null)
		This.runSearch(False)
	End if

Function runSearch($remember : Boolean)
	var $r : Object
	Form.q.type:=Form.dd_qType.index=0 ? "" : Form.dd_qType.values[Form.dd_qType.index]
	Form.q.status:=Form.dd_qStatus.index=0 ? "" : Form.dd_qStatus.values[Form.dd_qStatus.index]
	If ((Form.q.from#!00-00-00!) && (Form.q.to#!00-00-00!) && (Form.q.from>Form.q.to))
		Form.resultTitle:="The first date is after the last date."
		Form.lb_results_rows:=[]
		Form.lb_facets_rows:=[]
		return 
	End if
	$r:=cs.SearchService.me.run(Form.q)
	Form.allResults:=$r.rows
	Form.lb_results_rows:=$r.rows
	Form.lb_facets_rows:=[{type: "Everything"; count: $r.rows.length}].combine($r.counts)
	Form.resultTitle:=$r.rows.length=0 ? "Nothing found. Try fewer words or clear a filter." : (String($r.rows.length)+" records, double-click to open")
	If ($remember && ($r.rows.length>0) && (This.describe(Form.q)#""))
		This.prefs.remember("history"; {label: This.describe(Form.q); q: This.packQuery(Form.q)}; 8)
		This.loadSaved()
	End if

Function describe($q : Object) : Text
	var $t : Collection:=[]
	If ($q.text#"")
		$t.push("“"+$q.text+"”")
	End if
	If ($q.type#"")
		$t.push($q.type)
	End if
	If ($q.status#"")
		$t.push($q.status)
	End if
	If ($q.from#!00-00-00!)
		$t.push("from "+This.f.iso($q.from))
	End if
	If ($q.to#!00-00-00!)
		$t.push("to "+This.f.iso($q.to))
	End if
	If ($q.min#0)
		$t.push("≥ "+This.f.money($q.min))
	End if
	If ($q.max#0)
		$t.push("≤ "+This.f.money($q.max))
	End if
	return $t.join(", ")

// Dates are stored as text so the preference file reads the same everywhere.
Function packQuery($q : Object) : Object
	return {text: $q.text; type: $q.type; status: $q.status; from: $q.from=!00-00-00! ? "" : ("d"+This.f.iso($q.from)); to: $q.to=!00-00-00! ? "" : ("d"+This.f.iso($q.to)); min: $q.min; max: $q.max}

Function useQuery($p : Object)
	Form.q:={text: $p.text; type: $p.type; status: $p.status; from: $p.from="" ? !00-00-00! : This.f.fromIso(Substring($p.from; 2)); to: $p.to="" ? !00-00-00! : This.f.fromIso(Substring($p.to; 2)); min: $p.min; max: $p.max}
	Form.dd_qType.index:=$p.type="" ? 0 : Form.dd_qType.values.indexOf($p.type)
	Form.dd_qStatus.index:=$p.status="" ? 0 : Form.dd_qStatus.values.indexOf($p.status)
	This.runSearch(False)

// ------------------------------------------------------------- 10 settings
Function showSettings()
	var $e : 4D.Entity
	var $rows : Collection:=[]
	Form.systemClock:=cs.Clock.me.isSystem()
	Form.prefPath:="Theme in use: "+This.theme.name+". Preferences are stored outside the business data:\r"+This.prefs.file.path
	Form.dataText:=String(ds.Client.all().length)+" clients, "+String(ds.Property.all().length)+" buildings, "+String(ds.Survey.all().length)+" surveys\r"+String(ds.Scenario.all().length)+" scenarios, "+String(ds.Quotation.all().length)+" quotations, "+String(ds.Project.all().length)+" projects\r"+String(ds.Commitment.all().length)+" orders, "+String(ds.Invoice.all().length)+" invoices, "+This.f.num(ds.MeterReading.all().length)+" meter readings\r"+This.f.num(ds.AuditEntry.all().length)+" audited changes\r\rData file:\r"+File(Data file; fk platform path).path
	For each ($e; ds.ApiLog.all().orderBy("ID desc").slice(0; 100))
		$rows.push({when: Replace string(Substring($e.fetchedAt; 1; 19); "T"; " "); service: $e.service; status: $e.httpStatus=0 ? "none" : String($e.httpStatus); url: $e.url; detail: $e.detail})
	End for each
	Form.lb_api_rows:=$rows
	$rows:=[]
	For each ($e; ds.AuditEntry.all().orderBy("ID desc").slice(0; 200))
		$rows.push({when: $e.atTime; entity: $e.entity; from: $e.fromState; to: $e.toState; detail: $e.detail})
	End for each
	Form.lb_audit_rows:=$rows

Function savePreferences()
	var $c : Object:=This.prefs.current
	var $themes : Collection:=["drafting"; "limewash"; "terracotta"]
	var $modes : Collection:=["system"; "light"; "dark"]
	var $accents : Collection:=["brick"; "teal"; "amber"; "indigo"]
	$c.theme:=$themes[Form.dd_theme.index]
	$c.appearance:=$modes[Form.dd_appearance.index]
	$c.accent:=$accents[Form.dd_accent.index]
	$c.density:=Form.dd_density.index=1 ? "compact" : "comfortable"
	$c.landing:=Form.dd_landing.index+1
	$c.showLabels:=Form.showLabels
	This.prefs.save()
	This.applyTheme()
	This.refresh()

// ------------------------------------------------------------- tour
Function welcome()
	Form.tourTitle:="Welcome to Retrofit"
	Form.tourText:="Take the guided tour: it follows one building from survey to signed contract, then checks a finished one against its meters."
	This.tourButtons(False)

Function tourButtons($on : Boolean)
	var $n : Text
	For each ($n; ["btnTourDo"; "btnTourBack"; "btnTourNext"; "btnTourEnd"])
		OBJECT SET VISIBLE(*; $n; $on)
	End for each

Function tour($step : Integer)
	var $s : Object
	If ($step>=cs.Tour.me.steps().length)
		This.endTour()
		return 
	End if
	This.tourStep:=$step<0 ? 0 : $step
	$s:=cs.Tour.me.steps()[This.tourStep]
	Form.tourTitle:=String(This.tourStep+1)+" of "+String(cs.Tour.me.steps().length)+". "+$s.title
	Form.tourText:=$s.text
	This.tourButtons(True)
	This.enable(["btnTourBack"]; This.tourStep>0)
	cs.Tour.me.show(This; This.tourStep)

Function endTour()
	This.tourStep:=-1
	This.prefs.set("tourSeen"; True)
	This.welcome()
	Form.tourTitle:="Tour finished"
	Form.tourText:="Everything you did is stored in the data file. Settings can restore the demonstration data."

// ------------------------------------------------------------- dialogs
Function sheet($kind : Text; $data : Object) : Object
	var $win : Integer
	var $o : Object:=OB Copy($data)
	$o.kind:=$kind
	$win:=Open form window("Sheet"; Movable form dialog box; Horizontally centered; Vertically centered)
	DIALOG("Sheet"; $o)
	CLOSE WINDOW($win)
	return $o.result

// ------------------------------------------------------------- events
Function handle($e : Object)
	var $n : Text:=String($e.objectName)
	Case of
		: ($e.code=On Load)
			// the constructor has prepared the window
		: ($e.code=On Unload)
			This.prefs.save()
		: ($e.code=On Timer)
			SET TIMER(0)
			cs.Evidence.me.step(This)
		: ($e.code=On Clicked) && ($n="sc_find")
			This.go(9)
			GOTO OBJECT(*; "in_q")
		: ($e.code=On Clicked) && (Position("sc_"; $n)=1)
			This.go(Num(Substring($n; 4)))
		: ($e.code=On Clicked)
			This.clicked($n)
		: ($e.code=On Double Clicked)
			This.opened($n)
		: ($e.code=On Selection Change)
			This.selected($n)
		: ($e.code=On Data Change)
			This.changed($n)
	End case

Function hit($pic : Text) : Text
	return SVG Find element ID by coordinates(*; $pic; MouseX; MouseY)

Function idOf($hit : Text; $prefix : Text) : Integer
	return Position($prefix; $hit)=1 ? Num(Substring($hit; Length($prefix)+1)) : 0

Function clicked($n : Text)
	var $id : Integer
	var $r : Object
	var $e : 4D.Entity
	var $h : Text
	Case of
		: ($n="navPic")
			$id:=This.idOf(This.hit($n); "nav-")
			If ($id>0)
				This.go($id)
			End if
		: ($n="streetPic")
			$id:=This.idOf(This.hit($n); "prop-")
			If ($id>0)
				This.selectProperty($id)
				This.showStreet()
			End if
		: ($n="sectionPic")
			$h:=This.hit($n)
			If (Position("el-"; $h)=1)
				$h:=Substring($h; 4)
				This.picked:=(This.picked=$h) ? "" : $h
				If ($h="air")
					This.say("Air leaks"; "The survey measures air changes per hour for the whole building.")
					This.picked:=""
				End if
			Else
				This.picked:=""
			End if
			This.showSection(cs.SurveyService.me.current(This.propertyID))
			This.showElements(ds.Survey.get(Form.surveyID))
		: ($n="cmpPic")
			$id:=This.idOf(This.hit($n); "scn-")
			If ($id>0)
				This.scenarioID:=$id
				This.showScenarios()
			End if
		: ($n="ganttPic")
			$id:=This.idOf(This.hit($n); "ph-")
			If ($id>0)
				$e:=ds.Phase.get($id)
				This.selectProperty($e.project.propertyID)
				This.projectID:=$e.projectID
				This.phaseID:=$id
				This.refresh()
			End if
		: ($n="btnTour")
			This.tour(0)
		: ($n="btnTourNext")
			This.tour(This.tourStep+1)
		: ($n="btnTourBack")
			This.tour(This.tourStep-1)
		: ($n="btnTourEnd")
			This.endTour()
		: ($n="btnTourDo")
			cs.Tour.me.perform(This; This.tourStep)
		: ($n="btnOpen")
			This.go(2)
		: ($n="btnContinue")
			This.go(Form.stage=Null ? 2 : Form.stage.page)
		: ($n="btnNewBuilding")
			$r:=This.sheet("building"; {})
			If ($r#Null)
				This.loadProperties()
				This.selectProperty($r.propertyID)
				This.report($r)
				This.go(2)
			End if
		: ($n="btnFirmNew")
			This.after(This.sheet("firm"; {contractorID: 0}))
		: ($n="btnFirmEdit")
			If (Form.lb_firms_item=Null)
				This.report({success: False; message: "Select a contractor first."})
			Else
				This.after(This.sheet("firm"; {contractorID: Form.lb_firms_item.ID}))
			End if
		: ($n="btnClientNew")
			This.after(This.sheet("client"; {}))
		: ($n="btnSurvey")
			This.after(This.sheet("survey"; {propertyID: This.propertyID}))
		: ($n="btnRecord")
			This.after(This.sheet("findings"; {surveyID: Form.surveyID}))
		: ($n="btnAssess")
			This.after(cs.SurveyService.me.assess(Form.surveyID))
		: ($n="btnDossier")
			This.publish("dossier"; cs.SurveyService.me.current(This.propertyID).ID)
		: ($n="btnClimate")
			This.say("Climate"; "Asking Open-Meteo for three years of temperatures…")
			This.after(cs.ClimateAPI.new().refresh(This.property(); Macintosh option down))
		: ($n="btnNeighbours")
			This.say("Neighbours"; "Asking the ADEME register…")
			This.after(cs.BenchmarkAPI.new().refresh(This.property().postcode; Macintosh option down))
		: ($n="btnScnNew")
			$r:=This.sheet("scenario"; {propertyID: This.propertyID})
			If ($r#Null)
				This.scenarioID:=$r.scenarioID
				This.after($r)
			End if
		: ($n="btnScnCopy")
			$r:=cs.ScenarioService.me.duplicate(This.scenarioID)
			If ($r.success)
				This.scenarioID:=$r.scenarioID
			End if
			This.after($r)
		: ($n="btnAssume")
			This.after(cs.ScenarioService.me.assume(This.scenarioID; Form.assume))
		: ($n="btnQuote")
			$r:=cs.QuoteService.me.create(This.scenarioID)
			If ($r.success)
				Form.lb_quo_item:={ID: $r.quotationID}
			End if
			This.after($r)
		: ($n="btnIssueQ")
			This.issueQuote(Form.lb_quo_item.ID)
		: ($n="btnAccept")
			If (This.ask("Accept "+Form.lb_quo_item.number+" on behalf of the client? This creates the project, reserves material and closes the other offers."; "Accept"))
				This.acceptQuote(Form.lb_quo_item.ID)
			End if
		: ($n="btnDecline")
			If (This.ask("Mark "+Form.lb_quo_item.number+" as declined by the client?"; "Decline"))
				This.after(cs.QuoteService.me.decline(Form.lb_quo_item.ID; "Declined by client"))
			End if
		: ($n="btnProposal")
			This.publish("proposal"; Form.lb_quo_item.ID)
		: ($n="btnPhStart")
			This.after(cs.ProjectService.me.startPhase(This.phaseID))
		: ($n="btnPhDone")
			This.after(cs.ProjectService.me.completePhase(This.phaseID))
		: ($n="btnPrjCancel")
			If (This.ask("Cancel this project? Orders are cancelled and reserved material is released."; "Cancel project"))
				$r:=cs.ProjectService.me.cancelProject(This.projectID)
				This.projectID:=$r.success ? 0 : This.projectID
				This.after($r)
			End if
		: ($n="btnCommit")
			This.after(This.sheet("commit"; {phaseID: This.phaseID}))
		: ($n="btnOrdCancel")
			If (This.ask("Cancel the order with "+Form.lb_orders_item.firm+"?"; "Cancel order"))
				This.after(cs.ProjectService.me.cancelCommitment(Form.lb_orders_item.ID))
			End if
		: ($n="btnOrdPDF")
			This.publish("order"; Form.lb_orders_item.ID)
		: ($n="btnToStock")
			This.go(7)
		: ($n="btnChgNew")
			This.after(This.sheet("change"; {projectID: This.projectID}))
		: ($n="btnChgOK")
			This.after(cs.ProjectService.me.approveChange(Form.lb_chg_item.ID; This.approver()))
		: ($n="btnChgNo")
			This.after(cs.ProjectService.me.rejectChange(Form.lb_chg_item.ID; This.approver()))
		: ($n="btnInvNew")
			This.after(This.sheet("invoice"; {projectID: This.projectID}))
		: ($n="btnInvOK")
			This.after(cs.ProjectService.me.approveInvoice(Form.lb_inv_item.ID))
		: ($n="btnInvNo")
			This.after(cs.ProjectService.me.disputeInvoice(Form.lb_inv_item.ID))
		: ($n="btnVerify")
			This.publish("verification"; This.projectID)
		: ($n="btnReceive")
			If (Form.lb_stock_item=Null)
				This.report({success: False; message: "Select a material first."})
			Else
				$r:=cs.StockService.me.receive(Form.lb_stock_item.ID; Form.receiveQty; "Delivery")
				Form.receiveQty:=$r.success ? 0 : Form.receiveQty
				This.after($r)
			End if
		: ($n="btnReprint")
			$r:=cs.DocumentService.me.save(Form.lb_docs_item.ID)
			This.report($r)
		: ($n="btnFolder")
			cs.DocumentService.me.folder().create()
			SHOW ON DISK(cs.DocumentService.me.folder().platformPath; *)
		: ($n="btnSearch")
			This.runSearch(True)
		: ($n="btnClear")
			Form.q:=This.emptyQuery()
			Form.dd_qType.index:=0
			Form.dd_qStatus.index:=0
			This.runSearch(False)
		: ($n="btnSave")
			This.saveSearch()
		: ($n="btnCSV")
			$r:=cs.SearchService.me.export(Form.lb_results_rows; cs.DocumentService.me.folder().file("Search "+This.f.iso(Current date)+" "+Replace string(String(Current time; HH MM SS); ":"; "")+".csv"))
			This.report($r)
		: ($n="chkLabels")
			This.savePreferences()
		: ($n="chkClock")
			cs.Clock.me.useSystem(Form.systemClock)
			This.refresh()
		: ($n="btnReset")
			If (This.ask("Replace ALL data in this file with the original demonstration data? Everything you entered is deleted. This cannot be undone."; "Delete and reset"))
				$r:=cs.Seeder.new().reset()
				This.report($r)
				If ($r.success)
					This.initDrops()
					This.selectProperty(ds.Property.query("code = :1"; "LYO-TIL").first().ID)
					Form.lb_results_rows:=Null
					This.refresh()
				End if
			End if
	End case

// Common ending of an action: message, then fresh data. Null means the user cancelled the dialog.
Function after($r : Object) : Boolean
	If ($r=Null)
		return False
	End if
	This.refresh()
	return This.report($r)

Function approver() : Integer
	return ds.Staff.query("name = :1"; Form.dd_approver.values[Form.dd_approver.index]).first().ID

Function issueQuote($id : Integer) : Boolean
	var $r : Object:=cs.QuoteService.me.issue($id)
	If (This.after($r))
		return This.publish("proposal"; $id).success
	End if
	return False

Function acceptQuote($id : Integer) : Boolean
	var $r : Object
	$r:=cs.QuoteService.me.accept($id; ds.Staff.query("role = :1"; "Project manager").orderBy("name").first().ID)
	If ($r.success)
		This.projectID:=$r.projectID
		This.phaseID:=0
		This.go(4)
	End if
	return This.report($r)

Function saveSearch()
	var $label : Text
	This.runSearch(True)
	$label:=This.describe(Form.q)
	If ($label="")
		This.report({success: False; message: "Enter a word or a filter first."})
	Else
		This.prefs.remember("savedSearches"; {label: $label; q: This.packQuery(Form.q)}; 12)
		This.loadSaved()
		This.say("Saved"; $label+" is in the list of saved searches.")
	End if

Function selected($n : Text)
	Case of
		: ($n="lb_surveys") && (Form.lb_surveys_item#Null)
			This.picked:=""
			This.showElements(ds.Survey.get(Form.lb_surveys_item.ID))
		: ($n="lb_scn") && (Form.lb_scn_item#Null)
			This.scenarioID:=Form.lb_scn_item.ID
			This.showScenarios()
		: ($n="lb_quo")
			This.enableQuotes()
		: ($n="lb_phases") && (Form.lb_phases_item#Null)
			This.phaseID:=Form.lb_phases_item.ID
			This.showWorks()
		: ($n="lb_orders")
			This.enablePhase()
		: (($n="lb_chg") || ($n="lb_inv"))
			This.enableDecisions()
		: ($n="lb_done") && (Form.lb_done_item#Null)
			This.selectProperty(Form.lb_done_item.propertyID)
			This.projectID:=Form.lb_done_item.ID
			This.showPerformance()
		: ($n="lb_docs")
			This.enable(["btnReprint"]; Form.lb_docs_item#Null)
		: ($n="lb_facets") && (Form.lb_facets_item#Null)
			Form.lb_results_rows:=Form.lb_facets_item.type="Everything" ? Form.allResults : Form.allResults.query("type = :1"; Form.lb_facets_item.type)
	End case

Function opened($n : Text)
	var $id : Integer
	Case of
		: ($n="streetPic")
			$id:=This.idOf(This.hit($n); "prop-")
			If ($id>0)
				This.openAt($id; 2)
			End if
		: ($n="lb_exc") && (Form.lb_exc_item#Null)
			This.openAt(Form.lb_exc_item.propertyID; Form.lb_exc_item.page)
		: ($n="lb_results") && (Form.lb_results_item#Null)
			This.openResult(Form.lb_results_item)
		: ($n="lb_docs") && (Form.lb_docs_item#Null)
			This.report(cs.DocumentService.me.save(Form.lb_docs_item.ID))
	End case

Function openResult($r : Object)
	If ($r.propertyID>0)
		This.selectProperty($r.propertyID)
	End if
	Case of
		: ($r.type="Scenario")
			This.scenarioID:=$r.ID
		: ($r.type="Quotation")
			Form.lb_quo_item:={ID: $r.ID}
			This.scenarioID:=ds.Quotation.get($r.ID).scenarioID
		: ($r.type="Project")
			This.projectID:=$r.ID
		: ($r.type="Order")
			This.projectID:=ds.Commitment.get($r.ID).projectID
			This.phaseID:=ds.Commitment.get($r.ID).phaseID
		: ($r.type="Invoice")
			This.projectID:=ds.Invoice.get($r.ID).commitment.projectID
		: ($r.type="Change order")
			This.projectID:=ds.ChangeOrder.get($r.ID).projectID
	End case
	This.go($r.page)

Function changed($n : Text)
	var $orders : Collection:=["name"; "band"; "size"]
	Case of
		: (($n="in_filter") || ($n="dd_band"))
			This.showStreet()
		: ($n="dd_order")
			This.prefs.set("streetOrder"; $orders[Form.dd_order.index])
			This.showStreet()
		: ($n="dd_property")
			This.selectProperty(Form.propertyIDs[Form.dd_property.index])
			This.refresh()
		: (($n="lb_meas") || ($n="lb_meas_c0") || ($n="lb_meas_c2"))
			This.measureEdited()
		: (["dd_theme"; "dd_appearance"; "dd_accent"; "dd_density"; "dd_landing"].indexOf($n)>=0)
			This.savePreferences()
		: ($n="dd_saved") && (Form.dd_saved.index>0)
			This.useQuery(This.prefs.current.savedSearches[(Form.dd_saved.index-1)].q)
		: ($n="dd_recent") && (Form.dd_recent.index>0)
			This.useQuery(This.prefs.current.history[(Form.dd_recent.index-1)].q)
		: (($n="dd_qType") || ($n="dd_qStatus"))
			This.runSearch(False)
	End case

// Compares the edited list with the stored scenario and applies the difference through the service.
Function measureEdited()
	var $row; $r : Object
	var $s; $item : 4D.Entity
	$s:=ds.Scenario.get(This.scenarioID)
	If ($s=Null)
		return 
	End if
	For each ($row; Form.lb_meas_rows)
		$item:=$s.items.query("measureID = :1"; $row.ID).first()
		Case of
			: ($r#Null)
				// one change at a time
			: ($row.on#($item#Null))
				$r:=cs.ScenarioService.me.toggle(This.scenarioID; $row.ID)
			: ($item#Null) && ($row.quantity#Round($item=Null ? 0 : $item.quantity; 0))
				$r:=cs.ScenarioService.me.setQuantity(This.scenarioID; $row.ID; $row.quantity)
			: ($item=Null) && ($row.quantity#0)
				$r:={success: False; message: "Tick the measure before setting its quantity."}
		End case
	End for each
	If ($r#Null)
		This.after($r)
	End if
