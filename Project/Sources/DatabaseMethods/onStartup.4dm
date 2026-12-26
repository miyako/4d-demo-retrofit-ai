// Creates demonstration data in an empty file only, marks offers past their date, then opens the workspace.
// --user-param=evidence or verify runs the scripted acceptance (tools/evidence.sh).
var $mode : Text
var $n : Real:=Get database parameter(User param value; $mode)
var $r : Object
If (($mode="evidence") || ($mode="verify"))
	Use (Storage)
		Storage.run:=New shared object("mode"; $mode; "prefs"; "/PACKAGE/validation-out/gui/preferences.json"; "exports"; "/PACKAGE/validation-out/gui/exports")
	End use
End if
$r:=cs.Seeder.new().ensure()
If ($r.success)
	cs.QuoteService.me.expire()
	App_Open
Else
	ALERT("The demonstration data could not be created. "+$r.message)
End if
