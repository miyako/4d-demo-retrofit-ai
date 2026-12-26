// Investment appraisal. Pure calculation.
singleton Class constructor()

// Net present value of $annual (growing by $growthPct) over $years, less $investment.
Function npv($investment : Real; $annual : Real; $upkeep : Real; $growthPct : Real; $discountPct : Real; $years : Integer) : Real
	var $i : Integer
	var $sum : Real:=-$investment
	For ($i; 1; $years)
		$sum+=(($annual*((1+($growthPct/100))^($i-1)))-$upkeep)/((1+($discountPct/100))^$i)
	End for
	return $sum

// Years until savings repay the investment, 99 when they never do within 60 years.
Function payback($investment : Real; $annual : Real; $upkeep : Real; $growthPct : Real) : Real
	var $i : Integer
	var $left; $gain : Real
	If ($investment<=0)
		return 0
	End if
	$left:=$investment
	For ($i; 1; 60)
		$gain:=($annual*((1+($growthPct/100))^($i-1)))-$upkeep
		If (($gain>0) && ($gain>=$left))
			return ($i-1)+($left/$gain)
		End if
		$left-=$gain
	End for
	return 99

// Internal rate of return in percent, by bisection. −99 when the money is not recovered.
Function irr($investment : Real; $annual : Real; $upkeep : Real; $growthPct : Real; $years : Integer) : Real
	var $low; $high; $mid : Real
	var $i : Integer
	$low:=-50
	$high:=100
	If (($investment<=0) || (This.npv($investment; $annual; $upkeep; $growthPct; $low; $years)<0))
		return -99
	End if
	For ($i; 1; 60)
		$mid:=($low+$high)/2
		If (This.npv($investment; $annual; $upkeep; $growthPct; $mid; $years)>0)
			$low:=$mid
		Else
			$high:=$mid
		End if
	End for
	return $mid
