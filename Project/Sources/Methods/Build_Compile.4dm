//%attributes = {"invisible":true}
// Whole-project compilation (tools/test.sh). Writes validation-out/compile.json. --user-param=quick builds Apple silicon only.
var $mode : Text
var $n : Real
var $targets : Collection
var $r : Object
ON ERR CALL("Test_Error"; ek global)
$n:=Get database parameter(User param value; $mode)
$targets:=["arm64_macOS_lib"]
If ($mode#"quick")
	$targets.push("x86_64_generic")
End if
$r:=Compile project({targets: $targets})
Folder("/PACKAGE/validation-out").create()
Folder("/PACKAGE/validation-out").file("compile.json").setText(JSON Stringify($r; *))
LOG EVENT(Into system standard outputs; "compile success="+String($r.success)+" diagnostics="+String($r.errors.length)+"\n")
QUIT 4D
