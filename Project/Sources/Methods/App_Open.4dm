//%attributes = {}
// Opens the main window, or brings it back. Also the menu item File > Open Retrofit.
var $w : Integer
If ((Storage.main#Null) && (Window kind(Storage.main.window)#0))
	BRING TO FRONT(Window process(Storage.main.window))
Else
	SET MENU BAR(1)
	$w:=Open form window("Workspace"; Plain form window; Horizontally centered; Vertically centered)
	Use (Storage)
		Storage.main:=New shared object("window"; $w)
	End use
	DIALOG("Workspace"; {}; *)
	If (Storage.run#Null)
		CALL FORM($w; Formula(SET TIMER(60)))
	End if
End if
