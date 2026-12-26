// Behaviour lives in cs.Workspace; this method only forwards events.
If (FORM Event.code=On Load)
	Form.ctl:=cs.Workspace.new()
End if
Form.ctl.handle(FORM Event)
