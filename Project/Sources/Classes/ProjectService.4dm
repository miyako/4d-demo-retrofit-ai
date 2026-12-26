// Works: phases, contractor commitments, invoices, change orders and the cost position.
singleton Class constructor()

Function _live($p : 4D.Entity)
	cs.Db.me.require($p#Null; "Choose a project.")
	cs.Db.me.require(["planned"; "onSite"].indexOf($p.status)>=0; $p.number+" is "+$p.status+".")

// Budget of a phase including approved change orders.
Function allowance($phase : 4D.Entity) : Real
	return Round($phase.budget+Num($phase.changes.query("status = :1"; "approved").sum("costImpact")); 2)

Function committed($phase : 4D.Entity) : Real
	return Round(Num($phase.commitments.query("status # :1"; "cancelled").sum("amount")); 2)

// ------------------------------------------------------------- commitments
// Highest number of the contractor's live orders that overlap the period on any one day.
Function overlaps($contractorID : Integer; $from : Date; $to : Date; $exceptID : Integer) : Integer
	var $c; $d : 4D.Entity
	var $n; $max : Integer
	var $sel : 4D.EntitySelection:=ds.Commitment.query("contractorID = :1 and status = :2 and startOn <= :3 and endOn >= :4 and ID # :5"; $contractorID; "committed"; $to; $from; $exceptID)
	// the peak always falls on the first day of one of the orders, or on $from
	For each ($c; $sel)
		$n:=0
		For each ($d; $sel)
			If (($d.startOn<=($c.startOn>$from ? $c.startOn : $from)) && ($d.endOn>=($c.startOn>$from ? $c.startOn : $from)))
				$n+=1
			End if
		End for each
		$max:=$n>$max ? $n : $max
	End for each
	return $max

Function _checkContractor($c : 4D.Entity; $from : Date; $to : Date; $exceptID : Integer)
	var $clash : 4D.Entity
	cs.Db.me.require($c.insuredUntil>=$to; $c.name+" is insured only until "+cs.Fmt.me.day($c.insuredUntil)+"; the work ends "+cs.Fmt.me.day($to)+".")
	If (This.overlaps($c.ID; $from; $to; $exceptID)>=$c.maxParallel)
		$clash:=ds.Commitment.query("contractorID = :1 and status = :2 and startOn <= :3 and endOn >= :4 and ID # :5"; $c.ID; "committed"; $to; $from; $exceptID).orderBy("startOn").first()
		cs.Db.me.fail($c.name+" has no free crew: already on "+$clash.project.property.name+" from "+cs.Fmt.me.day($clash.startOn)+" to "+cs.Fmt.me.day($clash.endOn)+".")
	End if

Function commit($data : Object) : Object
	return cs.Db.me.atomic(This; This._commit; [$data])

// $data: {phaseID; contractorID; amount}
Function _commit($data : Object) : Object
	var $db : cs.Db:=cs.Db.me
	var $ph; $c; $m : 4D.Entity
	var $key : Text
	var $room : Real
	$ph:=ds.Phase.get($data.phaseID)
	$db.require($ph#Null; "Choose a phase.")
	This._live($ph.project)
	$db.require($ph.status#"completed"; "The phase is completed.")
	$c:=ds.Contractor.get($data.contractorID)
	$db.require($c#Null; "Choose a contractor.")
	$db.require($c.trade=$ph.trade; $c.name+" works in "+$c.trade+", not "+$ph.trade+".")
	$db.require($data.amount>0; "Enter an amount greater than zero.")
	$key:=String($ph.ID)+"|"+String($c.ID)
	$db.require(ds.Commitment.query("dedupeKey = :1"; $key).length=0; $c.name+" already has an order for this phase.")
	$room:=Round(This.allowance($ph)-This.committed($ph); 2)
	$db.require($data.amount<=$room; "Only "+cs.Fmt.me.cents($room)+" of the phase budget is free. Raise a change order for more.")
	This._checkContractor($c; $ph.plannedStart; $ph.plannedEnd; 0)
	$m:=$db.create("Commitment"; {number: $db.nextNumber("ORD"); projectID: $ph.projectID; phaseID: $ph.ID; contractorID: $c.ID; status: "committed"; amount: Round($data.amount; 2); startOn: $ph.plannedStart; endOn: $ph.plannedEnd; committedOn: cs.Clock.me.today(); dedupeKey: $key})
	$db.audit($m; "committed"; ""; "committed"; $c.name+" "+cs.Fmt.me.cents($m.amount))
	return {commitmentID: $m.ID; message: $m.number+" placed with "+$c.name+" for "+cs.Fmt.me.money($m.amount)+"."}

Function cancelCommitment($id : Integer) : Object
	return cs.Db.me.atomic(This; This._cancelCommitment; [$id])

Function _cancelCommitment($id : Integer) : Object
	var $m : 4D.Entity:=ds.Commitment.get($id)
	cs.Db.me.require($m#Null; "Choose an order.")
	cs.Db.me.require($m.invoices.length=0; $m.number+" has invoices and cannot be cancelled.")
	$m.dedupeKey:=$m.dedupeKey+"|cancelled "+String($m.ID)
	cs.Db.me.move($m; ["committed"]; "cancelled"; "")
	return {message: $m.number+" is cancelled."}

// ------------------------------------------------------------- phases
Function startPhase($id : Integer) : Object
	return cs.Db.me.atomic(This; This._startPhase; [$id])

Function _startPhase($id : Integer) : Object
	var $db : cs.Db:=cs.Db.me
	var $ph; $p; $before : 4D.Entity
	$ph:=ds.Phase.get($id)
	$db.require($ph#Null; "Choose a phase.")
	$p:=$ph.project
	This._live($p)
	$before:=$p.phases.query("seq < :1 and status # :2"; $ph.seq; "completed").orderBy("seq").first()
	$db.require($before=Null; "Finish “"+($before=Null ? "" : $before.name)+"” first.")
	$db.require($ph.commitments.query("status = :1"; "committed").length>0; "Place an order with a contractor before starting “"+$ph.name+"”.")
	cs.StockService.me._issue($ph)
	$ph.actualStart:=cs.Clock.me.today()
	$db.move($ph; ["planned"]; "inProgress"; $p.number)
	If ($p.status="planned")
		$p.startOn:=cs.Clock.me.today()
		$db.move($p; ["planned"]; "onSite"; $ph.name)
	End if
	return {message: "“"+$ph.name+"” has started."}

Function completePhase($id : Integer) : Object
	return cs.Db.me.atomic(This; This._completePhase; [$id])

Function _completePhase($id : Integer) : Object
	var $ph; $p; $c : 4D.Entity
	$ph:=ds.Phase.get($id)
	cs.Db.me.require($ph#Null; "Choose a phase.")
	$p:=$ph.project
	cs.Db.me.require($ph.changes.query("status = :1"; "raised").length=0; "Decide the open change order on this phase first.")
	$ph.actualEnd:=cs.Clock.me.today()
	cs.Db.me.move($ph; ["inProgress"]; "completed"; $p.number)
	For each ($c; $ph.commitments.query("status = :1"; "committed"))
		cs.Db.me.move($c; ["committed"]; "completed"; "")
	End for each
	If ($p.phases.query("status # :1"; "completed").length=0)
		$p.completedOn:=cs.Clock.me.today()
		cs.Db.me.move($p; ["onSite"]; "completed"; "All phases completed")
		return {message: $p.number+" is complete. Metered energy will now be checked against the projection."}
	End if
	return {message: "“"+$ph.name+"” is completed."}

Function cancelProject($id : Integer) : Object
	return cs.Db.me.atomic(This; This._cancelProject; [$id])

// Reversal of an acceptance, only before work starts.
Function _cancelProject($id : Integer) : Object
	var $p; $c; $o : 4D.Entity
	$p:=ds.Project.get($id)
	cs.Db.me.require($p#Null; "Choose a project.")
	cs.Db.me.move($p; ["planned"]; "cancelled"; "Before start on site")
	cs.StockService.me._release($p)
	For each ($c; $p.commitments.query("status = :1"; "committed"))
		This._cancelCommitment($c.ID)
	End for each
	For each ($o; $p.changes.query("status = :1"; "raised"))
		cs.Db.me.move($o; ["raised"]; "rejected"; "Project cancelled")
	End for each
	return {message: $p.number+" is cancelled; material and contractors are free again."}

// ------------------------------------------------------------- invoices
Function invoice($data : Object) : Object
	return cs.Db.me.atomic(This; This._invoice; [$data])

// $data: {commitmentID; reference; amount}
Function _invoice($data : Object) : Object
	var $db : cs.Db:=cs.Db.me
	var $c; $i : 4D.Entity
	var $key : Text
	$c:=ds.Commitment.get($data.commitmentID)
	$db.require(($c#Null) && ($c.status#"cancelled"); "Choose a live order.")
	$db.require($data.reference#""; "Enter the contractor's invoice reference.")
	$db.require($data.amount>0; "Enter an amount greater than zero.")
	$key:=String($c.contractorID)+"|"+$data.reference
	$db.require(ds.Invoice.query("dedupeKey = :1"; $key).length=0; "Invoice "+$data.reference+" from "+$c.contractor.name+" is already recorded.")
	$i:=$db.create("Invoice"; {number: $db.nextNumber("INV"); commitmentID: $c.ID; contractorID: $c.contractorID; reference: $data.reference; amount: Round($data.amount; 2); receivedOn: cs.Clock.me.today(); status: "received"; dedupeKey: $key})
	$db.audit($i; "received"; ""; "received"; $c.number)
	return {invoiceID: $i.ID; message: $i.number+" recorded; it now needs approval."}

Function approveInvoice($id : Integer) : Object
	return cs.Db.me.atomic(This; This._approveInvoice; [$id])

Function _approveInvoice($id : Integer) : Object
	var $i; $c : 4D.Entity
	var $paid : Real
	$i:=ds.Invoice.get($id)
	cs.Db.me.require($i#Null; "Choose an invoice.")
	cs.Db.me.require($i.status="received"; $i.number+" is "+$i.status+"; it cannot become approved.")
	$c:=$i.commitment
	$paid:=Num($c.invoices.query("status = :1"; "approved").sum("amount"))
	cs.Db.me.require(Round($paid+$i.amount; 2)<=$c.amount; $i.number+" would exceed order "+$c.number+" by "+cs.Fmt.me.cents(Round(($paid+$i.amount)-$c.amount; 2))+".")
	$i.approvedOn:=cs.Clock.me.today()
	cs.Db.me.move($i; ["received"]; "approved"; cs.Fmt.me.cents($i.amount))
	return {message: $i.number+" is approved."}

Function disputeInvoice($id : Integer) : Object
	return cs.Db.me.atomic(This; This._disputeInvoice; [$id])

Function _disputeInvoice($id : Integer) : Object
	var $i : 4D.Entity:=ds.Invoice.get($id)
	cs.Db.me.require($i#Null; "Choose an invoice.")
	cs.Db.me.move($i; ["received"]; "disputed"; "")
	return {message: $i.number+" is disputed."}

// ------------------------------------------------------------- change orders
Function raiseChange($data : Object) : Object
	return cs.Db.me.atomic(This; This._raiseChange; [$data])

// $data: {phaseID; title; reason; costImpact; clientImpact; daysImpact}
Function _raiseChange($data : Object) : Object
	var $db : cs.Db:=cs.Db.me
	var $ph; $o : 4D.Entity
	$ph:=ds.Phase.get($data.phaseID)
	$db.require($ph#Null; "Choose a phase.")
	This._live($ph.project)
	$db.require($ph.status#"completed"; "“"+$ph.name+"” is completed; choose a later phase.")
	$db.require($data.title#""; "Describe the change.")
	$db.require(($data.daysImpact>=0) && ($data.daysImpact<=120); "The delay must be between 0 and 120 days.")
	$db.require(($data.costImpact#0) || ($data.clientImpact#0) || ($data.daysImpact#0); "A change order needs a cost, a price or a delay.")
	$o:=$db.create("ChangeOrder"; {number: $db.nextNumber("CHG"); projectID: $ph.projectID; phaseID: $ph.ID; title: $data.title; reason: $data.reason; status: "raised"; costImpact: Round($data.costImpact; 2); clientImpact: Round($data.clientImpact; 2); daysImpact: $data.daysImpact; raisedOn: cs.Clock.me.today()})
	$db.audit($o; "raised"; ""; "raised"; $o.title)
	return {changeID: $o.ID; message: $o.number+" raised; it needs a decision."}

Function approveChange($id : Integer; $staffID : Integer) : Object
	return cs.Db.me.atomic(This; This._approveChange; [$id; $staffID])

// Budget, contract and programme move together, or not at all.
Function _approveChange($id : Integer; $staffID : Integer) : Object
	var $db : cs.Db:=cs.Db.me
	var $o; $who; $ph; $c; $p : 4D.Entity
	$o:=ds.ChangeOrder.get($id)
	$db.require($o#Null; "Choose a change order.")
	$who:=ds.Staff.get($staffID)
	$db.require($who#Null; "Choose who approves the change.")
	$db.require(Abs($o.costImpact)<=$who.approvalLimit; $who.name+" may approve up to "+cs.Fmt.me.money($who.approvalLimit)+"; this change costs "+cs.Fmt.me.money($o.costImpact)+".")
	$p:=$o.project
	This._live($p)
	$db.require(Round((This.allowance($o.phase)+$o.costImpact)-This.committed($o.phase); 2)>=0; "The reduced budget would no longer cover the orders placed.")
	$o.decidedOn:=cs.Clock.me.today()
	$o.decidedByID:=$who.ID
	$db.move($o; ["raised"]; "approved"; $who.name+", "+cs.Fmt.me.cents($o.costImpact))
	If ($o.daysImpact>0)
		For each ($ph; $p.phases.query("seq >= :1 and status # :2"; $o.phase.seq; "completed").orderBy("seq"))
			If ($ph.seq>$o.phase.seq)
				$ph.plannedStart:=$ph.plannedStart+$o.daysImpact
			End if
			$ph.plannedEnd:=$ph.plannedEnd+$o.daysImpact
			$db.save($ph)
			For each ($c; $ph.commitments.query("status = :1"; "committed"))
				This._checkContractor($c.contractor; $ph.plannedStart; $ph.plannedEnd; $c.ID)
				$c.startOn:=$ph.plannedStart
				$c.endOn:=$ph.plannedEnd
				$db.save($c)
			End for each
		End for each
		$p.plannedEnd:=$p.plannedEnd+$o.daysImpact
		$db.save($p)
	End if
	return {message: $o.number+" approved"+($o.daysImpact>0 ? ("; the programme moves by "+String($o.daysImpact)+" days.") : ".")}

Function rejectChange($id : Integer; $staffID : Integer) : Object
	return cs.Db.me.atomic(This; This._rejectChange; [$id; $staffID])

Function _rejectChange($id : Integer; $staffID : Integer) : Object
	var $o : 4D.Entity:=ds.ChangeOrder.get($id)
	cs.Db.me.require($o#Null; "Choose a change order.")
	$o.decidedOn:=cs.Clock.me.today()
	$o.decidedByID:=$staffID
	cs.Db.me.move($o; ["raised"]; "rejected"; "")
	return {message: $o.number+" is rejected; nothing changes."}

// ------------------------------------------------------------- cost position
Function position($p : 4D.Entity) : Object
	var $r : Object:={}
	var $ph : 4D.Entity
	var $q : 4D.Entity:=$p.quotation
	var $done; $free : Real
	$r.works:=$q.worksTotal
	$r.contingency:=Round($q.worksTotal*$q.contingencyPct/100; 2)
	$r.fee:=Round($q.worksTotal*$q.feePct/100; 2)
	$r.original:=$p.contractValue
	$r.changes:=Num($p.changes.query("status = :1"; "approved").sum("clientImpact"))
	$r.changeCost:=Num($p.changes.query("status = :1"; "approved").sum("costImpact"))
	$r.pending:=Num($p.changes.query("status = :1"; "raised").sum("costImpact"))
	$r.contract:=Round($r.original+$r.changes; 2)
	$r.committed:=Num($p.commitments.query("status # :1"; "cancelled").sum("amount"))
	For each ($ph; $p.phases)
		// a finished phase will not order more
		$done:=This.committed($ph)
		If ($ph.status#"completed")
			$free+=This.allowance($ph)-$done
		End if
	End for each
	$r.toCommit:=Round($free; 2)
	$r.invoiced:=Num(ds.Invoice.query("commitment.projectID = :1 and status = :2"; $p.ID; "approved").sum("amount"))
	$r.waiting:=Num(ds.Invoice.query("commitment.projectID = :1 and status = :2"; $p.ID; "received").sum("amount"))
	$r.forecast:=Round($r.committed+$r.toCommit+$r.pending; 2)
	$r.margin:=Round($r.contract-$r.forecast; 2)
	$r.marginPct:=$r.contract=0 ? 0 : (100*$r.margin/$r.contract)
	return $r
