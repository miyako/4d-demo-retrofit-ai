// Address search with OpenStreetMap Nominatim (© OpenStreetMap contributors, ODbL). No key.
Class constructor()

Function encode($t : Text) : Text
	var $b : Blob
	var $i; $code : Integer
	var $out; $ch : Text
	For ($i; 1; Length($t))
		$ch:=$t[[$i]]
		$code:=Character code($ch)
		Case of
			: ((($code>=48) && ($code<=57)) || (($code>=65) && ($code<=90)) || (($code>=97) && ($code<=122)))
				$out+=$ch
			: ($code<128)
				$out+="%"+This.hex($code)
			: ($code<2048)
				$out+="%"+This.hex(192+($code\64))+"%"+This.hex(128+($code%64))
			Else
				$out+="%"+This.hex(224+($code\4096))+"%"+This.hex(128+(($code\64)%64))+"%"+This.hex(128+($code%64))
		End case
	End for
	return $out

Function hex($n : Integer) : Text
	var $d : Text:="0123456789ABCDEF"
	return $d[[($n\16)+1]]+$d[[($n%16)+1]]

Function search($query : Text) : Object
	var $r : Object
	If (Length($query)<4)
		return {success: False; message: "Enter a street and a town."; results: []}
	End if
	$r:=cs.Http.new().getJSON("nominatim"; "https://nominatim.openstreetmap.org/search?format=jsonv2&addressdetails=1&limit=5&countrycodes=fr&q="+This.encode($query))
	If (Not($r.success))
		return {success: False; message: $r.message; results: []}
	End if
	Try
		$r.results:=This.parse($r.body)
		$r.message:=$r.results.length=0 ? "OpenStreetMap does not know this address." : (String($r.results.length)+" match(es) from OpenStreetMap.")
	Catch
		return {success: False; message: cs.Db.me.why(); results: []}
	End try
	return $r

Function parse($json : Variant) : Collection
	var $out : Collection:=[]
	var $o; $a : Object
	var $lat; $lon : Real
	cs.Db.me.require(Value type($json)=Is collection; "Unexpected answer from the address service.")
	For each ($o; $json)
		$lat:=Num(String($o.lat); ".")
		$lon:=Num(String($o.lon); ".")
		If ((Abs($lat)<=90) && (Abs($lon)<=180) && ($o.display_name#Null))
			$a:={}
			If ($o.address#Null)
				$a:=$o.address
			End if
			$out.push({label: $o.display_name; latitude: $lat; longitude: $lon; road: ($a.house_number#Null ? ($a.house_number+" ") : "")+($a.road#Null ? $a.road : ""); city: ($a.city#Null) ? $a.city : (($a.town#Null) ? $a.town : (($a.village#Null) ? $a.village : "")); postcode: $a.postcode#Null ? String($a.postcode) : ""})
		End if
	End for each
	return $out
