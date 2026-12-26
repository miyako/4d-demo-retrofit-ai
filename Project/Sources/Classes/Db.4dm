// Persistence helpers: atomic work units, checked saves, numbering and audit trail.
shared singleton Class constructor()

// Runs $work (a function of $owner) in a transaction. Any thrown error or refused save undoes everything.
Function atomic($owner : Object; $work : 4D.Function; $args : Collection) : Object
	var $r : Object
	ds.startTransaction()
	Try
		$r:=$work.apply($owner; $args)
		$r.success:=True
		ds.validateTransaction()
	Catch
		$r:={success: False; message: This.why()}
		ds.cancelTransaction()
	End try
	return $r

Function why() : Text
	var $errors : Collection:=Last errors
	If (($errors=Null) || ($errors.length=0))
		return "Unknown error"
	End if
	return String($errors[0].message)

Function fail($message : Text)
	throw({errCode: 1001; message: $message})

Function require($condition : Boolean; $message : Text)
	If (Not($condition))
		This.fail($message)
	End if

Function save($e : 4D.Entity)
	var $status : Object:=$e.save()
	If (Not($status.success))
		This.fail("The "+$e.getDataClass().getInfo().name+" record could not be saved ("+String($status.statusText)+"). Someone may have changed it; reload and try again.")
	End if

Function create($class : Text; $values : Object) : 4D.Entity
	var $e : 4D.Entity:=ds[$class].new()
	var $k : Text
	For each ($k; $values)
		$e[$k]:=$values[$k]
	End for each
	This.save($e)
	return $e

// Yearly sequence, for example QUO-2026-0007.
Function nextNumber($prefix : Text) : Text
	var $name : Text:=$prefix+"-"+String(Year of(cs.Clock.me.today()))
	var $c : 4D.Entity:=ds.Counter.query("name = :1"; $name).first()
	If ($c=Null)
		$c:=ds.Counter.new()
		$c.name:=$name
		$c.current:=0
	End if
	$c.current:=$c.current+1
	This.save($c)
	return $name+"-"+String($c.current; "0000")

Function audit($e : 4D.Entity; $action : Text; $from : Text; $to : Text; $detail : Text)
	This.create("AuditEntry"; {atTime: cs.Fmt.me.iso(cs.Clock.me.today())+" "+String(Current time; HH MM SS); entity: $e.getDataClass().getInfo().name; entityID: $e.ID; action: $action; fromState: $from; toState: $to; detail: Substring($detail; 1; 250)})

// Moves an entity along its lifecycle; refuses any transition that is not in $allowedFrom.
Function move($e : 4D.Entity; $allowedFrom : Collection; $to : Text; $detail : Text)
	var $from : Text:=$e.status
	This.require($allowedFrom.indexOf($from)>=0; $e.getDataClass().getInfo().name+" "+($e.number#Null ? $e.number : ($e.name#Null ? $e.name : ""))+" is "+$from+"; it cannot become "+$to+".")
	$e.status:=$to
	This.save($e)
	This.audit($e; $to; $from; $to; $detail)
