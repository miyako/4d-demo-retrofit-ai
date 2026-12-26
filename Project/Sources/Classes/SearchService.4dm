// Search over persisted records with combined criteria. Each row knows the page and building it leads to.
singleton Class constructor()

// text: searched attributes; status, date and amount: attribute names or "".
Function specs() : Collection
	return [\
		{type: "Building"; class: "Property"; text: ["name"; "code"; "address"; "city"; "postcode"; "buildingType"; "client.name"]; status: ""; date: ""; amount: ""; page: 2}; \
		{type: "Client"; class: "Client"; text: ["name"; "code"; "contactName"; "city"; "segment"; "email"]; status: ""; date: ""; amount: ""; page: 1}; \
		{type: "Survey"; class: "Survey"; text: ["number"; "notes"; "engineer.name"; "property.name"; "heatingSystem"]; status: "status"; date: "scheduledOn"; amount: ""; page: 2}; \
		{type: "Assessment"; class: "Assessment"; text: ["number"; "property.name"; "band"]; status: "status"; date: "issuedOn"; amount: ""; page: 2}; \
		{type: "Scenario"; class: "Scenario"; text: ["number"; "name"; "property.name"; "items.measure.name"]; status: "status"; date: "createdOn"; amount: ""; page: 3}; \
		{type: "Quotation"; class: "Quotation"; text: ["number"; "property.name"; "property.client.name"; "lines.description"]; status: "status"; date: "createdOn"; amount: "netTotal"; page: 3}; \
		{type: "Project"; class: "Project"; text: ["number"; "name"; "manager.name"; "property.city"]; status: "status"; date: "startOn"; amount: "contractValue"; page: 4}; \
		{type: "Order"; class: "Commitment"; text: ["number"; "contractor.name"; "project.name"; "phase.name"]; status: "status"; date: "committedOn"; amount: "amount"; page: 4}; \
		{type: "Invoice"; class: "Invoice"; text: ["number"; "reference"; "contractor.name"; "commitment.project.name"]; status: "status"; date: "receivedOn"; amount: "amount"; page: 5}; \
		{type: "Change order"; class: "ChangeOrder"; text: ["number"; "title"; "reason"; "project.name"]; status: "status"; date: "raisedOn"; amount: "costImpact"; page: 5}; \
		{type: "Contractor"; class: "Contractor"; text: ["name"; "code"; "trade"; "city"; "contactName"]; status: ""; date: ""; amount: ""; page: 7}; \
		{type: "Material"; class: "Material"; text: ["name"; "code"]; status: ""; date: ""; amount: ""; page: 7}; \
		{type: "Document"; class: "IssuedDocument"; text: ["number"; "title"; "property.name"]; status: ""; date: "issuedOn"; amount: ""; page: 8}]

Function types() : Collection
	return This.specs().extract("type")

// $c: {text; type; status; from; to; min; max}. Criteria a record type does not have exclude that type.
Function run($c : Object) : Object
	var $rows : Collection:=[]
	var $counts : Collection:=[]
	var $s : Object
	var $sel : 4D.EntitySelection
	var $e : 4D.Entity
	var $q; $a : Text
	var $parts : Collection
	var $like : Text
	$like:="@"+Replace string($c.text; "@"; "")+"@"
	For each ($s; This.specs())
		Case of
			: (($c.type#"") && ($c.type#$s.type))
			: (($c.status#"") && ($s.status=""))
			: ((($c.from#!00-00-00!) || ($c.to#!00-00-00!)) && ($s.date=""))
			: ((($c.min#0) || ($c.max#0)) && ($s.amount=""))
			Else
				$parts:=[]
				For each ($a; $s.text)
					$parts.push($a+" = :1")
				End for each
				$q:="("+$parts.join(" or ")+")"
				$sel:=ds[$s.class].query($q; $like)
				If ($c.status#"")
					$sel:=$sel.query($s.status+" = :1"; $c.status)
				End if
				If ($c.from#!00-00-00!)
					$sel:=$sel.query($s.date+" >= :1"; $c.from)
				End if
				If ($c.to#!00-00-00!)
					$sel:=$sel.query($s.date+" <= :1"; $c.to)
				End if
				If ($c.min#0)
					$sel:=$sel.query($s.amount+" >= :1"; $c.min)
				End if
				If ($c.max#0)
					$sel:=$sel.query($s.amount+" <= :1"; $c.max)
				End if
				If ($sel.length>0)
					$counts.push({type: $s.type; count: $sel.length})
				End if
				For each ($e; $sel)
					$rows.push(This.row($s; $e))
				End for each
		End case
	End for each
	return {rows: $rows; counts: $counts}

Function row($s : Object; $e : 4D.Entity) : Object
	var $f : cs.Fmt:=cs.Fmt.me
	var $r : Object:={type: $s.type; ID: $e.ID; page: $s.page; propertyID: 0; ref: ""; title: ""; detail: ""; status: ""; date: ""; amount: ""}
	Case of
		: ($s.type="Building")
			$r.ref:=$e.code
			$r.title:=$e.name
			$r.detail:=$e.buildingType+", "+$e.city+", "+$e.client.name
			$r.propertyID:=$e.ID
		: ($s.type="Client")
			$r.ref:=$e.code
			$r.title:=$e.name
			$r.detail:=$e.contactName+", "+$e.city
			$r.propertyID:=$e.properties.length>0 ? $e.properties.first().ID : 0
		: ($s.type="Contractor")
			$r.ref:=$e.code
			$r.title:=$e.name
			$r.detail:=$e.trade+", "+$e.city
		: ($s.type="Material")
			$r.ref:=$e.code
			$r.title:=$e.name
			$r.detail:=$f.num($e.stockQty)+" "+$e.unit+" in stock"
		: ($s.type="Order")
			$r.title:=$e.contractor.name
			$r.detail:=$e.phase.name+", "+$e.project.property.name
			$r.propertyID:=$e.project.propertyID
		: ($s.type="Invoice")
			$r.title:=$e.reference+" "+$e.contractor.name
			$r.detail:=$e.commitment.project.property.name
			$r.propertyID:=$e.commitment.project.propertyID
		: ($s.type="Change order")
			$r.title:=$e.title
			$r.detail:=$e.project.property.name
			$r.propertyID:=$e.project.propertyID
		: ($s.type="Scenario")
			$r.title:=$e.name
			$r.detail:=$e.property.name
			$r.propertyID:=$e.propertyID
		: ($s.type="Quotation")
			$r.title:=$e.scenario.name+", version "+String($e.version)
			$r.detail:=$e.property.name
			$r.propertyID:=$e.propertyID
		: ($s.type="Project")
			$r.title:=$e.name
			$r.detail:="Managed by "+$e.manager.name
			$r.propertyID:=$e.propertyID
		: ($s.type="Document")
			$r.title:=$e.title
			$r.detail:=$e.property.name
			$r.propertyID:=$e.propertyID
		: ($s.type="Survey")
			$r.title:=$e.property.name
			$r.detail:=$e.engineer.name+", "+$e.heatingSystem
			$r.propertyID:=$e.propertyID
		: ($s.type="Assessment")
			$r.title:=$e.property.name
			$r.detail:="Band "+$e.band+", "+$f.num($e.intensity)+" kWh/m²"
			$r.propertyID:=$e.propertyID
	End case
	If ($r.ref="")
		$r.ref:=$e.number
	End if
	$r.status:=$s.status="" ? "" : $e[$s.status]
	$r.date:=$s.date="" ? "" : $f.iso($e[$s.date])
	$r.amount:=$s.amount="" ? "" : $f.money($e[$s.amount])
	return $r

Function export($rows : Collection; $file : 4D.File) : Object
	var $lines : Collection:=["Type,Reference,Title,Detail,Status,Date,Amount"]
	var $r : Object
	var $k : Text
	var $cells : Collection
	For each ($r; $rows)
		$cells:=[]
		For each ($k; ["type"; "ref"; "title"; "detail"; "status"; "date"; "amount"])
			$cells.push(cs.Fmt.me.csv($r[$k]))
		End for each
		$lines.push($cells.join(","))
	End for each
	$file.parent.create()
	$file.setText($lines.join("\n")+"\n")
	return {success: $file.exists; message: String($rows.length)+" rows saved to "+$file.fullName+"."}
