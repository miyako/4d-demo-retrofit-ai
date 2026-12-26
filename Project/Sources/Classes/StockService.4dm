// Material stock: reservation, receipt, issue and release. On-hand stock never goes below what is reserved.
singleton Class constructor()

Function reserved($materialID : Integer) : Real
	return Num(ds.Reservation.query("materialID = :1 and status = :2"; $materialID; "reserved").sum("quantity"))

Function available($m : 4D.Entity) : Real
	return $m.stockQty-This.reserved($m.ID)

// Returns 1 when stock does not cover the need, else 0. Call inside a transaction.
Function _reserve($materialID : Integer; $phase : 4D.Entity; $quantity : Real) : Integer
	var $m : 4D.Entity:=ds.Material.get($materialID)
	var $ok : Boolean:=This.available($m)>=$quantity
	cs.Db.me.create("Reservation"; {materialID: $materialID; projectID: $phase.projectID; phaseID: $phase.ID; quantity: $quantity; status: $ok ? "reserved" : "short"})
	return $ok ? 0 : 1

Function receive($materialID : Integer; $quantity : Real; $reason : Text) : Object
	return cs.Db.me.atomic(This; This._receive; [$materialID; $quantity; $reason])

// Books a delivery, then covers short reservations, oldest first.
Function _receive($materialID : Integer; $quantity : Real; $reason : Text) : Object
	var $m; $r : 4D.Entity
	var $n : Integer
	cs.Db.me.require($quantity>0; "Enter a quantity greater than zero.")
	$m:=ds.Material.get($materialID)
	cs.Db.me.require($m#Null; "Choose a material.")
	This._book($m; $quantity; 0; $reason)
	For each ($r; ds.Reservation.query("materialID = :1 and status = :2"; $materialID; "short").orderBy("ID"))
		If (This.available($m)>=$r.quantity)
			$r.status:="reserved"
			cs.Db.me.save($r)
			$n+=1
		End if
	End for each
	return {covered: $n; message: cs.Fmt.me.num($quantity)+" "+$m.unit+" of "+$m.name+" received."+($n>0 ? (" "+String($n)+" shortage(s) covered.") : "")}

Function _book($m : 4D.Entity; $quantity : Real; $projectID : Integer; $reason : Text)
	cs.Db.me.require(($m.stockQty+$quantity)>=0; "Not enough "+$m.name+" in stock.")
	$m.stockQty:=Round($m.stockQty+$quantity; 1)
	cs.Db.me.save($m)
	cs.Db.me.create("StockMovement"; {materialID: $m.ID; projectID: $projectID; onDay: cs.Clock.me.today(); quantity: $quantity; reason: $reason})

// Issues everything a phase needs, or nothing.
Function _issue($phase : 4D.Entity)
	var $r : 4D.Entity
	var $short : 4D.EntitySelection:=$phase.reservations.query("status = :1"; "short")
	If ($short.length>0)
		cs.Db.me.fail("Waiting for material: "+cs.Fmt.me.num($short.first().quantity)+" "+$short.first().material.unit+" of "+$short.first().material.name+". Receive it under Resources.")
	End if
	For each ($r; $phase.reservations.query("status = :1"; "reserved"))
		$r.status:="issued"
		cs.Db.me.save($r)
		This._book($r.material; -$r.quantity; $phase.projectID; "Issued to "+$phase.project.number)
	End for each

Function _release($project : 4D.Entity)
	var $r : 4D.Entity
	For each ($r; $project.reservations.query("status in :1"; ["reserved"; "short"]))
		$r.status:="released"
		cs.Db.me.save($r)
	End for each
