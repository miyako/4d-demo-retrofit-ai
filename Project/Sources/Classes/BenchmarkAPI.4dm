// Energy certificates of the neighbourhood, from the public ADEME register of French dwellings
// (DPE Logements existants, open licence Etalab 2.0). No key.
Class constructor()

Function url($postcode : Text) : Text
	return "https://data.ademe.fr/data-fair/api/v1/datasets/dpe03existant/values_agg?field=etiquette_dpe&agg_size=10&size=0&qs=code_postal_ban:"+$postcode

Function parse($json : Object) : Collection
	var $out : Collection:=[]
	var $b : Text
	var $o; $hit : Object
	cs.Db.me.require(($json#Null) && (Value type($json.aggs)=Is collection); "Unexpected answer from the ADEME register.")
	For each ($b; cs.EnergyModel.me.bands())
		$hit:=Null
		For each ($o; $json.aggs)
			If (String($o.value)=$b)
				$hit:=$o
			End if
		End for each
		cs.Db.me.require(($hit=Null) || (Num($hit.total)>=0); "The ADEME register returned a negative count.")
		$out.push({band: $b; total: $hit=Null ? 0 : Num($hit.total)})
	End for each
	cs.Db.me.require($out.sum("total")>0; "The register holds no certificates for this postcode.")
	return $out

Function refresh($postcode : Text; $force : Boolean) : Object
	var $c : 4D.Entity:=ds.BenchmarkBand.query("postcode = :1"; $postcode).first()
	var $r : Object
	var $rows : Collection
	If (Not(Match regex("\\d{5}"; $postcode)))
		return {success: False; message: "The building has no valid French postcode."}
	End if
	If (($c#Null) && Not($force))
		If ((Current date-cs.Fmt.me.fromIso(Substring($c.fetchedAt; 1; 10)))<30)
			return {success: True; cached: True; message: "Neighbourhood already up to date, fetched "+Substring($c.fetchedAt; 1; 10)+"."}
		End if
	End if
	$r:=cs.Http.new().getJSON("ademe"; This.url($postcode))
	If (Not($r.success))
		return {success: False; message: $r.message+($c=Null ? "" : " The stored comparison stays in use.")}
	End if
	Try
		$rows:=This.parse($r.body)
	Catch
		return {success: False; message: cs.Db.me.why()}
	End try
	return cs.Db.me.atomic(This; This._store; [$postcode; $rows])

Function _store($postcode : Text; $rows : Collection) : Object
	var $o : Object
	ds.BenchmarkBand.query("postcode = :1"; $postcode).drop()
	For each ($o; $rows)
		cs.Db.me.create("BenchmarkBand"; {postcode: $postcode; band: $o.band; total: $o.total; source: "ADEME dpe03existant"; fetchedAt: Timestamp})
	End for each
	return {cached: False; message: cs.Fmt.me.num($rows.sum("total"))+" energy certificates found around "+$postcode+"."}

// Share of neighbouring dwellings with a better or equal band.
Function standing($postcode : Text; $band : Text) : Object
	var $sel : 4D.EntitySelection:=ds.BenchmarkBand.query("postcode = :1"; $postcode).orderBy("band")
	var $e : 4D.Entity
	var $all; $better : Real
	For each ($e; $sel)
		$all+=$e.total
		If (Character code($e.band)<Character code($band))
			$better+=$e.total
		End if
	End for each
	return {total: $all; betterPct: $all=0 ? 0 : (100*$better/$all); rows: $sel.toCollection("band,total"); fetchedAt: $sel.length=0 ? "" : Substring($sel.first().fetchedAt; 1; 10)}
