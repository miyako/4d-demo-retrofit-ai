// All colour tokens of the screen in one place. Printed documents never read this class.
property name : Text
property dark : Boolean
property c : Object

Class constructor($theme : Text; $appearance : Text; $accent : Text)
	This.dark:=$appearance="dark" ? True : ($appearance="light" ? False : (Get Application color scheme="dark"))
	This.c:=This.palette($theme; This.dark)
	This.name:=This.c.name
	This.c.accent:=This.accentColor($accent; This.dark)
	// energy bands keep their meaning in every theme
	This.c.band:={A: "#1F8A67"; B: "#5BA35B"; C: "#9BB547"; D: "#E3BC3C"; E: "#E59434"; F: "#D9662F"; G: "#B9362F"}
	If (This.dark)
		This.c.band:={A: "#2FA37C"; B: "#66B56B"; C: "#A9C25A"; D: "#E0C04C"; E: "#E79A3F"; F: "#DE6E3A"; G: "#C9443B"}
	End if
	This.c.band["?"]:=This.dark ? "#56606F" : "#A9A69C"

Function names() : Collection
	return ["drafting"; "limewash"; "terracotta"]

Function palette($theme : Text; $dark : Boolean) : Object
	Case of
		: ($theme="limewash")
			If ($dark)
				return {name: "Slate"; bg: "#151A19"; bar: "#0D1110"; card: "#1E2524"; line: "#34403E"; text: "#E8EFED"; muted: "#98A9A5"; alt: "#232C2A"; good: "#59C39B"; warn: "#E8B450"; bad: "#EF7B69"; ground: "#2A3432"; sky: "#1A2120"}
			End if
			return {name: "Limewash"; bg: "#EFF2EE"; bar: "#24403B"; card: "#FFFFFF"; line: "#CFD8D1"; text: "#1B2A27"; muted: "#5D706B"; alt: "#F5F8F4"; good: "#1F7F5F"; warn: "#A86F09"; bad: "#B23A2C"; ground: "#CBD3C8"; sky: "#E9F0EF"}
		: ($theme="terracotta")
			If ($dark)
				return {name: "Kiln"; bg: "#1C1512"; bar: "#120D0B"; card: "#281E1A"; line: "#463630"; text: "#F6EAE2"; muted: "#B8A093"; alt: "#2F2420"; good: "#70C493"; warn: "#EFB55C"; bad: "#FA8068"; ground: "#3A2D27"; sky: "#211915"}
			End if
			return {name: "Terracotta"; bg: "#F8EFE7"; bar: "#5B2E20"; card: "#FFFCF8"; line: "#E5D3C5"; text: "#34201A"; muted: "#7D6558"; alt: "#FCF5EE"; good: "#2B7D55"; warn: "#A9690A"; bad: "#AE3527"; ground: "#E0CDBD"; sky: "#F7EADF"}
		Else
			If ($dark)
				return {name: "Blueprint"; bg: "#0F1A2B"; bar: "#09111E"; card: "#17253B"; line: "#2C4060"; text: "#E8EFFA"; muted: "#93A5C2"; alt: "#1C2C45"; good: "#55C7A0"; warn: "#F0BE58"; bad: "#F88272"; ground: "#223452"; sky: "#132136"}
			End if
			return {name: "Drafting paper"; bg: "#F3EFE6"; bar: "#1E2F47"; card: "#FFFDF8"; line: "#DBD3C3"; text: "#1C2737"; muted: "#6A6A66"; alt: "#F8F4EB"; good: "#21805F"; warn: "#A56C08"; bad: "#B3392B"; ground: "#D9D0BE"; sky: "#EEF0EC"}
	End case

Function accentColor($accent : Text; $dark : Boolean) : Text
	Case of
		: ($accent="teal")
			return $dark ? "#45BFC0" : "#14777C"
		: ($accent="amber")
			return $dark ? "#F2B24A" : "#B97708"
		: ($accent="indigo")
			return $dark ? "#93A7F5" : "#3F54A8"
		Else
			return $dark ? "#EE8A62" : "#B5532F"
	End case

Function rgb($hex : Text) : Integer
	var $d : Text:="0123456789ABCDEF"
	var $i; $n : Integer
	For ($i; 2; 7)
		$n:=($n*16)+(Position($hex[[$i]]; $d)-1)
	End for
	return $n

// Object names carry their role: bg_, bar_, card_, t_ text, m_ muted, a_ accent, s_ on the bar, in_ entry, lb_ lists.
Function apply()
	ARRAY TEXT($names; 0)
	var $i : Integer
	var $n; $role : Text
	FORM GET OBJECTS($names; Form all pages)
	For ($i; 1; Size of array($names))
		$n:=$names{$i}
		$role:=Substring($n; 1; Position("_"; $n))
		Case of
			: ($role="bg_")
				OBJECT SET RGB COLORS(*; $n; This.rgb(This.c.bg); This.rgb(This.c.bg))
			: ($role="bar_")
				OBJECT SET RGB COLORS(*; $n; This.rgb(This.c.bar); This.rgb(This.c.bar))
			: ($role="card_")
				OBJECT SET RGB COLORS(*; $n; This.rgb(This.c.line); This.rgb(This.c.card))
			: ($role="t_")
				OBJECT SET RGB COLORS(*; $n; This.rgb(This.c.text); Background color none)
			: ($role="m_")
				OBJECT SET RGB COLORS(*; $n; This.rgb(This.c.muted); Background color none)
			: ($role="a_")
				OBJECT SET RGB COLORS(*; $n; This.rgb(This.c.accent); Background color none)
			: ($role="s_")
				OBJECT SET RGB COLORS(*; $n; This.rgb("#F6F2E9"); Background color none)
			: ($role="in_")
				OBJECT SET RGB COLORS(*; $n; This.rgb(This.c.text); This.rgb(This.c.card))
			: ($role="lb_")
				OBJECT SET RGB COLORS(*; $n; This.rgb(This.c.text); This.rgb(This.c.card); This.rgb(This.c.alt))
		End case
	End for
