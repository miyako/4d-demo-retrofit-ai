// Clients and contractors.
singleton Class constructor()

Function saveClient($data : Object) : Object
	return cs.Db.me.atomic(This; This._saveClient; [$data])

// $data: {name; contactName; email; phone; segment; city}
Function _saveClient($data : Object) : Object
	var $db : cs.Db:=cs.Db.me
	var $c : 4D.Entity
	$db.require($data.name#""; "Give the client a name.")
	$db.require($data.contactName#""; "Enter a contact person; documents are addressed to them.")
	$db.require(($data.email="") || Match regex("[^@ ]+@[^@ ]+\\.[^@ ]+"; $data.email); "The e-mail address is not complete.")
	$db.require(ds.Client.query("name = :1"; $data.name).length=0; "There is already a client called "+$data.name+".")
	$data.code:=This.code("Client"; $data.name)
	$c:=$db.create("Client"; $data)
	$db.audit($c; "created"; ""; ""; $c.name)
	return {clientID: $c.ID; message: $c.name+" can now own buildings."}

Function saveContractor($id : Integer; $data : Object) : Object
	return cs.Db.me.atomic(This; This._saveContractor; [$id; $data])

// $id 0 creates a firm. $data: {name; trade; city; contactName; insuredUntil; maxParallel}
Function _saveContractor($id : Integer; $data : Object) : Object
	var $db : cs.Db:=cs.Db.me
	var $c; $o : 4D.Entity
	$db.require($data.name#""; "Give the firm a name.")
	$db.require($data.contactName#""; "Enter a contact person; orders are addressed to them.")
	$db.require($data.insuredUntil#!00-00-00!; "Enter the date the insurance ends.")
	$db.require(($data.maxParallel>=1) && ($data.maxParallel<=20); "The number of crews must be between 1 and 20.")
	$db.require(ds.Contractor.query("name = :1 and ID # :2"; $data.name; $id).length=0; "There is already a firm called "+$data.name+".")
	If ($id=0)
		$data.code:=This.code("Contractor"; $data.name)
		$data.rating:=3
		$c:=$db.create("Contractor"; $data)
		$db.audit($c; "created"; ""; ""; $c.name)
		return {contractorID: $c.ID; message: $c.name+" can now receive orders."}
	End if
	$c:=ds.Contractor.get($id)
	$db.require($c#Null; "The firm no longer exists.")
	$db.require(($c.commitments.length=0) || ($c.trade=$data.trade); $c.name+" has orders as "+$c.trade+"; the trade cannot change.")
	For each ($o; $c.commitments.query("status = :1"; "committed"))
		$db.require(cs.ProjectService.me.overlaps($id; $o.startOn; $o.endOn; $o.ID)<$data.maxParallel; "The orders already placed need more crews than "+String($data.maxParallel)+".")
	End for each
	$db.audit($c; "changed"; ""; ""; "Insured until "+cs.Fmt.me.day($c.insuredUntil)+" → "+cs.Fmt.me.day($data.insuredUntil))
	$c.fromObject($data)
	$db.save($c)
	return {contractorID: $c.ID; message: $c.name+" is updated."}

// Unique short code from the name.
Function code($class : Text; $name : Text) : Text
	var $n : Integer
	var $code; $base : Text
	$base:=Uppercase(Substring(Replace string($name; " "; ""); 1; 3); *)
	$code:=$base
	While (ds[$class].query("code = :1"; $code).length>0)
		$n+=1
		$code:=$base+String($n)
	End while
	return $code
