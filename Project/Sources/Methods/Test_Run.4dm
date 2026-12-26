//%attributes = {"invisible":true}
// Headless entry point of the automated tests, see tools/test.sh.
ON ERR CALL("Test_Error"; ek global)
var $suite : cs.TestSuite
var $lines : Collection
var $l : Text
var $bad : Integer
Use (Storage)
	Storage.run:=New shared object("mode"; "test"; "prefs"; "/PACKAGE/validation-out/tests/preferences.json"; "exports"; "/PACKAGE/validation-out/tests/exports")
End use
Folder(Storage.run.exports).create()
var $r : Object:=cs.Seeder.new().ensure()
$suite:=cs.TestSuite.new()
$suite.group:="start"
$suite.ok("fresh data file is seeded"; $r.success && $r.seeded; String($r.message))
$lines:=$suite.run()
For each ($l; $lines)
	$bad+=Position("FAIL"; $l)=1 ? 1 : 0
End for each
$lines.push("TOTAL "+String($lines.length)+" failed "+String($bad))
File("/PACKAGE/validation-out/tests/results.txt").setText($lines.join("\n")+"\n")
QUIT 4D
