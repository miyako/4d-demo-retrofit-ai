// Projected against metered energy, corrected for the weather of each month; and the exception list.
singleton Class constructor()

// Tolerance before a building counts as under-performing.
Function tolerance() : Real
	return 10

Function verify($p : 4D.Entity) : Object
	var $ev; $r; $row : Object
	var $m : 4D.Entity
	var $from : Text
	var $hdd : Real
	$ev:=cs.ScenarioService.me.evaluate($p.quotation.scenario)
	$hdd:=$p.quotation.scenario.assessment.hdd
	$r:={series: []; actual: 0; expected: 0; baseline: 0; evaluation: $ev}
	$from:=cs.Fmt.me.nextPeriod(cs.Fmt.me.period($p.completedOn))
	For each ($m; ds.MeterReading.query("propertyID = :1 and period >= :2"; $p.propertyID; $from).orderBy("period"))
		$row:={period: $m.period; hdd: $m.hdd; actual: $m.kWh; expected: cs.EnergyModel.me.month($ev.after; $hdd; $m.hdd); baseline: cs.EnergyModel.me.month($ev.before; $hdd; $m.hdd)}
		$r.series.push($row)
		$r.actual+=$row.actual
		$r.expected+=$row.expected
		$r.baseline+=$row.baseline
	End for each
	$r.months:=$r.series.length
	$r.gapPct:=$r.expected=0 ? 0 : (100*($r.actual-$r.expected)/$r.expected)
	$r.saved:=$r.baseline-$r.actual
	$r.promised:=$r.baseline-$r.expected
	$r.realisedPct:=$r.promised=0 ? 0 : (100*$r.saved/$r.promised)
	Case of
		: ($r.months<3)
			$r.verdict:="collecting"
		: ($r.gapPct>This.tolerance())
			$r.verdict:="underperforming"
		Else
			$r.verdict:="confirmed"
	End case
	return $r

// Everything that needs a decision today. Each row leads to the page where it is solved.
Function exceptions() : Collection
	var $rows : Collection:=[]
	var $today : Date:=cs.Clock.me.today()
	var $f : cs.Fmt:=cs.Fmt.me
	var $e : 4D.Entity
	var $v : Object
	For each ($e; ds.Phase.query("status in :1 and plannedEnd < :2 and project.status in :3"; ["planned"; "inProgress"]; $today; ["planned"; "onSite"]).orderBy("plannedEnd"))
		$rows.push({rank: 1; kind: "Late phase"; what: $e.name+", due "+$f.day($e.plannedEnd); site: $e.project.property.name; propertyID: $e.project.propertyID; page: 4})
	End for each
	For each ($e; ds.Reservation.query("status = :1 and project.status in :2"; "short"; ["planned"; "onSite"]))
		$rows.push({rank: 1; kind: "Material short"; what: $f.num($e.quantity)+" "+$e.material.unit+" "+$e.material.name; site: $e.project.property.name; propertyID: $e.project.propertyID; page: 7})
	End for each
	For each ($e; ds.ChangeOrder.query("status = :1"; "raised"))
		$rows.push({rank: 2; kind: "Change to decide"; what: $e.number+" "+$e.title+", "+$f.money($e.costImpact); site: $e.project.property.name; propertyID: $e.project.propertyID; page: 5})
	End for each
	For each ($e; ds.Invoice.query("status = :1"; "received"))
		$rows.push({rank: 3; kind: "Invoice to approve"; what: $e.reference+" "+$e.contractor.name+", "+$f.money($e.amount); site: $e.commitment.project.property.name; propertyID: $e.commitment.project.propertyID; page: 5})
	End for each
	For each ($e; ds.Project.query("status = :1"; "completed"))
		$v:=This.verify($e)
		If ($v.verdict="underperforming")
			$rows.push({rank: 1; kind: "Performance gap"; what: "Uses "+$f.dec($v.gapPct; 0)+" % more than projected"; site: $e.property.name; propertyID: $e.propertyID; page: 6})
		End if
	End for each
	For each ($e; ds.Survey.query("status = :1 and scheduledOn < :2"; "planned"; $today))
		$rows.push({rank: 2; kind: "Survey overdue"; what: $e.number+", planned "+$f.day($e.scheduledOn)+", "+$e.engineer.name; site: $e.property.name; propertyID: $e.propertyID; page: 2})
	End for each
	For each ($e; ds.Survey.query("status = :1"; "inProgress"))
		$rows.push({rank: 3; kind: "Survey to finish"; what: $e.number+", "+$e.engineer.name; site: $e.property.name; propertyID: $e.propertyID; page: 2})
	End for each
	For each ($e; ds.Quotation.query("status = :1 and validUntil <= :2"; "issued"; $today+21))
		$rows.push({rank: 2; kind: "Offer ending"; what: $e.number+" valid until "+$f.day($e.validUntil); site: $e.property.name; propertyID: $e.propertyID; page: 3})
	End for each
	For each ($e; ds.Contractor.all())
		If ($e.commitments.query("status = :1 and endOn > :2"; "committed"; $e.insuredUntil).length>0)
			$rows.push({rank: 1; kind: "Insurance gap"; what: $e.name+", insured until "+$f.day($e.insuredUntil); site: "Contractors"; propertyID: 0; page: 7})
		End if
	End for each
	return $rows.orderBy("rank asc, kind asc, site asc")

// Where a building stands, in words, and which page moves it forward.
Function stage($p : 4D.Entity) : Object
	var $e : 4D.Entity
	var $f : cs.Fmt:=cs.Fmt.me
	$e:=$p.projects.query("status in :1"; ["planned"; "onSite"]).first()
	If ($e#Null)
		return {key: $e.status; text: ($e.status="planned" ? "Works planned from " : "On site since ")+$f.day($e.startOn); page: 4}
	End if
	$e:=$p.projects.query("status = :1"; "completed").orderBy("completedOn desc").first()
	If ($e#Null)
		return {key: "completed"; text: "Renovated, finished "+$f.day($e.completedOn); page: 6}
	End if
	$e:=$p.quotations.query("status = :1"; "issued").first()
	If ($e#Null)
		return {key: "quoted"; text: "Offer "+$e.number+" with the client"; page: 3}
	End if
	$e:=$p.surveys.query("status in :1"; ["planned"; "inProgress"]).first()
	If ($e#Null)
		return {key: "survey"; text: ($e.status="planned" ? "Survey planned for " : "Survey under way since ")+$f.day($e.scheduledOn); page: 2}
	End if
	If ($p.scenarios.length>0)
		return {key: "scenarios"; text: String($p.scenarios.length)+" scenario(s) modelled"; page: 3}
	End if
	If ($p.assessments.length>0)
		return {key: "assessed"; text: "Assessed; no scenario yet"; page: 3}
	End if
	return {key: "new"; text: "Not surveyed yet"; page: 2}

// Best knowledge of the current band: after works for renovated buildings.
Function bandNow($p : 4D.Entity) : Text
	var $a; $e : 4D.Entity
	$e:=$p.projects.query("status = :1"; "completed").orderBy("completedOn desc").first()
	$a:=$p.assessments.query("status = :1"; "issued").first()
	If ($a=Null)
		return "?"
	End if
	If (($e#Null) && ($a.issuedOn<$e.completedOn))
		return cs.ScenarioService.me.evaluate($e.quotation.scenario).after.band
	End if
	return $a.band
