//%attributes = {"invisible":true}
// Error handler of the headless entry points: report where it happened and stop, never wait for a user.
var $where : Text:=Error method+":"+String(Error line)+" "+Error formula
LOG EVENT(Into system standard outputs; "ERROR "+$where+" "+JSON Stringify(Last errors)+"\n")
QUIT 4D
