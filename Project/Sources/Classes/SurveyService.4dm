// Building surveys and the energy assessments drawn from them.
singleton Class constructor()

Function schedule($data : Object) : Object
	return cs.Db.me.atomic(This; This._schedule; [$data])

// $data: {propertyID; engineerID; on}
Function _schedule($data : Object) : Object
	var $db : cs.Db:=cs.Db.me
	var $s; $busy; $last; $el : 4D.Entity
	$db.require(ds.Property.get($data.propertyID)#Null; "Choose a building.")
	$db.require(ds.Staff.get($data.engineerID)#Null; "Choose an engineer.")
	$db.require($data.on#!00-00-00!; "Enter a visit date.")
	$db.require(ds.Survey.query("propertyID = :1 and status in :2"; $data.propertyID; ["planned"; "inProgress"]).length=0; "This building already has an open survey.")
	$busy:=ds.Survey.query("engineerID = :1 and scheduledOn = :2 and status in :3"; $data.engineerID; $data.on; ["planned"; "inProgress"]).first()
	If ($busy#Null)
		$db.fail($busy.engineer.name+" already surveys "+$busy.property.name+" on "+cs.Fmt.me.day($data.on)+".")
	End if
	$s:=$db.create("Survey"; {number: $db.nextNumber("SUR"); propertyID: $data.propertyID; engineerID: $data.engineerID; status: "planned"; scheduledOn: $data.on; airChange: 0.8; heatingSystem: "Gas boiler"; fuel: "gas"; efficiency: 0.8})
	// start from what the last visit found
	$last:=ds.Survey.query("propertyID = :1 and status = :2"; $data.propertyID; "completed").orderBy("completedOn desc, ID desc").first()
	If ($last#Null)
		$s.airChange:=$last.airChange
		$s.heatingSystem:=$last.heatingSystem
		$s.fuel:=$last.fuel
		$s.efficiency:=$last.efficiency
		$db.save($s)
		For each ($el; $last.elements)
			$db.create("SurveyElement"; {surveyID: $s.ID; kind: $el.kind; label: $el.label; area: $el.area; uValue: $el.uValue; condition: $el.condition; remark: $el.remark})
		End for each
	Else
		This._estimate($s)
	End if
	$db.audit($s; "scheduled"; ""; "planned"; cs.Fmt.me.day($data.on))
	return {surveyID: $s.ID; message: $s.number+" is planned for "+cs.Fmt.me.day($data.on)+"."}

// First-visit starting values from the building's size and age.
Function _estimate($s : 4D.Entity)
	var $e; $g : Object
	var $p : 4D.Entity:=$s.property
	$g:=This.geometry($p)
	var $u : Collection:=[1.7; 3.6; 1.6; 1.2]
	If ($p.yearBuilt>=1975)
		$u:=[0.8; 2.9; 0.5; 0.7]
	End if
	If ($p.yearBuilt>=2000)
		$u:=[0.4; 1.8; 0.25; 0.35]
	End if
	For each ($e; [{kind: "wall"; label: "External walls"; area: $g.wall; uValue: $u[0]}; {kind: "window"; label: "Windows"; area: $g.window; uValue: $u[1]}; {kind: "roof"; label: "Roof"; area: $g.roof; uValue: $u[2]}; {kind: "floor"; label: "Ground floor"; area: $g.floor; uValue: $u[3]}])
		cs.Db.me.create("SurveyElement"; {surveyID: $s.ID; kind: $e.kind; label: $e.label; area: $e.area; uValue: $e.uValue; condition: 3; remark: "Estimated from age and size"})
	End for each

Function geometry($p : 4D.Entity) : Object
	var $foot; $gross : Real
	$foot:=$p.floorArea/$p.storeys
	$gross:=Square root($foot)*4.6*$p.storeys*$p.storeyHeight
	return {wall: Round($gross*0.78; 0); window: Round($gross*0.22; 0); roof: Round($foot*1.08; 0); floor: Round($foot; 0)}

Function record($surveyID : Integer; $data : Object; $complete : Boolean) : Object
	return cs.Db.me.atomic(This; This._record; [$surveyID; $data; $complete])

// $data: {airChange; fuel; heatingSystem; efficiency; notes; elements: [{ID; area; uValue; condition}]}
Function _record($surveyID : Integer; $data : Object; $complete : Boolean) : Object
	var $db : cs.Db:=cs.Db.me
	var $s; $el : 4D.Entity
	var $row : Object
	$s:=ds.Survey.get($surveyID)
	$db.require($s#Null; "The survey no longer exists.")
	$db.require(["planned"; "inProgress"].indexOf($s.status)>=0; $s.number+" is "+$s.status+"; its findings cannot be changed. Schedule a new survey instead.")
	$db.require(($data.airChange>0.05) && ($data.airChange<=5); "Air changes per hour must be between 0.05 and 5.")
	$db.require(($data.efficiency>0.3) && ($data.efficiency<=6); "Heating efficiency must be between 0.3 and 6 (1 = 100 %).")
	$s.airChange:=$data.airChange
	$s.efficiency:=$data.efficiency
	$s.fuel:=$data.fuel
	$s.heatingSystem:=$data.heatingSystem
	$s.notes:=$data.notes
	For each ($row; $data.elements)
		$el:=ds.SurveyElement.get($row.ID)
		$db.require(($el#Null) && ($el.surveyID=$s.ID); "An element does not belong to this survey.")
		$db.require(($row.area>=0) && ($row.uValue>0) && ($row.uValue<=7); $el.label+": enter an area and a U-value between 0 and 7.")
		$db.require(($row.condition>=1) && ($row.condition<=5); $el.label+": condition runs from 1 (failed) to 5 (sound).")
		$el.area:=$row.area
		$el.uValue:=$row.uValue
		$el.condition:=$row.condition
		$db.save($el)
	End for each
	If ($s.status="planned")
		$db.move($s; ["planned"]; "inProgress"; "On site")
	Else
		$db.save($s)
	End if
	If ($complete)
		$s.completedOn:=cs.Clock.me.today()
		If ($s.scheduledOn>$s.completedOn)
			$s.scheduledOn:=$s.completedOn  // the visit took place earlier than planned
		End if
		$db.move($s; ["inProgress"]; "completed"; String($data.elements.length)+" elements recorded")
	End if
	return {surveyID: $s.ID; message: $s.number+($complete ? " is completed." : " is saved.")}

// Prices in force on a date, from the versioned reference table.
Function prices($on : Date) : Object
	var $r : Object:={}
	var $p : 4D.Entity
	For each ($p; ds.EnergyPrice.query("validFrom <= :1"; $on).orderBy("validFrom asc"))
		$r[$p.fuel]:={price: $p.pricePerKWh; co2: $p.co2PerKWh; primary: $p.primaryFactor; from: cs.Fmt.me.iso($p.validFrom)}
	End for each
	return $r

Function stateOf($s : 4D.Entity; $hdd : Real) : Object
	var $rows : Collection:=$s.elements.toCollection("kind,label,area,uValue")
	return cs.EnergyModel.me.state({floorArea: $s.property.floorArea; storeyHeight: $s.property.storeyHeight; hdd: $hdd; airChange: $s.airChange; efficiency: $s.efficiency; fuel: $s.fuel; elements: $rows})

Function assess($surveyID : Integer) : Object
	return cs.Db.me.atomic(This; This._assess; [$surveyID])

// Issues the next assessment version and supersedes the previous one. Asking twice returns the same assessment.
Function _assess($surveyID : Integer) : Object
	var $db : cs.Db:=cs.Db.me
	var $s; $a; $old : 4D.Entity
	var $r : Object
	$s:=ds.Survey.get($surveyID)
	$db.require(($s#Null) && ($s.status="completed"); "Complete a survey before issuing an assessment.")
	$old:=ds.Assessment.query("propertyID = :1 and status = :2"; $s.propertyID; "issued").first()
	If (($old#Null) && ($old.surveyID=$s.ID) && ($old.hdd=$s.property.hdd))
		return {assessmentID: $old.ID; message: $old.number+" already covers this survey."; existing: True}
	End if
	$r:=cs.EnergyModel.me.compute(This.stateOf($s; $s.property.hdd); This.prices(cs.Clock.me.today()))
	$a:=$db.create("Assessment"; {number: $db.nextNumber("ASM"); propertyID: $s.propertyID; surveyID: $s.ID; version: ds.Assessment.query("propertyID = :1"; $s.propertyID).length+1; status: "issued"; issuedOn: cs.Clock.me.today(); modelVersion: cs.EnergyModel.me.version; hdd: $s.property.hdd; delivered: $r.delivered; intensity: $r.intensity; co2: $r.co2; cost: $r.cost; band: $r.band; results: $r})
	If ($old#Null)
		$db.move($old; ["issued"]; "superseded"; "Replaced by "+$a.number)
	End if
	$db.audit($a; "issued"; ""; "issued"; "Band "+$r.band)
	return {assessmentID: $a.ID; message: $a.number+" issued: band "+$r.band+", "+cs.Fmt.me.num($r.intensity)+" kWh/m²."; existing: False}

Function current($propertyID : Integer) : 4D.Entity
	return ds.Assessment.query("propertyID = :1 and status = :2"; $propertyID; "issued").first()
