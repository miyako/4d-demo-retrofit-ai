// Lays a document snapshot out on A4 with the Doc_* print forms and writes a PDF.
Class constructor()

Function spec($b : Object) : Object
	var $map : Object:={break: {form: ""; height: 0}; h: {form: "Doc_H"; height: 32}; p2: {form: "Doc_P2"; height: 28}; p4: {form: "Doc_P4"; height: 52}; kpi: {form: "Doc_KPI"; height: 62}; pic: {form: "Doc_Pic"; height: 236}; chart: {form: "Doc_Chart"; height: 172}; kv: {form: "Doc_KV"; height: 17}; head: {form: "Doc_Head"; height: 21}; row: {form: "Doc_Row"; height: 17}; total: {form: "Doc_Total"; height: 20}; sign: {form: "Doc_Sign"; height: 84}}
	return $map[$b.t]

Function data($b : Object) : Object
	var $d : Object:={}
	var $i : Integer
	Case of
		: ($b.cols#Null)
			For ($i; 0; 5)
				$d["c"+String($i)]:=$b.cols[$i]
			End for
		: ($b.items#Null)
			For ($i; 0; 3)
				$d["l"+String($i)]:=$b.items[$i].label
				$d["v"+String($i)]:=$b.items[$i].value
			End for
		: ($b.svg#Null)
			$d.pic:=cs.Drawing.new({}).picture($b.svg)
		Else
			$d:=OB Copy($b)
	End case
	return $d

// Splits blocks into pages. Headings stay with what follows; table heads repeat.
Function paginate($blocks : Collection; $first : Integer; $next : Integer) : Collection
	var $pages : Collection:=[]
	var $page : Collection:=[]
	var $b; $head; $after : Object
	var $i; $used; $need; $room : Integer
	$room:=$first
	For ($i; 0; $blocks.length-1)
		$b:=$blocks[$i]
		$need:=This.spec($b).height
		If (($b.t="h") && ($i<($blocks.length-1)))
			$after:=$blocks[($i+1)]
			$need+=This.spec($after).height+($after.t="head" ? 34 : 0)
		End if
		If ((($b.t="break") || (($used+$need)>$room)) && ($page.length>0))
			$pages.push($page)
			$page:=[]
			$used:=0
			$room:=$next
			If (($head#Null) && (($b.t="row") || ($b.t="total")))
				$page.push($head)
				$used:=This.spec($head).height
			End if
		End if
		If ($b.t="head")
			$head:=$b
		End if
		If ($b.t#"break")
			$page.push($b)
		End if
		$used+=This.spec($b).height
	End for
	If ($page.length>0)
		$pages.push($page)
	End if
	return $pages

Function render($doc : 4D.Entity; $file : 4D.File) : Object
	var $snap; $b; $head : Object
	var $pages : Collection
	var $n; $used; $printed; $room : Integer
	$snap:=$doc.snapshot
	Try
		$file.parent.create()
		If ($file.exists)
			$file.delete()
		End if
		$pages:=This.paginate($snap.blocks; 618; 702)
		SET PRINT OPTION(Paper option; "A4")
		SET PRINT OPTION(Orientation option; 1)
		SET PRINT OPTION(Destination option; 3; $file.platformPath)
		OPEN PRINTING JOB
		If (OK=0)
			return {success: False; message: "The print job could not start."}
		End if
		$head:={title: $snap.title; subtitle: $snap.subtitle; party: $snap.party; number: $doc.number+($snap.reference=Null ? "" : ("  /  "+$snap.reference)); issued: "Issued "+cs.Fmt.me.day($doc.issuedOn)+", document version "+String($doc.version)}
		For ($n; 0; $pages.length-1)
			$room:=$n=0 ? 618 : 702
			$printed:=Print form($n=0 ? "Doc_First" : "Doc_Next"; $head; Form detail)
			$used:=0
			For each ($b; $pages[$n])
				$printed:=Print form(This.spec($b).form; This.data($b); Form detail)
				$used+=This.spec($b).height
			End for each
			If ($used<$room)
				$printed:=Print form("Doc_Space"; {}; 0; $room-$used)
			End if
			$printed:=Print form("Doc_Foot"; {left: "Retrofit, building renovation and energy consultancy. Fictional demonstration data."; right: "Page "+String($n+1)+" of "+String($pages.length)}; Form detail)
			If ($n<($pages.length-1))
				PAGE BREAK(>)
			End if
		End for
		CLOSE PRINTING JOB
	Catch
		return {success: False; message: cs.Db.me.why()}
	End try
	return {success: $file.exists; file: $file; pages: $pages.length; message: $file.exists ? ("Saved as “"+$file.fullName+"”.") : "No file was written."}
