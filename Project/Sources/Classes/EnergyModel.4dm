// Steady-state degree-day model of a building. Pure calculation: no database access, no user interface.
// Demonstration method, not a regulated energy certificate.
property version : Text

singleton Class constructor()
	This.version:="DD-1.2"

Function kinds() : Collection
	return ["wall"; "window"; "roof"; "floor"]

Function bands() : Collection
	return ["A"; "B"; "C"; "D"; "E"; "F"; "G"]

// Primary-energy limits per band, kWh per m² per year.
Function energyLimits() : Collection
	return [70; 110; 180; 250; 330; 420]

// Greenhouse-gas limits per band, kg CO₂e per m² per year.
Function carbonLimits() : Collection
	return [6; 11; 30; 50; 70; 100]

Function bandOf($value : Real; $limits : Collection) : Integer
	var $i : Integer
	For ($i; 0; $limits.length-1)
		If ($value<$limits[$i])
			return $i
		End if
	End for
	return 6

// The final band is the worse of energy and carbon.
Function band($intensity : Real; $carbon : Real) : Text
	var $a : Integer:=This.bandOf($intensity; This.energyLimits())
	var $b : Integer:=This.bandOf($carbon; This.carbonLimits())
	var $bands : Collection:=This.bands()
	return $bands[($a>$b ? $a : $b)]

// $in: {floorArea; storeyHeight; hdd; airChange; efficiency; fuel; elements: [{kind; area; uValue}]}
Function state($in : Object) : Object
	var $s; $e : Object
	var $k : Text
	cs.Db.me.require($in.floorArea>0; "The floor area must be greater than zero.")
	cs.Db.me.require($in.hdd>0; "The building has no degree days.")
	cs.Db.me.require($in.efficiency>0; "The heating efficiency must be greater than zero.")
	$s:={floorArea: $in.floorArea; volume: $in.floorArea*$in.storeyHeight; hdd: $in.hdd; airChange: $in.airChange; hrv: 1; controls: 1; efficiency: $in.efficiency; fuel: $in.fuel; pv: 0; area: {}; ua: {}}
	For each ($k; This.kinds())
		$s.area[$k]:=0
		$s.ua[$k]:=0
	End for each
	For each ($e; $in.elements)
		cs.Db.me.require(This.kinds().indexOf($e.kind)>=0; "Unknown element kind "+$e.kind+".")
		cs.Db.me.require(($e.area>=0) && ($e.uValue>0) && ($e.uValue<=7); "Element "+$e.label+" needs an area and a U-value between 0 and 7.")
		$k:=$e.kind
		$s.area[$k]:=$s.area[$k]+$e.area
		$s.ua[$k]:=$s.ua[$k]+($e.area*$e.uValue)
	End for each
	return $s

Function uValue($s : Object; $k : Text) : Real
	return $s.area[$k]=0 ? 0 : ($s.ua[$k]/$s.area[$k])

Function airLoss($s : Object) : Real
	return 0.34*$s.airChange*$s.hrv*$s.volume

// Heat loss coefficient in W/K.
Function lossCoefficient($s : Object) : Real
	var $k : Text
	var $sum : Real:=This.airLoss($s)
	For each ($k; This.kinds())
		$sum+=$s.ua[$k]
	End for each
	return $sum

// Design heat load in kW for 20 °C inside and −9 °C outside.
Function peakLoad($s : Object) : Real
	return Round(This.lossCoefficient($s)*29/1000; 0)

// $prices: {gas: {price; co2; primary}; …}
Function compute($s : Object; $prices : Object) : Object
	var $r : Object:={losses: {}}
	var $k : Text
	var $f; $heat; $aux; $water; $elec; $fuelUse; $used : Real
	var $p; $e : Object
	$p:=$prices[$s.fuel]
	$e:=$prices.electricity
	cs.Db.me.require(($p#Null) && ($e#Null); "There is no energy price for "+$s.fuel+".")
	// 0.024 turns W/K × degree days into kWh; 0.75 allows for internal and solar gains
	$f:=0.024*$s.hdd*0.75*$s.controls
	For each ($k; This.kinds())
		$r.losses[$k]:=$s.ua[$k]*$f
		$heat+=$r.losses[$k]
	End for each
	$r.losses.air:=This.airLoss($s)*$f
	$heat+=$r.losses.air
	$water:=22*$s.floorArea
	// lighting, fans, pumps and lifts
	$aux:=14*$s.floorArea
	$r.heatDemand:=$heat
	$r.heating:=$heat/$s.efficiency
	$r.hotWater:=$water/$s.efficiency
	$fuelUse:=$r.heating+$r.hotWater
	$elec:=$aux
	If ($s.fuel="electricity")
		$elec+=$fuelUse
		$fuelUse:=0
	End if
	// half of the solar output is used on site, covering at most 40 % of the electricity; export is ignored
	$used:=$s.pv*0.5
	$used:=$used>($elec*0.4) ? ($elec*0.4) : $used
	$r.solarUsed:=$used
	$elec-=$used
	$r.electricity:=$elec
	$r.fuelUse:=$fuelUse
	$r.delivered:=$fuelUse+$elec
	$r.primary:=($fuelUse*$p.primary)+($elec*$e.primary)
	$r.intensity:=$r.primary/$s.floorArea
	$r.co2:=($fuelUse*$p.co2)+($elec*$e.co2)
	$r.cost:=($fuelUse*$p.price)+($elec*$e.price)
	$r.band:=This.band($r.intensity; $r.co2/$s.floorArea)
	// weather-dependent share, used to normalise metered energy
	$r.weatherShare:=$r.delivered=0 ? 0 : ($r.heating/$r.delivered)
	$r.weatherShare:=$r.weatherShare>1 ? 1 : $r.weatherShare
	$r.uValues:={}
	For each ($k; This.kinds())
		$r.uValues[$k]:=This.uValue($s; $k)
	End for each
	$r.airChange:=$s.airChange*$s.hrv
	$r.efficiency:=$s.efficiency
	$r.fuel:=$s.fuel
	$r.pv:=$s.pv
	$r.floorArea:=$s.floorArea
	return $r

// Changes $s in place. $m: {effect; targetValue; fuel; quantity}
Function apply($s : Object; $m : Object)
	var $k : Text:=$m.effect
	var $share : Real
	Case of
		: (This.kinds().indexOf($k)>=0)
			If ($s.area[$k]>0)
				$share:=$m.quantity/$s.area[$k]
				$share:=$share>1 ? 1 : $share
				// never make an element worse than it is
				If (This.uValue($s; $k)>$m.targetValue)
					$s.ua[$k]:=($s.ua[$k]*(1-$share))+($s.area[$k]*$share*$m.targetValue)
				End if
			End if
		: ($k="air")
			$s.airChange:=$s.airChange>$m.targetValue ? $m.targetValue : $s.airChange
		: ($k="hrv")
			$s.hrv:=$m.targetValue
		: ($k="controls")
			$s.controls:=$m.targetValue
		: ($k="plant")
			$s.efficiency:=$m.targetValue
			$s.fuel:=$m.fuel
		: ($k="pv")
			$s.pv:=$m.quantity*$m.targetValue
		Else
			cs.Db.me.fail("Unknown measure effect "+$k+".")
	End case

// Applies measures one after the other, so each step shows its saving after the earlier ones.
Function sequence($state : Object; $measures : Collection; $prices : Object) : Object
	var $s; $m; $was; $now : Object
	var $steps : Collection:=[]
	$s:=OB Copy($state)
	var $first : Object:=This.compute($s; $prices)
	$was:=$first
	For each ($m; $measures)
		This.apply($s; $m)
		$now:=This.compute($s; $prices)
		$steps.push({code: $m.code; name: $m.name; saving: $was.delivered-$now.delivered; costSaving: $was.cost-$now.cost; co2Saving: $was.co2-$now.co2; delivered: $now.delivered})
		$was:=$now
	End for each
	return {before: $first; after: $was; steps: $steps; state: $s}

// Expected metered energy of one month, given its degree days.
Function month($r : Object; $hddYear : Real; $hddMonth : Real) : Real
	return (($r.delivered*(1-$r.weatherShare))/12)+(($r.delivered*$r.weatherShare)*$hddMonth/$hddYear)
