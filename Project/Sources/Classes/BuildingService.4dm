// Registration of buildings.
singleton Class constructor()

Function create($data : Object) : Object
	return cs.Db.me.atomic(This; This._create; [$data])

// $data: {name; clientID; type; area; storeys; year; place: a GeoAPI result}
Function _create($data : Object) : Object
	var $db : cs.Db:=cs.Db.me
	var $p : 4D.Entity
	var $code : Text
	var $n : Integer:=1
	$db.require($data.name#""; "Give the building a name.")
	$db.require(ds.Client.get($data.clientID)#Null; "Choose a client.")
	$db.require(($data.area>=20) && ($data.area<=200000); "The floor area must be between 20 and 200,000 m².")
	$db.require(($data.storeys>=1) && ($data.storeys<=40); "The number of storeys must be between 1 and 40.")
	$db.require(($data.year>=1200) && ($data.year<=Year of(cs.Clock.me.today())); "Check the year of construction.")
	$db.require($data.place#Null; "Find the address on the map first.")
	$db.require($data.place.city#""; "Choose an address inside a town.")
	$db.require(ds.Property.query("name = :1 and city = :2"; $data.name; $data.place.city).length=0; "There is already a building called "+$data.name+" in "+$data.place.city+".")
	Repeat
		$code:=Uppercase(Substring($data.place.city; 1; 3); *)+"-"+String($n; "000")
		$n+=1
	Until (ds.Property.query("code = :1"; $code).length=0)
	$p:=$db.create("Property"; {code: $code; name: $data.name; clientID: $data.clientID; address: $data.place.road; city: $data.place.city; postcode: $data.place.postcode; country: "France"; latitude: $data.place.latitude; longitude: $data.place.longitude; buildingType: $data.type; yearBuilt: $data.year; floorArea: $data.area; storeys: $data.storeys; storeyHeight: 2.8; occupants: Round($data.area/28; 0); hdd: 2500; hddSource: "Regional default. Press Climate for local data"; geoSource: "OpenStreetMap Nominatim"; geocodedAt: Timestamp})
	$db.audit($p; "created"; ""; ""; $p.name)
	return {propertyID: $p.ID; message: $p.name+" joined the street. Next: plan a survey."}
