// Central formatting and date helpers. Money is EUR, energy is kWh. Output never depends on the OS locale.
shared singleton Class constructor()

Function iso($d : Date) : Text
	return String(Year of($d); "0000")+"-"+String(Month of($d); "00")+"-"+String(Day of($d); "00")

Function fromIso($t : Text) : Date
	return Add to date(!00-00-00!; Num(Substring($t; 1; 4)); Num(Substring($t; 6; 2)); Num(Substring($t; 9; 2)))

Function monthName($m : Integer) : Text
	var $names : Collection:=["January"; "February"; "March"; "April"; "May"; "June"; "July"; "August"; "September"; "October"; "November"; "December"]
	return $names[($m-1)]

Function day($d : Date) : Text
	If ($d=!00-00-00!)
		return "—"
	End if
	return String(Day of($d))+" "+Substring(This.monthName(Month of($d)); 1; 3)+" "+String(Year of($d))

Function shortDay($d : Date) : Text
	If ($d=!00-00-00!)
		return "—"
	End if
	return String(Day of($d))+" "+Substring(This.monthName(Month of($d)); 1; 3)

// A period is the text "YYYY-MM".
Function period($d : Date) : Text
	return Substring(This.iso($d); 1; 7)

Function periodStart($p : Text) : Date
	return This.fromIso($p+"-01")

Function nextPeriod($p : Text) : Text
	return This.period(Add to date(This.periodStart($p); 0; 1; 0))

Function periodLabel($p : Text) : Text
	return Substring(This.monthName(Num(Substring($p; 6; 2))); 1; 3)+" "+Substring($p; 3; 2)

// Groups thousands with a comma and uses a decimal point.
Function dec($n : Real; $places : Integer) : Text
	var $t; $whole; $out; $frac : Text
	var $k : Integer
	var $scale; $v : Real
	$scale:=10^$places
	$v:=Round(Abs($n)*$scale; 0)
	$whole:=String(Int($v/$scale); "##############0")
	If ($places>0)
		$frac:="."+String($v-(Int($v/$scale)*$scale); "0"*$places)
	End if
	For ($k; Length($whole); 1; -1)
		$out:=$whole[[$k]]+$out
		If ((((Length($whole)-$k)+1)%3)=0) && ($k>1)
			$out:=","+$out
		End if
	End for
	$t:=$out+$frac
	return (($n<0) && ($v>0)) ? ("−"+$t) : $t

Function num($n : Real) : Text
	return This.dec($n; 0)

Function money($n : Real) : Text
	return ($n<-0.5) ? ("−€"+This.dec(Abs($n); 0)) : ("€"+This.dec(Abs($n); 0))

Function cents($n : Real) : Text
	return ($n<0) ? ("−€"+This.dec(Abs($n); 2)) : ("€"+This.dec($n; 2))

Function kEuro($n : Real) : Text
	return ($n<-500) ? ("−€"+This.dec(Abs($n)/1000; 0)+"k") : ("€"+This.dec(Abs($n)/1000; 0)+"k")

Function pct($n : Real) : Text
	return This.dec($n; 1)+" %"

Function energy($kwh : Real) : Text
	If (Abs($kwh)>=1000000)
		return This.dec($kwh/1000000; 2)+" GWh"
	End if
	If (Abs($kwh)>=10000)
		return This.dec($kwh/1000; 1)+" MWh"
	End if
	return This.num($kwh)+" kWh"

Function tonnes($kg : Real) : Text
	return This.dec($kg/1000; 1)+" t"

Function xml($t : Text) : Text
	$t:=Replace string($t; "&"; "&amp;")
	$t:=Replace string($t; "<"; "&lt;")
	$t:=Replace string($t; ">"; "&gt;")
	return Replace string($t; "\""; "&quot;")

// Number for SVG and URLs: always a decimal point.
Function n($r : Real) : Text
	return Replace string(String(Round($r; 4); "&xml"); ","; ".")

// JSON parsing may return ISO dates as Date values rather than text.
Function dayKey($v : Variant) : Text
	If (Value type($v)=Is date)
		return This.iso($v)
	End if
	return Substring(String($v); 1; 10)

Function csv($t : Text) : Text
	return "\""+Replace string($t; "\""; "\"\"")+"\""
