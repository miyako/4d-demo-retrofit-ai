// The working date. Demonstration data is told "as of" a fixed day so its stories stay meaningful;
// Settings can switch to the computer's date. The seeder moves the clock to replay history.
property fixed : Date

singleton Class constructor()
	This.fixed:=!00-00-00!

Function today() : Date
	var $m : 4D.Entity
	If (This.fixed#!00-00-00!)
		return This.fixed
	End if
	$m:=ds.AppMeta.query("metaKey = :1"; "workingDate").first()
	If (($m=Null) || ($m.metaValue="system"))
		return Current date
	End if
	return cs.Fmt.me.fromIso($m.metaValue)

Function pretend($d : Date)
	This.fixed:=$d

Function release()
	This.fixed:=!00-00-00!

Function useSystem($on : Boolean)
	var $m : 4D.Entity:=ds.AppMeta.query("metaKey = :1"; "workingDate").first()
	If ($m=Null)
		$m:=ds.AppMeta.new()
		$m.metaKey:="workingDate"
	End if
	$m.metaValue:=$on ? "system" : "2026-12-15"
	cs.Db.me.save($m)

Function isSystem() : Boolean
	var $m : 4D.Entity:=ds.AppMeta.query("metaKey = :1"; "workingDate").first()
	return ($m=Null) || ($m.metaValue="system")
