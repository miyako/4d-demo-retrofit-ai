// Renovation scenarios: choice of measures, evaluation and comparison.
singleton Class constructor()

Function create($propertyID : Integer; $name : Text; $codes : Collection) : Object
	return cs.Db.me.atomic(This; This._create; [$propertyID; $name; $codes])

Function _create($propertyID : Integer; $name : Text; $codes : Collection) : Object
	var $db : cs.Db:=cs.Db.me
	var $a; $s; $m : 4D.Entity
	var $code : Text
	$a:=cs.SurveyService.me.current($propertyID)
	$db.require($a#Null; "Issue an energy assessment before modelling scenarios.")
	$db.require($name#""; "Give the scenario a name.")
	$db.require(ds.Scenario.query("assessmentID = :1 and name = :2"; $a.ID; $name).length=0; "There is already a scenario called "+$name+".")
	$s:=$db.create("Scenario"; {number: $db.nextNumber("SCN"); propertyID: $propertyID; assessmentID: $a.ID; name: $name; status: "draft"; createdOn: cs.Clock.me.today(); horizonYears: 25; discountPct: 3; escalationPct: 3; grantPct: 20})
	For each ($code; $codes)
		$m:=ds.Measure.query("code = :1"; $code).first()
		$db.require($m#Null; "Unknown measure "+$code+".")
		This._add($s; $m)
	End for each
	$db.audit($s; "created"; ""; "draft"; $name)
	return {scenarioID: $s.ID; message: $s.number+" "+$name+" created."}

Function unitCost($m : 4D.Entity; $on : Date) : Real
	var $p : 4D.Entity:=$m.prices.query("validFrom <= :1"; $on).orderBy("validFrom desc").first()
	cs.Db.me.require($p#Null; $m.name+" has no price on "+cs.Fmt.me.day($on)+".")
	return $p.unitCost

Function editable($s : 4D.Entity)
	cs.Db.me.require($s#Null; "Choose a scenario.")
	cs.Db.me.require($s.status="draft"; $s.number+" is "+$s.status+" and frozen. Duplicate it to explore a variation.")

Function toggle($scenarioID : Integer; $measureID : Integer) : Object
	return cs.Db.me.atomic(This; This._toggle; [$scenarioID; $measureID])

Function _toggle($scenarioID : Integer; $measureID : Integer) : Object
	var $s; $item; $m; $other : 4D.Entity
	var $note : Text
	$s:=ds.Scenario.get($scenarioID)
	This.editable($s)
	$m:=ds.Measure.get($measureID)
	$item:=$s.items.query("measureID = :1"; $measureID).first()
	If ($item#Null)
		$item.drop()
		$note:=$m.name+" removed."
	Else
		$note:=$m.name+" added."
		// only one measure can act on the same element
		$other:=$s.items.query("measure.effect = :1"; $m.effect).first()
		If ($other#Null)
			$note:=$m.name+" replaces "+$other.measure.name+"."
			$other.drop()
		End if
		This._add($s; $m)
	End if
	// read again: $s.items still describes the list before this change
	This._requantify(ds.Scenario.get($s.ID))
	return {message: $note}

Function _add($s : 4D.Entity; $m : 4D.Entity)
	cs.Db.me.create("ScenarioMeasure"; {scenarioID: $s.ID; measureID: $m.ID; quantity: This.defaultQuantity($s; $m); unitCost: This.unitCost($m; cs.Clock.me.today()); seq: $m.seq})

// Quantity taken from the survey. Heating plant is sized after the envelope measures already chosen.
Function defaultQuantity($s : 4D.Entity; $m : 4D.Entity) : Real
	var $state : Object
	var $item : 4D.Entity
	$state:=This.baseState($s)
	Case of
		: (cs.EnergyModel.me.kinds().indexOf($m.effect)>=0)
			return $state.area[$m.effect]
		: ($m.effect="plant")
			For each ($item; $s.items.query("measure.effect # :1"; "plant").orderBy("seq"))
				cs.EnergyModel.me.apply($state; This.effect($item))
			End for each
			return cs.EnergyModel.me.peakLoad($state)
		: ($m.effect="pv")
			return Round($state.area.roof*0.1; 0)
		Else
			return $state.floorArea
	End case

Function _requantify($s : 4D.Entity)
	var $item : 4D.Entity
	For each ($item; $s.items.query("measure.effect = :1"; "plant"))
		$item.quantity:=This.defaultQuantity($s; $item.measure)
		cs.Db.me.save($item)
	End for each

Function setQuantity($scenarioID : Integer; $measureID : Integer; $quantity : Real) : Object
	return cs.Db.me.atomic(This; This._setQuantity; [$scenarioID; $measureID; $quantity])

Function _setQuantity($scenarioID : Integer; $measureID : Integer; $quantity : Real) : Object
	var $s; $item : 4D.Entity
	$s:=ds.Scenario.get($scenarioID)
	This.editable($s)
	$item:=$s.items.query("measureID = :1"; $measureID).first()
	cs.Db.me.require($item#Null; "Tick the measure first.")
	cs.Db.me.require($quantity>0; "The quantity must be greater than zero.")
	$item.quantity:=$quantity
	cs.Db.me.save($item)
	return {message: $item.measure.name+": "+cs.Fmt.me.num($quantity)+" "+$item.measure.unit+"."}

Function assume($scenarioID : Integer; $values : Object) : Object
	return cs.Db.me.atomic(This; This._assume; [$scenarioID; $values])

Function _assume($scenarioID : Integer; $v : Object) : Object
	var $s : 4D.Entity:=ds.Scenario.get($scenarioID)
	This.editable($s)
	cs.Db.me.require(($v.grantPct>=0) && ($v.grantPct<=90); "The grant must be between 0 and 90 %.")
	cs.Db.me.require(($v.discountPct>=0) && ($v.discountPct<=15); "The discount rate must be between 0 and 15 %.")
	cs.Db.me.require(($v.escalationPct>=-5) && ($v.escalationPct<=15); "Energy price growth must be between −5 and 15 %.")
	cs.Db.me.require(($v.horizonYears>=5) && ($v.horizonYears<=50); "The horizon must be between 5 and 50 years.")
	$s.grantPct:=$v.grantPct
	$s.discountPct:=$v.discountPct
	$s.escalationPct:=$v.escalationPct
	$s.horizonYears:=$v.horizonYears
	cs.Db.me.save($s)
	return {message: "Assumptions saved."}

Function duplicate($scenarioID : Integer) : Object
	return cs.Db.me.atomic(This; This._duplicate; [$scenarioID])

Function _duplicate($scenarioID : Integer) : Object
	var $s; $c; $item : 4D.Entity
	var $n : Integer:=2
	$s:=ds.Scenario.get($scenarioID)
	cs.Db.me.require($s#Null; "Choose a scenario.")
	While (ds.Scenario.query("assessmentID = :1 and name = :2"; $s.assessmentID; $s.name+" "+String($n)).length>0)
		$n+=1
	End while
	$c:=cs.Db.me.create("Scenario"; {number: cs.Db.me.nextNumber("SCN"); propertyID: $s.propertyID; assessmentID: $s.assessmentID; name: $s.name+" "+String($n); status: "draft"; createdOn: cs.Clock.me.today(); horizonYears: $s.horizonYears; discountPct: $s.discountPct; escalationPct: $s.escalationPct; grantPct: $s.grantPct})
	For each ($item; $s.items)
		cs.Db.me.create("ScenarioMeasure"; {scenarioID: $c.ID; measureID: $item.measureID; quantity: $item.quantity; unitCost: $item.unitCost; seq: $item.seq})
	End for each
	cs.Db.me.audit($c; "created"; ""; "draft"; "Copy of "+$s.number)
	return {scenarioID: $c.ID; message: $c.name+" is a copy you can change."}

Function baseState($s : 4D.Entity) : Object
	return cs.SurveyService.me.stateOf($s.assessment.survey; $s.assessment.hdd)

Function effect($item : 4D.Entity) : Object
	var $m : 4D.Entity:=$item.measure
	return {code: $m.code; name: $m.name; effect: $m.effect; targetValue: $m.targetValue; fuel: $m.fuel; quantity: $item.quantity}

// Fixed commercial rules of the consultancy.
Function rates() : Object
	return {setup: 4; commissioning: 2; contingency: 7; fee: 9; vat: 5.5}

// Full energy and financial result of a scenario, calculated from the database.
Function evaluate($s : 4D.Entity) : Object
	var $r; $f : Object
	var $item : 4D.Entity
	var $list : Collection:=[]
	var $prices : Object
	var $works; $upkeep : Real
	var $rate : Object:=This.rates()
	var $fin : cs.FinanceModel:=cs.FinanceModel.me
	$prices:=cs.SurveyService.me.prices($s.assessment.issuedOn)
	For each ($item; $s.items.orderBy("seq"))
		$list.push(This.effect($item))
		$works+=$item.quantity*$item.unitCost
		$upkeep+=$item.quantity*$item.unitCost*$item.measure.upkeepPct/100
	End for each
	$r:=cs.EnergyModel.me.sequence(This.baseState($s); $list; $prices)
	$r.measures:=Round($works; 2)
	$r.works:=Round($works*(1+(($rate.setup+$rate.commissioning)/100)); 2)
	$r.contingency:=Round($r.works*$rate.contingency/100; 2)
	$r.fee:=Round($r.works*$rate.fee/100; 2)
	$r.investment:=$r.works+$r.contingency+$r.fee
	$r.grant:=Round($r.investment*$s.grantPct/100; 2)
	$r.net:=$r.investment-$r.grant
	$r.upkeep:=Round($upkeep; 2)
	$r.saving:=$r.before.cost-$r.after.cost
	$r.energySaving:=$r.before.delivered-$r.after.delivered
	$r.savingPct:=$r.before.delivered=0 ? 0 : (100*$r.energySaving/$r.before.delivered)
	$r.co2Saving:=$r.before.co2-$r.after.co2
	$r.npv:=$fin.npv($r.net; $r.saving; $r.upkeep; $s.escalationPct; $s.discountPct; $s.horizonYears)
	$r.payback:=$fin.payback($r.net; $r.saving; $r.upkeep; $s.escalationPct)
	$r.irr:=$fin.irr($r.net; $r.saving; $r.upkeep; $s.escalationPct; $s.horizonYears)
	$r.warnings:=This.warnings($s; $r)
	return $r

Function warnings($s : 4D.Entity; $r : Object) : Collection
	var $w : Collection:=[]
	var $e : Collection:=$s.items.toCollection("measure.effect,measure.code").extract("measure")
	var $effects : Collection:=$e.extract("effect")
	If ($effects.length=0)
		$w.push("Tick at least one measure.")
	End if
	If (($effects.indexOf("hrv")>=0) && ($effects.indexOf("air")<0))
		$w.push("Heat-recovery ventilation needs the airtightness measure to work as calculated.")
	End if
	If (($effects.indexOf("window")>=0) && ($effects.indexOf("hrv")<0) && ($effects.indexOf("air")>=0))
		$w.push("A tight building without mechanical ventilation risks damp.")
	End if
	If (($r.after.fuel="electricity") && ($r.after.efficiency>1.5) && (($r.after.heatDemand/$s.property.floorArea)>95))
		$w.push("Heat demand is still high for a low-temperature heat pump; insulate first.")
	End if
	return $w
