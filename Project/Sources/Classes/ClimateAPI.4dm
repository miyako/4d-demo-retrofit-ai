// Degree days from the Open-Meteo historical archive (CC BY 4.0). No key.
property base : Real

Class constructor()
	This.base:=18

Function url($p : 4D.Entity) : Text
	var $y : Integer:=Year of(Current date)
	return "https://archive-api.open-meteo.com/v1/archive?latitude="+cs.Fmt.me.n($p.latitude)+"&longitude="+cs.Fmt.me.n($p.longitude)+"&start_date="+String($y-3)+"-01-01&end_date="+String($y-1)+"-12-31&daily=temperature_2m_mean&timezone=Europe%2FParis"

// Pure parser: daily mean temperatures to monthly heating degree days.
Function parse($json : Object) : Object
	var $months : Object:={}
	var $rows : Collection:=[]
	var $i; $n : Integer
	var $t; $sum : Real
	var $key : Text
	var $m : Object
	cs.Db.me.require(($json#Null) && ($json.daily#Null) && ($json.daily.temperature_2m_mean#Null); "The climate answer has no daily temperatures.")
	cs.Db.me.require($json.daily.time.length=$json.daily.temperature_2m_mean.length; "The climate answer is incomplete.")
	For ($i; 0; $json.daily.time.length-1)
		If ($json.daily.temperature_2m_mean[$i]#Null)
			$t:=$json.daily.temperature_2m_mean[$i]
			cs.Db.me.require(($t>-60) && ($t<60); "The climate answer contains an impossible temperature.")
			$key:=Substring(cs.Fmt.me.dayKey($json.daily.time[$i]); 1; 7)
			If ($months[$key]=Null)
				$months[$key]:={period: $key; hdd: 0; sum: 0; days: 0}
				$rows.push($months[$key])
			End if
			$months[$key].hdd+=($t<This.base ? (This.base-$t) : 0)
			$months[$key].sum+=$t
			$months[$key].days+=1
		End if
	End for
	cs.Db.me.require($rows.length>0; "The climate answer is empty.")
	For each ($m; $rows)
		$sum+=$m.hdd
		$n+=$m.days
		$m.meanTemp:=Round($m.sum/$m.days; 1)
		$m.hdd:=Round($m.hdd; 1)
	End for each
	return {months: $rows; yearly: Round($sum/$n*365.25; 0); days: $n}

// Uses the cache for 30 days. A failure leaves the stored values untouched.
Function refresh($p : 4D.Entity; $force : Boolean) : Object
	var $c : 4D.Entity:=$p.climate.first()
	var $r; $data : Object
	If (($c#Null) && Not($force))
		If ((Current date-cs.Fmt.me.fromIso(Substring($c.fetchedAt; 1; 10)))<30)
			return {success: True; cached: True; message: "Climate already up to date, fetched "+Substring($c.fetchedAt; 1; 10)+"."}
		End if
	End if
	$r:=cs.Http.new().getJSON("open-meteo"; This.url($p))
	If (Not($r.success))
		return {success: False; message: $r.message+" The stored climate stays in use."}
	End if
	Try
		$data:=This.parse($r.body)
		cs.Db.me.require($data.days>=1000; "The climate answer covers less than three years.")
	Catch
		return {success: False; message: cs.Db.me.why()}
	End try
	return cs.Db.me.atomic(This; This._store; [$p.ID; $data])

Function _store($id : Integer; $data : Object) : Object
	var $p : 4D.Entity:=ds.Property.get($id)
	var $m : Object
	var $was : Real:=$p.hdd
	ds.ClimateMonth.query("propertyID = :1"; $id).drop()
	For each ($m; $data.months)
		cs.Db.me.create("ClimateMonth"; {propertyID: $id; period: $m.period; hdd: $m.hdd; meanTemp: $m.meanTemp; source: "open-meteo"; fetchedAt: Timestamp})
	End for each
	$p.hdd:=$data.yearly
	$p.hddSource:="Open-Meteo, 3-year mean, base 18 °C"
	cs.Db.me.save($p)
	return {cached: False; message: "Climate updated: "+cs.Fmt.me.num($data.yearly)+" degree days a year (was "+cs.Fmt.me.num($was)+"). The next assessment will use it."}
