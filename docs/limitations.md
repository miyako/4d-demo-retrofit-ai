# Limitations

**Method**
- The energy model is a yearly degree-day estimate. It is not the French 3CL method and gives no regulated certificate. No overheating, thermal bridges or hourly loads.
- The band thresholds apply to homes. For schools, offices or a clinic they are an orientation only.
- Prices, factors, rates and all companies are demonstration values. The grant is a percentage you assume; no scheme is looked up.
- ADEME data covers dwellings only.

**Application**
- One user at a time. There is no sign-in: the person who approves a change is picked from a list, so approval limits are a rule, not a security control.
- Buildings cannot be edited after registration. Clients can be added, not edited. Staff, materials and measures have no entry screen.
- Survey elements cannot be added or removed in the app, only their values changed. Photos and plans are not stored.
- Meter readings have no entry screen or import; they come with the demonstration data.
- One VAT rate per quotation; no client invoicing, no payments.
- The street shows 18 buildings at a time.
- Requests to outside services block the window for up to 20 seconds.
- English only.

**Checked and not checked**
- Developed and run on macOS (Apple silicon) with 4D 21.3. Windows was not tried. The project compiles for Intel and Apple processors; the compiled code itself was not run.
- The in-application run calls the button handlers and checks drawing hit areas by coordinates. It does not press the real mouse or keyboard.
- VoiceOver was not tested. The drawings have no text alternative, though their figures also appear as text or lists.
- In one of the acceptance runs 4D itself crashed at start, inside its embedded browser module (`WebViewerCEF`), which this application does not use. It did not happen again and its cause is unknown.
