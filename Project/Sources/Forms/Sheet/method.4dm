// Behaviour lives in cs.Sheet; this method only forwards events.
If (FORM Event.code=On Load)
	Form.ctl:=cs.Sheet.new()
End if
Form.ctl.handle(FORM Event)
