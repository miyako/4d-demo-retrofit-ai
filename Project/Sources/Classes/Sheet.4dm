// One entry dialog for every record type. Each kind declares its fields; submit() calls the service.
property fields : Collection
property ids : Object

Class constructor()
	var $i : Integer
	var $f : Object
	var $t : cs.Theme
	This.ids:={}
	This.fields:=[]
	Form.message:=""
	Form.lb_el_rows:=[]
	Form.lb_hits_rows:=[]
	This.describe()
	For ($i; 0; 6)
		OBJECT SET VISIBLE(*; "@_l"+String($i); This.fields.length>$i)
		For each ($f; [{p: "in_t"; k: "text"}; {p: "in_n"; k: "number"}; {p: "in_d"; k: "date"}; {p: "dd_p"; k: "drop"}])
			OBJECT SET VISIBLE(*; $f.p+String($i); This.fields.length>$i ? (This.fields[$i].type=$f.k) : False)
		End for each
		If (This.fields.length>$i)
			Form["l"+String($i)]:=This.fields[$i].label
			Form[This.slot($i)]:=This.fields[$i].value
		End if
	End for
	OBJECT SET VISIBLE(*; "lb_el"; Form.kind="findings")
	OBJECT SET VISIBLE(*; "btnAlso"; Form.kind="findings")
	OBJECT SET VISIBLE(*; "btnFind"; Form.kind="building")
	OBJECT SET VISIBLE(*; "lb_hits"; Form.kind="building")
	$t:=cs.Theme.new(Storage.look=Null ? "drafting" : Storage.look.theme; Storage.look=Null ? "system" : Storage.look.appearance; Storage.look=Null ? "brick" : Storage.look.accent)
	$t.apply()
	SET WINDOW TITLE(Form.head)

Function slot($i : Integer) : Text
	var $m : Object:={text: "t"; number: "n"; date: "d"; drop: "p"}
	return $m[This.fields[$i].type]+String($i)

Function value($key : Text) : Variant
	var $i : Integer
	For ($i; 0; This.fields.length-1)
		If (This.fields[$i].key=$key)
			If (This.fields[$i].type="drop")
				return This.ids[$key][Form[This.slot($i)].index]
			End if
			return Form[This.slot($i)]
		End if
	End for
	return Null

Function choice($key : Text; $label : Text; $ids : Collection; $names : Collection; $pick : Variant)
	var $i : Integer:=$ids.indexOf($pick)
	This.ids[$key]:=$ids
	This.fields.push({key: $key; label: $label; type: "drop"; value: {values: $names; index: $i<0 ? 0 : $i}})

Function field($key : Text; $label : Text; $type : Text; $value : Variant)
	This.fields.push({key: $key; label: $label; type: $type; value: $value})

Function describe()
	var $p; $s; $ph; $c; $e : 4D.Entity
	var $rows; $names : Collection
	var $free : Real
	Case of
		: (Form.kind="building")
			Form.head:="New building"
			Form.help:="Type a street and a town, find the address on the map, then save. The first survey starts with values estimated from age and size."
			$rows:=ds.Client.all().orderBy("name").toCollection("ID,name")
			This.field("name"; "Building name"; "text"; "")
			This.choice("clientID"; "Client"; $rows.extract("ID"); $rows.extract("name"); 0)
			This.choice("type"; "Use"; ["Apartments"; "School"; "Offices"; "House"; "Hotel"; "Clinic"; "Library"; "Market hall"]; ["Apartments"; "School"; "Offices"; "House"; "Hotel"; "Clinic"; "Library"; "Market hall"]; "")
			This.field("area"; "Floor area, m²"; "number"; 0)
			This.field("storeys"; "Storeys"; "number"; 3)
			This.field("year"; "Year built"; "number"; 1960)
			// the search line sits just above the results
			This.field("query"; "Street and town"; "text"; "")
			OBJECT MOVE(*; "btnFind"; 0; 26)
			OBJECT MOVE(*; "lb_hits"; 0; 26; 0; -26)
		: (Form.kind="client")
			Form.head:="New client"
			Form.help:="Clients own buildings. Proposals and reports are addressed to the contact person."
			This.field("name"; "Name"; "text"; "")
			This.field("contactName"; "Contact person"; "text"; "")
			This.field("email"; "E-mail"; "text"; "")
			This.field("phone"; "Telephone"; "text"; "")
			This.choice("segment"; "Kind"; ["Social housing"; "Public authority"; "Property fund"; "Health"; "Private owner"; "Hospitality"]; ["Social housing"; "Public authority"; "Property fund"; "Health"; "Private owner"; "Hospitality"]; "")
			This.field("city"; "Town"; "text"; "")
		: (Form.kind="firm")
			$e:=ds.Contractor.get(Form.contractorID)
			Form.head:=$e=Null ? "New contractor" : $e.name
			Form.help:="Insurance and the number of crews decide which orders are accepted."
			If ($e=Null)
				$e:=ds.Contractor.new()
				$e.name:=""
				$e.contactName:=""
				$e.city:=""
				$e.maxParallel:=1
				$e.insuredUntil:=Add to date(cs.Clock.me.today(); 1; 0; 0)
			End if
			$rows:=["Site works"; "Insulation"; "Joinery"; "Building services"; "Commissioning"]
			This.field("name"; "Firm"; "text"; $e.name)
			This.choice("trade"; "Trade"; $rows; $rows; $e.trade)
			This.field("contactName"; "Contact person"; "text"; $e.contactName)
			This.field("city"; "Town"; "text"; $e.city)
			This.field("insuredUntil"; "Insured until"; "date"; $e.insuredUntil)
			This.field("maxParallel"; "Crews"; "number"; $e.maxParallel)
		: (Form.kind="survey")
			$p:=ds.Property.get(Form.propertyID)
			Form.head:="New survey of "+$p.name
			Form.help:="Findings start from the last completed visit, or from an estimate when there is none."
			$rows:=ds.Staff.query("role = :1"; "Energy engineer").orderBy("name").toCollection("ID,name")
			This.choice("engineerID"; "Engineer"; $rows.extract("ID"); $rows.extract("name"); 0)
			This.field("on"; "Visit date"; "date"; cs.Clock.me.today()+7)
		: (Form.kind="findings")
			$s:=ds.Survey.get(Form.surveyID)
			Form.head:="Findings of "+$s.number
			Form.help:=$s.property.name+", "+$s.engineer.name+". A completed survey can no longer be changed."
			This.field("airChange"; "Air changes per hour"; "number"; $s.airChange)
			This.field("system"; "Heating system"; "text"; $s.heatingSystem)
			This.choice("fuel"; "Fuel"; ["gas"; "oil"; "electricity"; "district"; "wood"]; ["Gas"; "Oil"; "Electricity"; "District heating"; "Wood"]; $s.fuel)
			This.field("efficiency"; "Efficiency, 1 = 100 %"; "number"; $s.efficiency)
			This.field("notes"; "Notes"; "text"; $s.notes)
			Form.lb_el_rows:=$s.elements.orderBy("ID").toCollection("ID,label,area,uValue,condition")
		: (Form.kind="scenario")
			$p:=ds.Property.get(Form.propertyID)
			Form.head:="New scenario for "+$p.name
			Form.help:="Start from a package. You can tick and untick measures afterwards."
			This.field("name"; "Name"; "text"; "")
			This.choice("package"; "Start from"; ["fabric"; "deep"; "light"; "none"]; ["Fabric first"; "Deep retrofit"; "Light touch"; "Empty"]; "fabric")
		: (Form.kind="commit")
			$ph:=ds.Phase.get(Form.phaseID)
			$free:=cs.ProjectService.me.allowance($ph)-cs.ProjectService.me.committed($ph)
			Form.head:="Place an order"
			Form.help:=$ph.name+", "+$ph.project.property.name+". "+cs.Fmt.me.day($ph.plannedStart)+" to "+cs.Fmt.me.day($ph.plannedEnd)+". Free budget "+cs.Fmt.me.cents($free)+"."
			$rows:=ds.Contractor.query("trade = :1"; $ph.trade).orderBy("rating desc").toCollection("ID,name,rating")
			$names:=[]
			For each ($e; ds.Contractor.query("trade = :1"; $ph.trade).orderBy("rating desc"))
				$names.push($e.name+", rated "+cs.Fmt.me.dec($e.rating; 1)+", insured until "+cs.Fmt.me.day($e.insuredUntil))
			End for each
			This.choice("contractorID"; "Contractor"; $rows.extract("ID"); $names; 0)
			This.field("amount"; "Amount before VAT, €"; "number"; Round($free*0.94; -1))
		: (Form.kind="change")
			Form.head:="Raise a change order"
			Form.help:="Nothing changes until it is approved. Approval moves the budget, the contract and the programme together."
			$rows:=ds.Phase.query("projectID = :1 and status # :2"; Form.projectID; "completed").orderBy("seq").toCollection("ID,name")
			This.choice("phaseID"; "Phase"; $rows.extract("ID"); $rows.extract("name"); 0)
			This.field("title"; "Change"; "text"; "")
			This.field("reason"; "Reason"; "text"; "")
			This.field("cost"; "Cost, €"; "number"; 0)
			This.field("client"; "Price to client, €"; "number"; 0)
			This.field("days"; "Delay, days"; "number"; 0)
		: (Form.kind="invoice")
			Form.head:="Record an invoice"
			Form.help:="The same reference from the same firm is accepted only once."
			$rows:=[]
			$names:=[]
			For each ($c; ds.Commitment.query("projectID = :1 and status # :2"; Form.projectID; "cancelled").orderBy("ID desc"))
				$rows.push($c.ID)
				$names.push($c.number+", "+$c.contractor.name+", "+cs.Fmt.me.money($c.amount))
			End for each
			This.choice("commitmentID"; "Order"; $rows; $names; 0)
			This.field("reference"; "Invoice reference"; "text"; "")
			This.field("amount"; "Amount before VAT, €"; "number"; 0)
	End case

Function packages() : Object
	return {fabric: ["WALL-EXT"; "ROOF-INS"; "WIN-DBL"; "AIRTIGHT"; "MVHR"]; deep: ["WALL-EXT"; "ROOF-INS"; "FLOOR-INS"; "WIN-TRI"; "AIRTIGHT"; "MVHR"; "HEATPUMP"; "PV"]; light: ["ROOF-INS"; "CONTROLS"]; none: []}

Function handle($e : Object)
	var $n : Text:=String($e.objectName)
	Case of
		: ($e.code=On Timer)
			SET TIMER(0)
			cs.Evidence.me.sheetStep(This)
		: ($e.code=On Load) && (Storage.run#Null) && (Form.kind#Null)
			SET TIMER(20)
		: ($e.code#On Clicked)
		: ($n="btnCancel")
			CANCEL
		: ($n="btnFind")
			This.find()
		: ($n="btnOK")
			This.submit(False)
		: ($n="btnAlso")
			This.submit(True)
	End case

Function find()
	var $r : Object:=cs.GeoAPI.new().search(This.value("query"))
	Form.message:=$r.message
	Form.lb_hits_rows:=$r.results
	Form.lb_hits_item:=$r.results.length>0 ? $r.results[0] : Null
	If ($r.results.length>0)
		LISTBOX SELECT ROW(*; "lb_hits"; 1; lk replace selection)
	End if

Function submit($complete : Boolean)
	var $r; $sets : Object
	Case of
		: (Form.kind="building")
			$r:=cs.BuildingService.me.create({name: This.value("name"); clientID: This.value("clientID"); type: This.value("type"); area: This.value("area"); storeys: This.value("storeys"); year: This.value("year"); place: Form.lb_hits_item})
		: (Form.kind="client")
			$r:=cs.RegistryService.me.saveClient({name: This.value("name"); contactName: This.value("contactName"); email: This.value("email"); phone: This.value("phone"); segment: This.value("segment"); city: This.value("city")})
		: (Form.kind="firm")
			$r:=cs.RegistryService.me.saveContractor(Form.contractorID; {name: This.value("name"); trade: This.value("trade"); contactName: This.value("contactName"); city: This.value("city"); insuredUntil: This.value("insuredUntil"); maxParallel: This.value("maxParallel")})
		: (Form.kind="survey")
			$r:=cs.SurveyService.me.schedule({propertyID: Form.propertyID; engineerID: This.value("engineerID"); on: This.value("on")})
		: (Form.kind="findings")
			$r:=cs.SurveyService.me.record(Form.surveyID; {airChange: This.value("airChange"); heatingSystem: This.value("system"); fuel: This.value("fuel"); efficiency: This.value("efficiency"); notes: This.value("notes"); elements: Form.lb_el_rows}; $complete)
		: (Form.kind="scenario")
			$sets:=This.packages()
			$r:=cs.ScenarioService.me.create(Form.propertyID; This.value("name"); $sets[This.value("package")])
		: (Form.kind="commit")
			$r:=cs.ProjectService.me.commit({phaseID: Form.phaseID; contractorID: This.value("contractorID"); amount: This.value("amount")})
		: (Form.kind="change")
			$r:=cs.ProjectService.me.raiseChange({phaseID: This.value("phaseID"); title: This.value("title"); reason: This.value("reason"); costImpact: This.value("cost"); clientImpact: This.value("client"); daysImpact: This.value("days")})
		: (Form.kind="invoice")
			$r:=cs.ProjectService.me.invoice({commitmentID: This.value("commitmentID"); reference: This.value("reference"); amount: This.value("amount")})
	End case
	If ($r.success)
		Form.result:=$r
		ACCEPT
	Else
		// keep the entry open so nothing has to be typed again
		Form.message:=$r.message
	End if
