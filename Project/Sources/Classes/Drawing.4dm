// Every drawing of the application, as SVG. Element ids drive selection and drill-down.
property c : Object
property f : cs.Fmt

Class constructor($colors : Object)
	This.c:=$colors
	This.f:=cs.Fmt.me

// Fixed ink for printed documents, independent of the screen theme.
Function ink() : Object
	return {text: "#1C2737"; muted: "#66686B"; line: "#D5D0C5"; card: "#FFFFFF"; alt: "#F5F2EB"; accent: "#B5532F"; good: "#21805F"; warn: "#B97708"; bad: "#B3392B"; ground: "#D9D0BE"; sky: "#F3F4F0"; bar: "#1E2F47"; bg: "#FFFFFF"; band: {A: "#1F8A67"; B: "#5BA35B"; C: "#9BB547"; D: "#E3BC3C"; E: "#E59434"; F: "#D9662F"; G: "#B9362F"}}

Function picture($svg : Text) : Picture
	var $pic : Picture
	var $blob : Blob
	TEXT TO BLOB($svg; $blob; UTF8 text without length)
	BLOB TO PICTURE($blob; $pic; ".svg")
	return $pic

// ------------------------------------------------------------- primitives
Function open($w : Real; $h : Real) : Text
	return "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\""+This.f.n($w)+"\" height=\""+This.f.n($h)+"\" viewBox=\"0 0 "+This.f.n($w)+" "+This.f.n($h)+"\" font-family=\"Avenir Next, Helvetica Neue, Arial\">"

Function rect($x : Real; $y : Real; $w : Real; $h : Real; $fill : Text; $extra : Text) : Text
	return "<rect x=\""+This.f.n($x)+"\" y=\""+This.f.n($y)+"\" width=\""+This.f.n($w<0 ? 0 : $w)+"\" height=\""+This.f.n($h<0 ? 0 : $h)+"\" fill=\""+$fill+"\" "+$extra+"/>"

Function hot($x : Real; $y : Real; $w : Real; $h : Real; $id : Text) : Text
	return This.rect($x; $y; $w; $h; "#808080"; "fill-opacity=\"0.01\" id=\""+$id+"\"")

Function line($x1 : Real; $y1 : Real; $x2 : Real; $y2 : Real; $color : Text; $width : Real; $extra : Text) : Text
	return "<line x1=\""+This.f.n($x1)+"\" y1=\""+This.f.n($y1)+"\" x2=\""+This.f.n($x2)+"\" y2=\""+This.f.n($y2)+"\" stroke=\""+$color+"\" stroke-width=\""+This.f.n($width)+"\" "+$extra+"/>"

Function poly($points : Collection; $fill : Text; $extra : Text) : Text
	var $d : Text
	var $p : Collection
	For each ($p; $points)
		$d+=($d="" ? "M" : " L")+This.f.n($p[0])+" "+This.f.n($p[1])
	End for each
	return "<path d=\""+$d+" Z\" fill=\""+$fill+"\" "+$extra+"/>"

// $style: any of "bold", "middle", "end"
Function label($x : Real; $y : Real; $text : Text; $size : Real; $fill : Text; $style : Text) : Text
	var $extra : Text
	If (Position("bold"; $style)>0)
		$extra+=" font-weight=\"bold\""
	End if
	If (Position("middle"; $style)>0)
		$extra+=" text-anchor=\"middle\""
	End if
	If (Position("end"; $style)>0)
		$extra+=" text-anchor=\"end\""
	End if
	return "<text x=\""+This.f.n($x)+"\" y=\""+This.f.n($y)+"\" font-size=\""+This.f.n($size)+"\" fill=\""+$fill+"\""+$extra+">"+This.f.xml($text)+"</text>"

Function bandColor($band : Text) : Text
	return This.c.band[$band]=Null ? This.c.muted : This.c.band[$band]

Function chip($x : Real; $y : Real; $band : Text; $size : Real) : Text
	return This.rect($x; $y; $size; $size; This.bandColor($band); "rx=\"3\"")+This.label($x+($size/2); $y+($size*0.74); $band; $size*0.68; "#FFFFFF"; "bold middle")

Function wrap($text : Text; $max : Integer) : Collection
	var $out : Collection:=[]
	var $line; $word : Text
	For each ($word; Split string($text; " "))
		If (($line#"") && ((Length($line)+Length($word)+1)>$max))
			$out.push($line)
			$line:=$word
		Else
			$line:=($line="" ? "" : ($line+" "))+$word
		End if
	End for each
	$out.push($line)
	return $out

Function mix($a : Text; $b : Text; $t : Real) : Text
	var $digits : Text:="0123456789ABCDEF"
	var $out : Text:="#"
	var $i; $va; $vb; $v : Integer
	For ($i; 0; 2)
		$va:=((Position($a[[(($i*2)+2)]]; $digits)-1)*16)+(Position($a[[(($i*2)+3)]]; $digits)-1)
		$vb:=((Position($b[[(($i*2)+2)]]; $digits)-1)*16)+(Position($b[[(($i*2)+3)]]; $digits)-1)
		$v:=Round($va+(($vb-$va)*$t); 0)
		$out+=$digits[[($v\16)+1]]+$digits[[($v%16)+1]]
	End for
	return $out

// Thermal scale: teal keeps heat, amber leaks, red loses it. 0…1.
Function heat($t : Real) : Text
	$t:=$t<0 ? 0 : ($t>1 ? 1 : $t)
	If ($t<0.5)
		return This.mix("#2F8F8B"; "#E9B44C"; $t*2)
	End if
	return This.mix("#E9B44C"; "#C23B2C"; ($t-0.5)*2)

// How bad a U-value (or air change rate) is for its kind of element, 0…1.
Function severity($kind : Text; $u : Real) : Real
	var $limits : Object:={wall: 1.7; window: 4; roof: 1.5; floor: 1.2; air: 1.1}
	var $t : Real:=$u/$limits[$kind]
	return $t>1 ? 1 : $t

// ------------------------------------------------------------- the street
// $rows: {ID; name; storeys; floorArea; yearBuilt; type; band; site: Boolean}
Function street($rows : Collection; $selected : Integer; $w : Integer; $h : Integer; $names : Boolean) : Text
	var $s; $wall; $glass; $t : Text
	var $o : Object
	var $n; $i; $j; $k; $cols : Integer
	var $slot; $ground; $bw; $bh; $x; $y; $storey; $foot; $max; $cw; $top : Real
	$s:=This.open($w; $h)+This.rect(0; 0; $w; $h; This.c.sky; "rx=\"8\"")
	$ground:=$h-($names ? 58 : 26)
	$n:=$rows.length
	If ($n=0)
		return $s+This.label($w/2; $h/2; "No building matches this filter."; 14; This.c.muted; "middle")+"</svg>"
	End if
	$slot:=$w/($n<8 ? 8 : $n)
	For each ($o; $rows)
		$foot:=Square root($o.floorArea/$o.storeys)
		$max:=$foot>$max ? $foot : $max
	End for each
	// survey staff: one tick per storey
	$storey:=($ground-44)/7.4
	For ($i; 1; 7)
		$s+=This.line(0; $ground-($i*$storey); $w; $ground-($i*$storey); This.c.line; 0.6; "stroke-dasharray=\"1 7\"")
	End for
	For ($i; 0; $n-1)
		$o:=$rows[$i]
		$foot:=Square root($o.floorArea/$o.storeys)
		$bw:=$slot*(0.4+(0.48*$foot/$max))
		$bh:=$o.storeys*$storey*($o.type="Market hall" ? 1.9 : 1)
		$x:=($i*$slot)+(($slot-$bw)/2)
		$top:=$ground-$bh
		$wall:=This.bandColor($o.band)
		$glass:=This.mix($wall; "#FFFFFF"; 0.62)
		If ($o.ID=$selected)
			$s+=This.rect(($i*$slot)+2; 6; $slot-4; $h-12; This.c.card; "rx=\"6\" stroke=\""+This.c.accent+"\" stroke-width=\"2\"")
		End if
		// roof
		Case of
			: (($o.type="House") || ($o.type="Hotel"))
				$s+=This.poly([[$x-4; $top]; [$x+($bw*0.18); $top-($storey*0.62)]; [$x+($bw*0.82); $top-($storey*0.62)]; [$x+$bw+4; $top]]; This.mix($wall; "#1C2737"; 0.45); "")
				$s+=This.rect($x+($bw*0.68); $top-($storey*0.85); $bw*0.08; $storey*0.4; This.mix($wall; "#1C2737"; 0.6); "")
			: ($o.type="Market hall")
				$s+=This.poly([[$x-5; $top]; [$x+($bw/2); $top-($storey*0.8)]; [$x+$bw+5; $top]]; This.mix($wall; "#1C2737"; 0.45); "")
			: (($o.type="Offices") && ($o.yearBuilt<1950))
				// saw-tooth roof of former workshops
				For ($k; 0; 2)
					$s+=This.poly([[$x+($k*$bw/3); $top]; [$x+($k*$bw/3); $top-($storey*0.45)]; [$x+(($k+1)*$bw/3); $top]]; This.mix($wall; "#1C2737"; 0.45); "")
				End for
			Else
				$s+=This.rect($x-2; $top-4; $bw+4; 5; This.mix($wall; "#1C2737"; 0.45); "")
				$s+=This.rect($x+($bw*0.6); $top-12; $bw*0.2; 9; This.mix($wall; "#1C2737"; 0.3); "")
		End case
		$s+=This.rect($x; $top; $bw; $bh; $wall; $o.band="?" ? ("fill-opacity=\"0.35\" stroke=\""+This.c.muted+"\" stroke-dasharray=\"4 3\"") : "")
		// windows, one row per storey
		$cols:=Int($bw/15)
		$cols:=$cols<2 ? 2 : $cols
		$cw:=$bw/$cols
		For ($j; 0; $o.storeys-1)
			$y:=$ground-(($j+1)*$bh/$o.storeys)
			For ($k; 0; $cols-1)
				If (($j=0) && ($k=($cols\2)))
					$s+=This.rect($x+($k*$cw)+($cw*0.22); $y+($storey*0.3); $cw*0.56; ($bh/$o.storeys)-($storey*0.3); This.mix($wall; "#1C2737"; 0.6); "")
				Else
					$s+=This.rect($x+($k*$cw)+($cw*0.26); $y+($storey*0.24); $cw*0.48; ($bh/$o.storeys)*0.46; $glass; "")
				End if
			End for
		End for
		// scaffolding while works are on site
		If ($o.site)
			For ($k; 0; 3)
				$s+=This.line($x-6+($k*($bw+12)/3); $top-10; $x-6+($k*($bw+12)/3); $ground; This.c.text; 1.4; "")
			End for
			For ($j; 0; $o.storeys)
				$s+=This.line($x-6; $ground-($j*$bh/$o.storeys)-6; $x+$bw+6; $ground-($j*$bh/$o.storeys)-6; This.c.text; 1.1; "")
			End for
		End if
		$s+=This.chip(($i*$slot)+($slot/2)-9; 14; $o.band; 18)
		If ($names)
			$j:=0
			For each ($t; This.wrap($o.name; $slot>105 ? 18 : 14).slice(0; 2))
				$s+=This.label(($i*$slot)+($slot/2); $ground+20+($j*13); $t; 10.5; $o.ID=$selected ? This.c.accent : This.c.text; "middle"+($o.ID=$selected ? " bold" : ""))
				$j+=1
			End for each
		End if
		$s+=This.hot($i*$slot; 0; $slot; $h; "prop-"+String($o.ID))
	End for
	$s+=This.line(0; $ground+1; $w; $ground+1; This.c.text; 2.4; "")
	return $s+"</svg>"

// ------------------------------------------------------------- thermal section
// Cut through the building. $r is a result of EnergyModel.compute; $was (optional) the result before works.
Function section($r : Object; $was : Object; $storeys : Integer; $w : Integer; $h : Integer; $picked : Text) : Text
	var $s; $kind; $col : Text
	var $k; $x0; $x1; $top; $base; $mid; $total; $loss; $th; $len; $y; $step : Real
	var $i : Integer
	var $at : Object
	var $tags : Collection
	$k:=$w/620
	If (($h/420)<$k)
		$k:=$h/420
	End if
	$s:=This.open($w; $h)+This.rect(0; 0; $w; $h; This.c.sky; "rx=\"8\"")+"<g transform=\"translate("+This.f.n(($w-(620*$k))/2)+" "+This.f.n(($h-(420*$k))/2)+") scale("+This.f.n($k)+")\">"
	If ($r=Null)
		return $s+This.label(310; 200; "No assessment yet"; 18; This.c.text; "middle bold")+This.label(310; 224; "Finish a survey and issue the assessment to see where heat is lost."; 12; This.c.muted; "middle")+"</g></svg>"
	End if
	$x0:=212
	$x1:=408
	$top:=118
	$base:=318
	$mid:=310
	For each ($kind; ["wall"; "window"; "roof"; "floor"; "air"])
		$total+=($was=Null) ? $r.losses[$kind] : $was.losses[$kind]
	End for each
	// ground
	$s+=This.rect(0; $base+12; 620; 90; This.c.ground; "")+This.line(0; $base+12; 620; $base+12; This.c.text; 1.6; "")
	// rooms
	$s+=This.rect($x0; $top; $x1-$x0; $base-$top; This.c.card; "")
	$step:=($base-$top)/$storeys
	For ($i; 1; $storeys-1)
		$s+=This.line($x0; $base-($i*$step); $x1; $base-($i*$step); This.c.muted; 3; "")
	End for
	$s+=This.poly([[$x0; $top]; [$mid; 62]; [$x1; $top]]; This.c.card; "")
	// roof
	$col:=This.heat(This.severity("roof"; $r.uValues.roof))
	$th:=This.thickness($r.uValues.roof)
	$s+=This.line($x0-14; $top+4; $mid; 58; $col; $th; "stroke-linecap=\"round\"")+This.line($mid; 58; $x1+14; $top+4; $col; $th; "stroke-linecap=\"round\"")
	If ($r.pv>0)
		$s+=This.line($x0+4; $top-16; $mid-26; 60; "#27406B"; 7; "stroke-dasharray=\"15 2\"")
		$s+=This.label($x0+26; $top-36; "Solar "+This.f.num($r.solarUsed/1000)+" MWh used"; 10.5; This.c.text; "end")
	End if
	// walls, then windows in them
	$col:=This.heat(This.severity("wall"; $r.uValues.wall))
	$th:=This.thickness($r.uValues.wall)
	$s+=This.rect($x0-$th; $top; $th; $base-$top; $col; "")+This.rect($x1; $top; $th; $base-$top; $col; "")
	$col:=This.heat(This.severity("window"; $r.uValues.window))
	For ($i; 0; $storeys-1)
		$y:=$base-(($i+1)*$step)+($step*0.22)
		$s+=This.rect($x0-$th; $y; $th; $step*0.48; This.c.card; "")+This.rect($x0-($th/2)-3; $y; 6; $step*0.48; $col; "")
		$s+=This.rect($x1; $y; $th; $step*0.48; This.c.card; "")+This.rect($x1+($th/2)-3; $y; 6; $step*0.48; $col; "")
	End for
	// floor and plant
	$col:=This.heat(This.severity("floor"; $r.uValues.floor))
	$s+=This.rect($x0-$th; $base; ($x1-$x0)+($th*2); This.thickness($r.uValues.floor); $col; "")
	$s+=This.rect($mid-62; $base+34; 124; 36; This.c.card; "rx=\"4\" stroke=\""+This.c.text+"\"")
	$s+=This.label($mid; $base+50; This.plantName($r); 11; This.c.text; "middle bold")+This.label($mid; $base+63; $r.efficiency>1.5 ? ("delivers "+This.f.dec($r.efficiency; 1)+" × its power") : (This.f.dec($r.efficiency*100; 0)+" % efficient"); 9.5; This.c.muted; "middle")
	// centre figure
	$s+=This.rect($mid-52; 142; 104; 98; This.c.card; "rx=\"6\" stroke=\""+This.c.line+"\"")
	$s+=This.label($mid; 176; This.f.num($r.intensity); 30; This.c.text; "middle bold")+This.label($mid; 192; "kWh/m² primary"; 9.5; This.c.muted; "middle")
	$s+=This.chip($mid-14; 204; $r.band; 28)
	// losses: arrow thickness follows the energy lost
	$tags:=[{kind: "roof"; name: "Roof"; x: 438; y: 78; tx: 480; ax: 388; ay: 82; dx: 1}; {kind: "wall"; name: "Walls"; x: 452; y: 172; tx: 494; ax: 0; ay: 0; dx: 1}; {kind: "window"; name: "Windows"; x: 168; y: 226; tx: 126; ax: 0; ay: 0; dx: -1}; {kind: "air"; name: "Air leaks"; x: 168; y: 138; tx: 126; ax: 0; ay: 0; dx: -1}; {kind: "floor"; name: "Ground floor"; x: 452; y: 300; tx: 494; ax: 0; ay: 0; dx: 1}]
	For each ($at; $tags)
		$loss:=$r.losses[$at.kind]
		$th:=2+(34*$loss/$total)
		$len:=34*$at.dx
		$col:=This.heat(This.severity($at.kind; $at.kind="air" ? $r.airChange : $r.uValues[$at.kind]))
		$y:=$at.y
		If ($was#Null)
			// ghost of the loss before works
			$step:=2+(34*$was.losses[$at.kind]/$total)
			$s+=This.poly([[$at.x-$len; $y-($step/2)]; [$at.x; $y-($step/2)]; [$at.x+($len/2.5); $y]; [$at.x; $y+($step/2)]; [$at.x-$len; $y+($step/2)]]; "none"; "stroke=\""+This.c.muted+"\" stroke-dasharray=\"3 3\"")
		End if
		$s+=This.poly([[$at.x-$len; $y-($th/2)]; [$at.x; $y-($th/2)]; [$at.x+($len/2.5); $y]; [$at.x; $y+($th/2)]; [$at.x-$len; $y+($th/2)]]; $col; "fill-opacity=\"0.9\"")
		var $side : Text:=$at.dx=1 ? "" : "end"
		$s+=This.label($at.tx-(20*$at.dx); $y-3; $at.name; 12.5; $picked=$at.kind ? This.c.accent : This.c.text; "bold "+$side)
		$s+=This.label($at.tx-(20*$at.dx); $y+11; ($was=Null ? "" : (This.f.num($was.losses[$at.kind]/1000)+" → "))+This.f.dec($loss/1000; $was=Null ? 1 : 0)+" MWh"; 11; This.c.text; $side)
		$s+=This.label($at.tx-(20*$at.dx); $y+24; $at.kind="air" ? (This.f.dec($r.airChange; 2)+" changes/h") : ("U "+This.f.dec($r.uValues[$at.kind]; 2)); 9.5; This.c.muted; $side)
		$s+=This.hot($at.dx=1 ? ($at.x-34) : 10; $y-22; $at.dx=1 ? 190 : 192; 52; "el-"+$at.kind)
	End for each
	return $s+"</g></svg>"

// Better insulation is drawn thicker.
Function thickness($u : Real) : Real
	var $t : Real:=6+(3.2/($u+0.12))
	return $t>20 ? 20 : $t

Function plantName($r : Object) : Text
	var $n : Object:={gas: "Gas boiler"; oil: "Oil boiler"; electricity: "Electric heating"; district: "District heating"; wood: "Wood boiler"}
	If (($r.fuel="electricity") && ($r.efficiency>1.5))
		return "Heat pump"
	End if
	return $n[$r.fuel]

// ------------------------------------------------------------- energy ladder
Function ladder($r : Object; $after : Object; $w : Integer; $h : Integer) : Text
	var $s; $b : Text
	var $i : Integer
	var $cw; $x : Real
	var $limits : Collection:=cs.EnergyModel.me.energyLimits()
	$s:=This.open($w; $h)
	$cw:=($w-20)/7
	For ($i; 0; 6)
		$b:=cs.EnergyModel.me.bands()[$i]
		$x:=10+($i*$cw)
		$s+=This.rect($x; 30; $cw-3; $h-62; This.bandColor($b); "rx=\"3\"")
		$s+=This.label($x+10; 30+(($h-62)/2)+6; $b; 17; "#FFFFFF"; "bold")
		$s+=This.label($x+$cw-10; 30+(($h-62)/2)+4; $cw<80 ? "" : ($i=0 ? ("< "+String($limits[0])) : ($i=6 ? ("≥ "+String($limits[5])) : (String($limits[($i-1)])+"–"+String($limits[$i])))); 9.5; "#FFFFFF"; "end")
	End for
	If ($r#Null)
		$s+=This.pointer(10+((cs.EnergyModel.me.bands().indexOf($r.band)+0.5)*$cw); 26; False; "Today "+This.f.num($r.intensity)+" kWh, "+This.f.num($r.co2/$r.floorArea)+" kg CO₂e per m²"; This.c.text)
	End if
	If ($after#Null)
		$s+=This.pointer(10+((cs.EnergyModel.me.bands().indexOf($after.band)+0.5)*$cw); $h-28; True; "After works "+This.f.num($after.intensity)+" kWh, "+This.f.num($after.co2/$after.floorArea)+" kg CO₂e per m²"; This.c.accent)
	End if
	return $s+"</svg>"

Function pointer($x : Real; $y : Real; $up : Boolean; $text : Text; $color : Text) : Text
	var $d : Integer:=$up ? 1 : -1
	var $at : Real:=$x<130 ? 130 : $x
	return This.poly([[$x-6; $y+(8*$d)]; [$x+6; $y+(8*$d)]; [$x; $y]]; $color; "")+This.label($at; $y+($up ? 20 : -12); $text; 11; $color; "middle bold")

// ------------------------------------------------------------- charts
Function niceTop($v : Real) : Real
	var $unit; $m : Real
	$unit:=1
	While (($unit*10)<=$v)
		$unit:=$unit*10
	End while
	For each ($m; [1; 1.5; 2; 2.5; 3; 4; 5; 6; 8; 10])
		If (($m*$unit)>=$v)
			return $m*$unit
		End if
	End for each
	return $unit*10

// $steps: {label; value; kind: "total" or "delta"; text; tone; id}. A total restarts from zero.
Function waterfall($steps : Collection; $w : Integer; $h : Integer) : Text
	var $s; $fill; $t : Text
	var $o : Object
	var $run; $max; $from; $to; $plot; $cw; $x; $y; $prev : Real
	var $i; $j : Integer
	$s:=This.open($w; $h)
	If ($steps.length=0)
		return $s+This.label($w/2; $h/2; "Nothing to show yet."; 12; This.c.muted; "middle")+"</svg>"
	End if
	For each ($o; $steps)
		$run:=$o.kind="total" ? $o.value : ($run+$o.value)
		$max:=$run>$max ? $run : $max
	End for each
	$max:=$max<=0 ? 1 : $max
	$plot:=$h-72
	$cw:=($w-12)/$steps.length
	$run:=0
	$s+=This.line(6; 24+$plot; $w-6; 24+$plot; This.c.text; 1.4; "")
	For ($i; 0; $steps.length-1)
		$o:=$steps[$i]
		$from:=$o.kind="total" ? 0 : $run
		$to:=$o.kind="total" ? $o.value : ($run+$o.value)
		$x:=6+($i*$cw)
		$y:=24+$plot-($plot*($from>$to ? $from : $to)/$max)
		Case of
			: ($o.tone="good")
				$fill:=This.c.good
			: ($o.tone="bad")
				$fill:=This.c.bad
			: ($o.tone="warn")
				$fill:=This.c.warn
			: ($o.tone="soft")
				$fill:=This.mix(This.c.accent; This.c.card; 0.45)
			: ($o.tone="ink")
				$fill:=This.c.dark ? "#8296B8" : "#34507A"
			Else
				$fill:=This.c.accent
		End case
		If ($i>0)
			$prev:=24+$plot-($plot*$run/$max)
			$s+=This.line($x-($cw*0.18); $prev; $x+($cw*0.14); $prev; This.c.muted; 1; "stroke-dasharray=\"2 2\"")
		End if
		$s+=This.rect($x+($cw*0.12); $y; $cw*0.7; ($plot*Abs($to-$from)/$max)<1.5 ? 1.5 : ($plot*Abs($to-$from)/$max); $fill; "rx=\"1.5\"")
		$s+=This.label($x+($cw*0.47); $y-6; $o.text; 11; This.c.text; "middle bold")
		$j:=0
		For each ($t; This.wrap($cw<62 ? Replace string($o.label; "-"; "- ") : $o.label; Int($cw/5.6)).slice(0; 4))
			$s+=This.label($x+($cw*0.47); 24+$plot+14+($j*11); $t; $cw<62 ? 9 : 10; This.c.muted; "middle")
			$j+=1
		End for each
		$run:=$to
	End for
	return $s+"</svg>"

// Scenario comparison: one row per scenario, one shared scale per column.
// $rows: {ID; name; band; net; saving; co2; npv; payback}
Function compare($rows : Collection; $selected : Integer; $w : Integer; $h : Integer) : Text
	var $s : Text
	var $cols : Collection
	var $c; $o : Object
	var $x0; $cw; $x; $y; $rh; $max; $v; $len; $zero : Real
	var $i; $j : Integer
	$s:=This.open($w; $h)
	If ($rows.length=0)
		return $s+This.label($w/2; $h/2; "Add a scenario to compare options."; 12; This.c.muted; "middle")+"</svg>"
	End if
	$cols:=[{key: "net"; title: "Net cost"; tone: This.c.accent}; {key: "saving"; title: "Energy saved"; tone: This.c.good}; {key: "co2"; title: "CO₂e a year"; tone: This.c.good}; {key: "npv"; title: "Net value"; tone: "npv"}]
	$x0:=150
	$cw:=($w-$x0-54)/4
	$rh:=($h-30)/($rows.length<3 ? 3 : $rows.length)
	$rh:=$rh>62 ? 62 : $rh
	$s+=This.label($w-46; 16; "Payback"; 10; This.c.muted; "")
	For ($j; 0; 3)
		$c:=$cols[$j]
		$x:=$x0+($j*$cw)
		$s+=This.label($x; 16; $c.title; 10; This.c.muted; "")
		$max:=1
		For each ($o; $rows)
			$max:=Abs($o[$c.key])>$max ? Abs($o[$c.key]) : $max
		End for each
		For ($i; 0; $rows.length-1)
			$o:=$rows[$i]
			$y:=26+($i*$rh)
			$v:=$o[$c.key]
			$len:=($cw-16)*Abs($v)/$max
			$s+=This.rect($x; $y+6; $cw-16; 13; This.c.line; "opacity=\"0.45\"")
			$s+=This.rect($x; $y+6; $len<2 ? 2 : $len; 13; $c.tone="npv" ? ($v>=0 ? This.c.good : This.c.bad) : $c.tone; "")
			$s+=This.label($x; $y+32; $c.key="saving" ? (This.f.dec($v; 0)+" %") : ($c.key="co2" ? (This.f.dec($v/1000; 1)+" t") : This.f.kEuro($v)); 11; This.c.text; "bold")
		End for
	End for
	For ($i; 0; $rows.length-1)
		$o:=$rows[$i]
		$y:=26+($i*$rh)
		If ($o.ID=$selected)
			$s+=This.rect(0; $y; 3; $rh-10; This.c.accent; "")
		End if
		$s+=This.chip(9; $y+6; $o.band; 20)
		$j:=0
		var $t : Text
		For each ($t; This.wrap($o.name; 18).slice(0; 2))
			$s+=This.label(36; $y+15+($j*13); $t; 11.5; This.c.text; $o.ID=$selected ? "bold" : "")
			$j+=1
		End for each
		$s+=This.label($w-46; $y+18; $o.payback>=99 ? "never" : (This.f.dec($o.payback; 0)+" yrs"); 12; This.c.text; "bold")
		$s+=This.hot(0; $y; $w; $rh; "scn-"+String($o.ID))
	End for
	return $s+"</svg>"

// Programme of live projects. $rows: {name; note; phases: [{ID; seq; name; status; from; to; firm; late}]}
Function gantt($rows : Collection; $picked : Integer; $today : Date; $w : Integer; $h : Integer) : Text
	var $s; $fill; $t : Text
	var $r; $p : Object
	var $from; $to; $d : Date
	var $x0; $k; $x; $rh; $y; $pw : Real
	var $i : Integer
	$s:=This.open($w; $h)
	If ($rows.length=0)
		return $s+This.label($w/2; $h/2; "No works yet. Accept a quotation to create a project."; 13; This.c.muted; "middle")+"</svg>"
	End if
	$from:=$today-30
	$to:=$today+60
	For each ($r; $rows)
		For each ($p; $r.phases)
			$from:=$p.from<$from ? $p.from : $from
			$to:=$p.to>$to ? $p.to : $to
		End for each
	End for each
	$from:=Add to date($from; 0; 0; 1-Day of($from))
	$x0:=190
	$k:=($w-$x0-12)/(($to-$from)+4)
	$rh:=($h-34)/($rows.length<3 ? 3 : $rows.length)
	$rh:=$rh>70 ? 70 : $rh
	$d:=$from
	While ($d<=$to)
		$x:=$x0+(($d-$from)*$k)
		$s+=This.line($x; 20; $x; $h; This.c.line; 0.8; "")
		$s+=This.label($x+4; 15; Substring(This.f.monthName(Month of($d)); 1; 3)+(((Month of($d)=1) || ($d=$from)) ? (" "+String(Year of($d))) : ""); 10; This.c.muted; "")
		$d:=Add to date($d; 0; 1; 0)
	End while
	For ($i; 0; $rows.length-1)
		$r:=$rows[$i]
		$y:=28+($i*$rh)
		$s+=This.line(0; $y-2; $w; $y-2; This.c.line; 0.8; "")
		$s+=This.label(6; $y+18; $r.name; 12; This.c.text; $r.picked ? "bold" : "")+This.label(6; $y+33; $r.note; 10; This.c.muted; "")
		For each ($p; $r.phases)
			$x:=$x0+(($p.from-$from)*$k)
			$pw:=(($p.to-$p.from)+1)*$k-2
			$fill:=$p.late ? This.c.bad : ($p.status="completed" ? This.mix(This.c.good; This.c.card; 0.35) : ($p.status="inProgress" ? This.c.accent : This.mix(This.c.muted; This.c.card; 0.35)))
			$s+=This.rect($x; $y+5; $pw; $rh-16; $fill; "rx=\"3\""+($p.ID=$picked ? (" stroke=\""+This.c.text+"\" stroke-width=\"2.4\"") : ""))
			$t:=$p.name
			If (($pw/6)<Length($t))
				$t:=$pw>22 ? String($p.seq) : ""
			End if
			$s+=This.label($x+6; $y+19; $t; 10.5; "#FFFFFF"; "bold")
			If (($p.firm#"") && ($pw>(Length($p.firm)*5.2)))
				$s+=This.label($x+6; $y+32; $p.firm; 9.5; "#FFFFFF"; "")
			End if
			$s+=This.hot($x; $y+5; $pw; $rh-16; "ph-"+String($p.ID))
		End for each
	End for
	$x:=$x0+(($today-$from)*$k)
	$s+=This.line($x; 18; $x; $h; This.c.accent; 1.6; "")+This.rect($x-22; 2; 44; 15; This.c.accent; "rx=\"3\"")+This.label($x; 13; "today"; 10; "#FFFFFF"; "middle bold")
	return $s+"</svg>"

// Metered energy against projection, with the monthly gap below. $series: {period; actual; expected; baseline}
Function monthly($series : Collection; $w : Integer; $h : Integer) : Text
	var $s; $a; $b : Text
	var $o : Object
	var $max; $cw; $x; $y; $plot; $gap; $g0; $gs; $tall : Real
	var $i : Integer
	$s:=This.open($w; $h)
	If ($series.length=0)
		return $s+This.label($w/2; $h/2; "Metered energy appears here from the first full month after completion."; 12; This.c.muted; "middle")+"</svg>"
	End if
	$max:=This.niceTop(($series.max("baseline")>$series.max("actual") ? $series.max("baseline") : $series.max("actual"))/1000)
	$plot:=($h-66)*0.62
	For ($i; 0; 4)
		$y:=36+($plot*$i/4)
		$s+=This.line(46; $y; $w-6; $y; This.c.line; 0.8; "")+This.label(40; $y+4; This.f.dec($max*(4-$i)/4; $max<20 ? 1 : 0); 10; This.c.muted; "end")
	End for
	// gap strip: zero line in the middle, tolerance shaded, scale ±40 %
	$gs:=($h-66)*0.13
	$g0:=36+$plot+46+$gs
	$s+=This.rect(46; $g0-($gs/4); $w-52; $gs/2; This.c.line; "opacity=\"0.5\"")+This.line(46; $g0; $w-6; $g0; This.c.muted; 1; "")
	$s+=This.label(40; $g0+4; "0"; 10; This.c.muted; "end")+This.label(40; $g0-$gs+4; "+40"; 10; This.c.muted; "end")+This.label(40; $g0+$gs+4; "−40"; 10; This.c.muted; "end")
	$s+=This.label(46; $g0-$gs-10; "Gap to projection each month, %. Shaded: tolerance of ± 10 %"; 10; This.c.muted; "")
	$cw:=($w-56)/$series.length
	For ($i; 0; $series.length-1)
		$o:=$series[$i]
		$x:=50+($i*$cw)
		$gap:=$o.expected=0 ? 0 : (100*($o.actual-$o.expected)/$o.expected)
		$y:=36+$plot-($plot*$o.actual/1000/$max)
		$s+=This.rect($x+($cw*0.16); $y; $cw*0.68; 36+$plot-$y; $gap>10 ? This.c.warn : This.c.good; "rx=\"1.5\"")
		$tall:=Abs($gap)>40 ? 40 : Abs($gap)
		$tall:=$gs*$tall/40
		$s+=This.rect($x+($cw*0.16); $gap>0 ? ($g0-$tall) : $g0; $cw*0.68; $tall; $gap>10 ? This.c.warn : This.c.good; "")
		$a+=($i=0 ? "M" : " L")+This.f.n($x+($cw/2))+" "+This.f.n(36+$plot-($plot*$o.expected/1000/$max))
		$b+=($i=0 ? "M" : " L")+This.f.n($x+($cw/2))+" "+This.f.n(36+$plot-($plot*$o.baseline/1000/$max))
		If ((Mod($i; ($series.length\13)+1)=0))
			$s+=This.label($x+($cw/2); $h-6; This.f.periodLabel($o.period); 9.5; This.c.muted; "middle")
		End if
	End for
	$s+="<path d=\""+$b+"\" fill=\"none\" stroke=\""+This.c.bad+"\" stroke-width=\"1.6\" stroke-dasharray=\"5 4\"/>"
	$s+="<path d=\""+$a+"\" fill=\"none\" stroke=\""+This.c.text+"\" stroke-width=\"2.4\"/>"
	$s+=This.label(46; 16; "MWh a month"; 10; This.c.muted; "")
	$s+=This.rect($w-420; 8; 11; 11; This.c.good; "")+This.label($w-404; 17; "Metered"; 10.5; This.c.text; "")
	$s+=This.rect($w-346; 8; 11; 11; This.c.warn; "")+This.label($w-330; 17; "Over 10 % above"; 10.5; This.c.text; "")
	$s+=This.line($w-232; 14; $w-212; 14; This.c.text; 2.4; "")+This.label($w-206; 17; "Projected"; 10.5; This.c.text; "")
	$s+=This.line($w-140; 14; $w-120; 14; This.c.bad; 1.6; "stroke-dasharray=\"5 4\"")+This.label($w-114; 17; "Without the works"; 10.5; This.c.text; "")
	return $s+"</svg>"

// Neighbouring certificates by band. $rows: {band; total}
Function neighbours($rows : Collection; $band : Text; $w : Integer; $h : Integer) : Text
	var $s : Text
	var $o : Object
	var $i : Integer
	var $max; $cw; $x; $bh; $plot; $sum : Real
	$s:=This.open($w; $h)
	If ($rows.length=0)
		return $s+This.label($w/2; ($h/2)-6; "No comparison stored yet."; 12; This.c.muted; "middle")+This.label($w/2; ($h/2)+12; "Press Neighbours to fetch the public ADEME register."; 11; This.c.muted; "middle")+"</svg>"
	End if
	$max:=$rows.max("total")
	$sum:=$rows.sum("total")
	$plot:=$h-50
	$cw:=($w-10)/$rows.length
	For ($i; 0; $rows.length-1)
		$o:=$rows[$i]
		$x:=5+($i*$cw)
		$bh:=$plot*$o.total/$max
		$s+=This.rect($x+3; 26+$plot-$bh; $cw-6; $bh; This.bandColor($o.band); "rx=\"2\""+($o.band=$band ? "" : " opacity=\"0.55\""))
		$s+=This.label($x+($cw/2); 21+$plot-$bh; This.f.dec(100*$o.total/$sum; 0)+" %"; 10; This.c.text; "middle"+($o.band=$band ? " bold" : ""))
		$s+=This.label($x+($cw/2); $h-8; $o.band+($o.band=$band ? " ◂ here" : ""); 11.5; This.c.text; "middle"+($o.band=$band ? " bold" : ""))
	End for
	return $s+"</svg>"

// Top navigation. $items: names; $page is 1-based.
Function tabs($items : Collection; $page : Integer; $w : Integer; $h : Integer) : Text
	var $s : Text
	var $i : Integer
	var $x; $tw; $sum; $gap : Real
	$s:=This.open($w; $h)
	For ($i; 0; $items.length-1)
		$sum+=Length($items[$i])*7.4
	End for
	$gap:=($w-$sum)/$items.length
	For ($i; 0; $items.length-1)
		$tw:=(Length($items[$i])*7.4)+$gap
		If (($i+1)=$page)
			$s+=This.rect($x+4; 14; $tw-8; $h-14; This.c.bg; "rx=\"5\"")+This.rect($x+4; $h-8; $tw-8; 8; This.c.bg; "")
			$s+=This.rect($x+14; 18; $tw-28; 3; This.c.accent; "")
		End if
		$s+=This.label($x+($tw/2); $h-17; $items[$i]; 13.5; (($i+1)=$page) ? This.c.text : "#D9DEE6"; "middle"+((($i+1)=$page) ? " bold" : ""))
		$s+=This.hot($x; 0; $tw; $h; "nav-"+String($i+1))
		$x+=$tw
	End for
	return $s+"</svg>"
