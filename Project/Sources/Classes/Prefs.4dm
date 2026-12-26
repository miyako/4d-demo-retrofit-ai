// User preferences live in the user's folder, never in the business data.
property file : 4D.File
property current : Object

Class constructor($file : 4D.File)
	Case of
		: ($file#Null)
			This.file:=$file
		: ((Storage.run#Null) && (Storage.run.prefs#Null))
			This.file:=File(Storage.run.prefs)  // evidence runs never touch real preferences
		Else
			This.file:=Folder(fk user preferences folder).folder("Retrofit").file("preferences.json")
	End case
	This.load()

Function defaults() : Object
	return {theme: "drafting"; appearance: "system"; accent: "brick"; density: "comfortable"; landing: 1; streetOrder: "name"; showLabels: True; lastProperty: 0; savedSearches: []; history: []; recent: []; tourSeen: False}

Function load()
	var $stored : Object
	var $k : Text
	This.current:=This.defaults()
	If (This.file.exists)
		Try
			$stored:=JSON Parse(This.file.getText(); Is object)
			For each ($k; $stored)
				If (This.current[$k]#Null)
					This.current[$k]:=$stored[$k]
				End if
			End for each
		Catch
			// a damaged file must not stop the application: start from the defaults
			This.current:=This.defaults()
		End try
	End if

Function save()
	This.file.parent.create()
	This.file.setText(JSON Stringify(This.current; *))

Function set($key : Text; $value : Variant)
	This.current[$key]:=$value
	This.save()

// Puts $item first in a list without repeating its label.
Function remember($list : Text; $item : Object; $max : Integer)
	var $kept : Collection:=[$item]
	var $o : Object
	For each ($o; This.current[$list])
		If (($o.label#$item.label) && ($kept.length<$max))
			$kept.push($o)
		End if
	End for each
	This.current[$list]:=$kept
	This.save()
