#!/usr/bin/env python3
"""Authors every form as JSON: the main window, the entry sheet and the print forms.
On screen, object name prefixes carry the theme role (see cs.Theme)."""
import json
from pathlib import Path
ROOT = Path(__file__).resolve().parent.parent / "Project/Sources/Forms"
FONT = "Avenir Next"
P = {}

def add(name, **o):
    assert name not in P, name
    P[name] = o
def text(name, x, y, w, h, s, size=12, bold=False, align="left"):
    o = dict(type="text", left=x, top=y, width=w, height=h, text=s, fontFamily=FONT, fontSize=size, textAlign=align)
    if bold: o["fontWeight"] = "bold"
    add(name, **o)
def value(name, x, y, w, h, src, size=12, bold=False, multi=False, align="left"):
    o = dict(type="input", left=x, top=y, width=w, height=h, dataSource=src, dataSourceTypeHint="text", enterable=False, focusable=False,
             borderStyle="none", fill="transparent", hideFocusRing=True, fontFamily=FONT, fontSize=size, textAlign=align, multiline="yes" if multi else "no")
    if multi: o.update(wordwrap="normal", scrollbarVertical="automatic")
    if bold: o["fontWeight"] = "bold"
    add(name, **o)
def field(name, x, y, w, src, hint="text", placeholder=None, h=22, multi=False, fmt=None):
    o = dict(type="input", left=x, top=y, width=w, height=h, dataSource=src, dataSourceTypeHint=hint, fontFamily=FONT, fontSize=12, multiline="yes" if multi else "no", events=["onDataChange"])
    if placeholder: o["placeholder"] = placeholder
    if hint == "date": o["dateFormat"] = "iso8601 blankIfNull"
    if fmt: o["numberFormat"] = fmt
    if multi: o["wordwrap"] = "normal"
    add(name, **o)
def rect(name, x, y, w, h, r=6):
    add(name, type="rectangle", left=x, top=y, width=w, height=h, borderRadius=r, stroke="#CCCCCC", fill="#FFFFFF")
def button(name, x, y, w, label, **kw):
    add(name, type="button", left=x, top=y, width=w, height=26, text=label, events=["onClick"], fontFamily=FONT, fontSize=12, **kw)
def drop(name, x, y, w, src=None):
    add(name, type="dropdown", left=x, top=y, width=w, height=24, dataSource=src or f"Form.{name}", dataSourceTypeHint="object", events=["onDataChange"], fontFamily=FONT, fontSize=12)
def pic(name, x, y, w, h, tip=None):
    o = dict(type="input", left=x, top=y, width=w, height=h, dataSource="Form." + name, dataSourceTypeHint="picture", pictureFormat="truncatedTopLeft", enterable=False, focusable=False,
             borderStyle="none", fill="transparent", hideFocusRing=True, events=["onClick", "onDoubleClick"], scrollbarHorizontal="hidden", scrollbarVertical="hidden")
    if tip: o["tooltip"] = tip
    add(name, **o)
RIGHT = {"Area m²", "U-value", "Quantity", "Unit cost", "Cost", "Amount", "Budget", "Ordered", "Price", "In stock", "Reserved", "Free", "Days", "Gap", "Saved a year", "Limit", "Life", "kWh/m²"}
def listbox(name, x, y, w, h, cols, edit=(), check=None, events=True):
    """cols: (title, key, width). Rows are plain objects in Form.<name>_rows, the selection in Form.<name>_item."""
    columns = []
    for i, (title, key, width) in enumerate(cols):
        c = dict(name=f"{name}_c{i}", dataSource=f"This.{key}", width=width, minWidth=24, truncateMode="withEllipsis", enterable=key in edit or key == check, verticalAlign="middle", horizontalPadding=5, header=dict(name=f"{name}_h{i}", text=title, horizontalPadding=5))
        if key == check: c["dataSourceTypeHint"] = "boolean"; c["controlType"] = "checkbox"; c["controlTitle"] = ""
        if title in RIGHT:
            c["textAlign"] = "right"; c["header"]["textAlign"] = "right"
        else: c["header"]["textAlign"] = "left"
        if key in edit: c["dataSourceTypeHint"] = "number"
        columns.append(c)
    assert sum(c[2] for c in cols) <= w - 14, (name, sum(c[2] for c in cols), w)
    add(name, type="listbox", left=x, top=y, width=w, height=h, listboxType="collection", dataSource=f"Form.{name}_rows", currentItemSource=f"Form.{name}_item", columns=columns,
        selectionMode="single", rowHeight="24px", headerHeight="22px", resizingMode="legacy", scrollbarHorizontal="hidden", scrollbarVertical="automatic", borderStyle="none", fontFamily=FONT, fontSize=12,
        horizontalLineStroke="transparent", verticalLineStroke="transparent", events=["onSelectionChange", "onDoubleClick", "onClick", "onDataChange"])

def write(name, pages, w, h, title, method, kind="screen"):
    d = ROOT / name
    d.mkdir(parents=True, exist_ok=True)
    f = {"$4d": {"version": "1", "kind": "form"}, "windowSizingX": "fixed", "windowSizingY": "fixed", "width": w, "height": h, "rightMargin": 0, "bottomMargin": 0,
         "destination": "detailScreen", "windowTitle": title, "method": "method.4dm", "events": ["onLoad", "onUnload", "onTimer", "onClick", "onDoubleClick", "onSelectionChange", "onDataChange"], "menuBar": "Menu Bar #1", "pages": [{"objects": p} for p in pages]}
    if name != "Workspace": del f["menuBar"]
    (d / "method.4dm").write_text(method)
    (d / "form.4DForm").write_text(json.dumps(f, indent="\t", ensure_ascii=False) + "\n")

def controller(cls):
    return f"// Behaviour lives in cs.{cls}; this method only forwards events.\nIf (FORM Event.code=On Load)\n\tForm.ctl:=cs.{cls}.new()\nEnd if\nForm.ctl.handle(FORM Event)\n"

# ------------------------------------------------------------------ Workspace
W, H = 1360, 850
pages = []
def page():
    global P
    P = {}
    pages.append(P)

page()  # 0: shell on every page
rect("bg_main", 0, 0, W, H, 0)
rect("bar_top", 0, 0, W, 54, 0)
text("s_brand", 20, 8, 140, 26, "Retrofit", 21, True)
value("s_sub", 21, 33, 170, 16, "Form.asOf", 10)
pic("navPic", 196, 0, 1150, 54)
value("a_crumb", 20, 62, 700, 16, "Form.crumb", 11, True)
value("t_title", 20, 78, 900, 28, "Form.title", 20, True)
drop("dd_property", 1010, 74, 210)
button("btnTour", 1230, 73, 110, "Guided tour")
rect("card_status", 20, H - 72, 1320, 62)
value("t_tourTitle", 34, H - 66, 900, 18, "Form.tourTitle", 13, True)
value("m_tourText", 34, H - 47, 930, 34, "Form.tourText", 11, multi=True)
button("btnTourDo", 984, H - 54, 110, "Do it for me")
button("btnTourBack", 1098, H - 54, 70, "Back")
button("btnTourNext", 1172, H - 54, 70, "Next")
button("btnTourEnd", 1246, H - 54, 82, "End tour")
for i in range(10):
    add(f"sc_{i + 1}", type="button", left=-90, top=i * 30, width=20, height=20, text="", shortcutAccel=True, shortcutKey=str((i + 1) % 10), events=["onClick"])
add("sc_find", type="button", left=-90, top=330, width=20, height=20, text="", shortcutAccel=True, shortcutKey="f", events=["onClick"])

page()  # 1: the street
value("m_streetSum", 20, 112, 690, 18, "Form.streetSummary", 12)
field("in_filter", 720, 110, 210, "Form.filter", placeholder="Name, town or client, then Tab")
drop("dd_band", 938, 109, 120)
drop("dd_order", 1064, 109, 140)
button("btnNewBuilding", 1214, 108, 126, "New building…")
rect("card_street", 20, 140, 1320, 300)
pic("streetPic", 25, 145, 1310, 290, "Click a building to select it, double-click to open it")
rect("card_exc", 20, 450, 790, 318)
text("t_excT", 34, 458, 400, 20, "Needs a decision", 14, True)
value("m_excN", 460, 461, 336, 16, "Form.excNote", 11, align="right")
listbox("lb_exc", 26, 482, 778, 280, [("What", "kind", 130), ("Detail", "what", 398), ("Building", "site", 230)])
rect("card_plaque", 820, 450, 520, 318)
value("t_pName", 836, 460, 488, 24, "Form.plaque.name", 17, True)
value("m_pAddr", 836, 485, 488, 32, "Form.plaque.address", 11, multi=True)
pic("plaquePic", 830, 520, 500, 104)
value("a_pStage", 836, 632, 488, 18, "Form.plaque.stage", 13, True)
value("t_pText", 836, 654, 488, 66, "Form.plaque.text", 12, multi=True)
button("btnOpen", 836, 730, 150, "Open building")
button("btnContinue", 992, 730, 190, "Go to the next step")

page()  # 2: building
rect("card_section", 20, 112, 660, 446)
pic("sectionPic", 25, 117, 650, 436, "Click a part of the building to see its survey findings")
rect("card_surveys", 690, 112, 650, 178)
text("t_survT", 704, 119, 200, 18, "Surveys", 13, True)
listbox("lb_surveys", 696, 140, 316, 144, [("Number", "number", 100), ("Status", "status", 80), ("Visit", "date", 116)])
text("t_asmT", 1026, 119, 200, 18, "Assessments", 13, True)
listbox("lb_asm", 1018, 140, 316, 144, [("Number", "number", 112), ("Band", "band", 48), ("kWh/m²", "intensity", 62), ("Status", "status", 78)])
rect("card_elements", 690, 300, 650, 214)
value("t_elT", 704, 307, 620, 18, "Form.elementsTitle", 13, True)
listbox("lb_elements", 696, 328, 638, 180, [("Element", "label", 160), ("Area m²", "area", 66), ("U-value", "u", 60), ("Condition", "condition", 108), ("Remark", "remark", 226)])
button("btnSurvey", 690, 524, 124, "New survey…")
button("btnRecord", 818, 524, 124, "Findings…")
button("btnAssess", 946, 524, 132, "Issue assessment")
button("btnDossier", 1082, 524, 110, "Dossier PDF")
button("btnClimate", 1196, 524, 70, "Climate")
button("btnNeighbours", 1268, 524, 72, "Nearby")
rect("card_ladder", 20, 568, 660, 200)
value("t_ladder", 34, 575, 630, 18, "Form.ladderTitle", 13, True)
pic("ladderPic", 30, 594, 640, 104)
value("m_facts", 34, 702, 630, 60, "Form.facts", 11, multi=True)
rect("card_near", 690, 568, 650, 200)
value("t_nearT", 704, 575, 622, 18, "Form.nearTitle", 13, True)
pic("nearPic", 700, 596, 630, 146)
value("m_near", 704, 745, 622, 16, "Form.nearNote", 10)

page()  # 3: scenarios
rect("card_scn", 20, 112, 320, 214)
text("t_scnT", 34, 119, 200, 18, "Scenarios", 13, True)
listbox("lb_scn", 26, 140, 308, 146, [("Name", "name", 160), ("Bands", "bands", 54), ("Status", "status", 74)])
button("btnScnNew", 26, 292, 100, "New…")
button("btnScnCopy", 130, 292, 100, "Duplicate")
rect("card_assume", 20, 336, 320, 160)
text("t_asT", 34, 343, 200, 18, "Assumptions", 13, True)
for i, (n, lab) in enumerate([("grantPct", "Grant, % of investment"), ("discountPct", "Discount rate, %"), ("escalationPct", "Energy price growth, %"), ("horizonYears", "Horizon, years")]):
    text(f"m_as{i}", 34, 368 + i * 24, 180, 18, lab, 11)
    field(f"in_as{i}", 226, 365 + i * 24, 98, f"Form.assume.{n}", "number")
button("btnAssume", 226, 463, 98, "Apply")
rect("card_quo", 20, 506, 320, 262)
text("t_quoT", 34, 513, 200, 18, "Quotations", 13, True)
listbox("lb_quo", 26, 534, 308, 166, [("Number", "number", 116), ("Amount", "net", 88), ("Status", "status", 84)])
button("btnQuote", 26, 706, 100, "Draft quote")
button("btnIssueQ", 130, 706, 100, "Issue + PDF")
button("btnAccept", 26, 736, 100, "Accept")
button("btnDecline", 130, 736, 100, "Decline")
button("btnProposal", 234, 706, 98, "PDF again")
rect("card_meas", 350, 112, 488, 384)
value("t_measT", 364, 119, 460, 18, "Form.measuresTitle", 13, True)
listbox("lb_meas", 356, 140, 476, 318, [("", "on", 26), ("Measure", "name", 192), ("Quantity", "quantity", 66), ("Unit", "unit", 38), ("Unit cost", "unitCost", 62), ("Cost", "cost", 76)], edit=("quantity",), check="on")
value("a_warn", 364, 462, 460, 30, "Form.warning", 11, multi=True)
rect("card_scnSec", 848, 112, 492, 384)
pic("scnPic", 853, 117, 482, 326)
value("t_scnRes", 864, 446, 464, 46, "Form.scenarioText", 12, multi=True)
rect("card_wfall", 350, 506, 488, 262)
text("t_wfT", 364, 513, 460, 18, "Energy a year, measure by measure (MWh)", 13, True)
pic("wfPic", 355, 534, 478, 230)
rect("card_cmp", 848, 506, 492, 262)
text("t_cmpT", 864, 513, 460, 18, "Compare scenarios (click a row)", 13, True)
pic("cmpPic", 853, 536, 482, 228)

page()  # 4: works
rect("card_gantt", 20, 112, 1320, 278)
pic("ganttPic", 25, 117, 1310, 268, "Click a phase to select it")
rect("card_phases", 20, 400, 560, 368)
value("t_phT", 34, 407, 530, 18, "Form.phasesTitle", 13, True)
listbox("lb_phases", 26, 430, 548, 268, [("Phase", "name", 172), ("Status", "status", 78), ("Planned", "when", 130), ("Budget", "budget", 76), ("Ordered", "ordered", 76)])
button("btnPhStart", 26, 704, 120, "Start phase")
button("btnPhDone", 150, 704, 120, "Complete phase")
button("btnPrjCancel", 454, 704, 120, "Cancel project")
value("m_phNote", 34, 736, 530, 28, "Form.phaseNote", 11, multi=True)
rect("card_orders", 590, 400, 430, 368)
text("t_ordT", 604, 407, 300, 18, "Contractor orders", 13, True)
listbox("lb_orders", 596, 430, 418, 268, [("Contractor", "firm", 170), ("Phase", "phase", 88), ("Amount", "amount", 70), ("Status", "status", 72)])
button("btnCommit", 596, 704, 130, "Place order…")
button("btnOrdCancel", 730, 704, 110, "Cancel order")
button("btnOrdPDF", 844, 704, 110, "Order PDF")
rect("card_mat", 1030, 400, 310, 368)
text("t_matT", 1044, 407, 280, 18, "Material for this project", 13, True)
listbox("lb_res", 1036, 430, 298, 268, [("Material", "name", 136), ("Quantity", "quantity", 70), ("Status", "status", 76)])
button("btnToStock", 1036, 704, 150, "Go to stock")

page()  # 5: cost control
rect("card_cost", 20, 112, 900, 330)
value("t_costT", 34, 119, 700, 18, "Form.costTitle", 13, True)
pic("costPic", 25, 140, 890, 298)
rect("card_costTxt", 930, 112, 410, 330)
value("t_costHead", 946, 122, 380, 26, "Form.costHead", 18, True)
value("m_costSub", 946, 150, 380, 34, "Form.costSub", 11, multi=True)
value("t_costTxt", 946, 188, 380, 246, "Form.costText", 12, multi=True)
rect("card_chg", 20, 452, 660, 316)
text("t_chgT", 34, 459, 300, 18, "Change orders", 13, True)
listbox("lb_chg", 26, 482, 648, 240, [("Number", "number", 100), ("Change", "title", 190), ("Phase", "phase", 116), ("Cost", "cost", 66), ("Price", "client", 66), ("Days", "days", 36), ("Status", "status", 54)])
button("btnChgNew", 26, 730, 130, "Raise change…")
drop("dd_approver", 330, 731, 164)
button("btnChgOK", 500, 730, 84, "Approve")
button("btnChgNo", 588, 730, 84, "Reject")
rect("card_inv", 690, 452, 650, 316)
text("t_invT", 704, 459, 300, 18, "Contractor invoices", 13, True)
listbox("lb_inv", 696, 482, 638, 240, [("Reference", "reference", 118), ("Contractor", "firm", 180), ("Order", "order", 104), ("Amount", "amount", 78), ("Received", "received", 74), ("Status", "status", 64)])
button("btnInvNew", 696, 730, 130, "Record invoice…")
button("btnInvOK", 1160, 730, 84, "Approve")
button("btnInvNo", 1248, 730, 84, "Dispute")

page()  # 6: performance
rect("card_perf", 20, 112, 900, 380)
value("t_perfT", 34, 119, 860, 18, "Form.perfTitle", 13, True)
pic("perfPic", 25, 142, 890, 344)
rect("card_verdict", 930, 112, 410, 380)
value("t_verdict", 946, 122, 380, 26, "Form.verdict.head", 18, True)
value("m_verdictSub", 946, 150, 380, 34, "Form.verdict.sub", 11, multi=True)
value("t_verdictTxt", 946, 190, 380, 250, "Form.verdict.text", 12, multi=True)
button("btnVerify", 946, 456, 190, "Verification report PDF")
rect("card_done", 20, 502, 1320, 266)
text("t_doneT", 34, 509, 500, 18, "Renovated buildings, projection against meters", 13, True)
listbox("lb_done", 26, 532, 1308, 230, [("Building", "name", 230), ("Scenario", "scenario", 220), ("Completed", "completed", 110), ("Bands", "bands", 80), ("Months", "months", 70), ("Projected", "expected", 130), ("Metered", "actual", 130), ("Gap", "gap", 90), ("Verdict", "verdict", 220)])

page()  # 7: resources
rect("card_firms", 20, 112, 660, 330)
text("t_firmT", 34, 119, 300, 18, "Contractors", 13, True)
button("btnFirmNew", 26, 407, 150, "New contractor…")
button("btnFirmEdit", 180, 407, 150, "Edit contractor…")
button("btnClientNew", 524, 407, 150, "New client…")
listbox("lb_firms", 26, 142, 648, 258, [("Firm", "name", 196), ("Trade", "trade", 114), ("Rating", "rating", 50), ("Insured until", "insured", 96), ("Crews", "crews", 50), ("Live orders", "live", 124)])
rect("card_stock", 690, 112, 650, 330)
text("t_stockT", 704, 119, 300, 18, "Material stock", 13, True)
listbox("lb_stock", 696, 142, 638, 258, [("Material", "name", 212), ("Unit", "unit", 38), ("In stock", "stock", 66), ("Reserved", "reserved", 66), ("Free", "free", 66), ("Short", "short", 60), ("State", "state", 110)])
text("m_recv", 704, 411, 130, 18, "Delivered quantity", 11)
field("in_receive", 830, 408, 90, "Form.receiveQty", "number")
button("btnReceive", 928, 407, 130, "Book delivery")
rect("card_lib", 20, 452, 1320, 316)
text("t_libT", 34, 459, 500, 18, "Measure library and unit prices", 13, True)
listbox("lb_lib", 26, 482, 1308, 280, [("Code", "code", 100), ("Measure", "name", 200), ("Category", "category", 90), ("Unit", "unit", 50), ("Effect", "effect", 220), ("Life", "life", 60), ("Price", "price", 90), ("Price since", "since", 100), ("Description", "description", 370)])

page()  # 8: documents
rect("card_docs", 20, 112, 1320, 656)
text("t_docT", 34, 121, 700, 18, "Issued documents. Each keeps its content, so a reprint is identical.", 13, True)
listbox("lb_docs", 26, 146, 1308, 584, [("Number", "number", 130), ("Kind", "kind", 150), ("Title", "title", 380), ("Building", "site", 250), ("Version", "version", 70), ("Issued", "issued", 300)])
button("btnReprint", 26, 735, 140, "Save PDF again")
button("btnFolder", 170, 735, 160, "Show PDF folder")

page()  # 9: search
rect("card_crit", 20, 112, 1320, 82)
field("in_q", 34, 122, 380, "Form.q.text", placeholder="Name, number, address, firm, measure…")
drop("dd_qType", 424, 121, 150)
drop("dd_qStatus", 582, 121, 150)
button("btnSearch", 1226, 120, 100, "Search", defaultButton=True)
button("btnClear", 1120, 120, 100, "Clear")
text("m_qFrom", 34, 164, 40, 16, "From", 11)
field("in_from", 74, 160, 100, "Form.q.from", "date")
text("m_qTo", 184, 164, 24, 16, "to", 11)
field("in_to", 206, 160, 100, "Form.q.to", "date")
text("m_qMin", 324, 164, 90, 16, "Amount from €", 11)
field("in_min", 412, 160, 80, "Form.q.min", "number")
text("m_qMax", 502, 164, 24, 16, "to", 11)
field("in_max", 526, 160, 80, "Form.q.max", "number")
drop("dd_saved", 760, 159, 170)
drop("dd_recent", 938, 159, 170)
button("btnSave", 1120, 158, 100, "Save search")
button("btnCSV", 1226, 158, 100, "Export CSV")
rect("card_facets", 20, 204, 230, 564)
text("t_facT", 34, 212, 200, 18, "Found in", 13, True)
listbox("lb_facets", 26, 234, 218, 528, [("Type", "type", 140), ("Count", "count", 60)])
rect("card_results", 260, 204, 1080, 564)
value("t_resT", 274, 212, 800, 18, "Form.resultTitle", 13, True)
listbox("lb_results", 266, 234, 1068, 528, [("Type", "type", 100), ("Reference", "ref", 120), ("Title", "title", 300), ("Detail", "detail", 260), ("Status", "status", 90), ("Date", "date", 88), ("Amount", "amount", 90)])

page()  # 10: settings
rect("card_look", 20, 112, 430, 330)
text("t_lookT", 34, 121, 300, 18, "Appearance and start", 13, True)
for i, (n, lab) in enumerate([("theme", "Theme"), ("appearance", "Light or dark"), ("accent", "Accent colour"), ("density", "Row height"), ("landing", "Open on")]):
    text(f"m_{n}", 34, 156 + i * 34, 130, 18, lab, 12)
    drop(f"dd_{n}", 170, 152 + i * 34, 250)
add("chkLabels", type="checkbox", left=170, top=324, width=260, height=22, text="Show names on the street", dataSource="Form.showLabels", dataSourceTypeHint="boolean", events=["onClick"], fontFamily=FONT)
value("m_prefPath", 34, 356, 400, 78, "Form.prefPath", 10, multi=True)
rect("card_data", 20, 452, 430, 316)
text("t_dataT", 34, 461, 300, 18, "Data file", 13, True)
value("m_dataTxt", 34, 486, 400, 170, "Form.dataText", 12, multi=True)
add("chkClock", type="checkbox", left=34, top=666, width=390, height=22, text="Work with the computer's date instead of the demonstration date", dataSource="Form.systemClock", dataSourceTypeHint="boolean", events=["onClick"], fontFamily=FONT)
button("btnReset", 34, 730, 210, "Reset demonstration data…")
rect("card_api", 460, 112, 880, 330)
text("t_apiT", 474, 121, 500, 18, "External requests", 13, True)
listbox("lb_api", 466, 146, 868, 290, [("When (UTC)", "when", 140), ("Service", "service", 90), ("Status", "status", 60), ("Address", "url", 370), ("Problem", "detail", 184)])
rect("card_audit", 460, 452, 880, 316)
text("t_audT", 474, 461, 500, 18, "Latest changes", 13, True)
listbox("lb_audit", 466, 486, 868, 276, [("When", "when", 140), ("Record", "entity", 110), ("From", "from", 90), ("To", "to", 90), ("Detail", "detail", 414)])
write("Workspace", pages, W, H, "Retrofit", controller("Workspace"))

# ------------------------------------------------------------------ Sheet: one entry dialog, described by cs.Sheet
pages = []
page()
rect("bg_main", 0, 0, 620, 560, 0)
page()
value("t_head", 24, 18, 572, 26, "Form.head", 18, True)
value("m_help", 24, 46, 572, 34, "Form.help", 11, multi=True)
for i in range(7):
    y = 90 + i * 32
    value(f"t_l{i}", 24, y + 3, 170, 18, f"Form.l{i}", 12)
    field(f"in_t{i}", 200, y, 396, f"Form.t{i}")
    field(f"in_n{i}", 200, y, 130, f"Form.n{i}", "number")
    field(f"in_d{i}", 200, y, 130, f"Form.d{i}", "date")
    drop(f"dd_p{i}", 200, y - 1, 396, f"Form.p{i}")
listbox("lb_el", 24, 292, 572, 190, [("Element", "label", 190), ("Area m²", "area", 90), ("U-value", "uValue", 90), ("Condition 1–5", "condition", 100)], edit=("area", "uValue", "condition"))
listbox("lb_hits", 24, 322, 572, 160, [("Address found", "label", 540)])
button("btnFind", 200, 288, 200, "Find address on the map")
value("a_msg", 24, 488, 572, 32, "Form.message", 12, multi=True)
button("btnCancel", 380, 524, 104, "Cancel", shortcutKey="[Esc]")
button("btnOK", 492, 524, 104, "Save")
button("btnAlso", 24, 524, 170, "Save and complete")
write("Sheet", pages, 620, 560, "", controller("Sheet"))

# ------------------------------------------------------------------ print forms, A4, 523 pt wide
PW = 523
INK, MUTED, ACCENT, LINE, ALT, NAVY = "#1C2737", "#66686B", "#B5532F", "#D5D0C5", "#F5F2EB", "#1E2F47"
def ptext(x, y, w, h, key=None, lit=None, size=9, color=INK, bold=False, align="left", multi=False):
    o = {"type": "input" if key else "text", "left": x, "top": y, "width": w, "height": h, "fontFamily": FONT, "fontSize": size, "stroke": color, "textAlign": align}
    if key:
        o.update(dataSource="Form." + key, dataSourceTypeHint="text", enterable=False, borderStyle="none", fill="transparent", multiline="yes" if multi else "no", hideFocusRing=True)
        if multi: o["wordwrap"] = "normal"
    else: o["text"] = lit
    if bold: o["fontWeight"] = "bold"
    return o
def prect(x, y, w, h, fill, stroke="transparent"):
    return {"type": "rectangle", "left": x, "top": y, "width": w, "height": h, "fill": fill, "stroke": stroke}
def ppic(h):
    return {"pic": {"type": "input", "left": 0, "top": 4, "width": PW, "height": h, "dataSource": "Form.pic", "dataSourceTypeHint": "picture", "pictureFormat": "proportionalCenter", "enterable": False, "borderStyle": "none", "fill": "transparent"}}
def pform(name, height, objects):
    d = ROOT / name
    d.mkdir(parents=True, exist_ok=True)
    (d / "form.4DForm").write_text(json.dumps({"$4d": {"version": "1", "kind": "form"}, "windowSizingX": "fixed", "windowSizingY": "fixed", "rightMargin": 0, "bottomMargin": 0, "destination": "detailPrinter",
        "width": PW, "height": height, "markerHeader": 0, "markerBody": height, "pages": [{"objects": {}}, {"objects": objects}]}, indent="\t", ensure_ascii=False) + "\n")
pform("Doc_First", 118, {"band": prect(0, 0, PW, 64, NAVY), "edge": prect(0, 64, PW, 3, ACCENT), "brand": ptext(14, 10, 240, 24, lit="Retrofit", size=17, color="#FFFFFF", bold=True),
    "tag": ptext(14, 36, 300, 14, lit="Building renovation and energy consultancy", size=8, color="#D9DEE6"),
    "number": ptext(229, 13, 280, 16, key="number", size=10, color="#FFFFFF", bold=True, align="right"), "issued": ptext(309, 31, 200, 14, key="issued", size=8, color="#D9DEE6", align="right"),
    "title": ptext(0, 74, 360, 24, key="title", size=17, bold=True), "subtitle": ptext(0, 99, 360, 14, key="subtitle", size=9, color=MUTED), "party": ptext(363, 78, 160, 34, key="party", size=9, color=INK, align="right", multi=True)})
pform("Doc_Next", 34, {"title": ptext(0, 6, 240, 14, key="title", size=9, bold=True), "number": ptext(243, 6, 280, 14, key="number", size=8, color=MUTED, align="right"), "rule": prect(0, 24, PW, 1, ACCENT)})
pform("Doc_Foot", 28, {"rule": prect(0, 6, PW, 1, LINE), "left": ptext(0, 11, 420, 13, key="left", size=7, color=MUTED), "right": ptext(423, 11, 100, 13, key="right", size=7, color=MUTED, align="right")})
pform("Doc_H", 32, {"t": ptext(0, 11, PW, 18, key="text", size=12, color=ACCENT, bold=True)})
for n, h in (("Doc_P2", 28), ("Doc_P4", 52)):
    pform(n, h, {"t": ptext(0, 2, PW, h - 2, key="text", size=9, multi=True)})
k = {}
for i in range(4):
    x = i * 132
    k[f"b{i}"] = prect(x, 6, 127, 48, ALT); k[f"e{i}"] = prect(x, 6, 2, 48, ACCENT)
    k[f"l{i}"] = ptext(x + 9, 11, 114, 12, key=f"l{i}", size=8, color=MUTED); k[f"v{i}"] = ptext(x + 9, 26, 114, 22, key=f"v{i}", size=14, bold=True)
pform("Doc_KPI", 62, k)
pform("Doc_Pic", 236, ppic(228))
pform("Doc_Chart", 172, ppic(164))
pform("Doc_KV", 17, {"l": ptext(0, 2, 150, 13, key="label", color=MUTED), "v": ptext(154, 2, 369, 13, key="value")})
COLS = [(0, 158, "left"), (160, 112, "left"), (274, 52, "right"), (328, 56, "right"), (386, 66, "right"), (454, 69, "right")]
def cols(bold, y):
    return {f"c{i}": ptext(x + (4 if a == "left" else 0), y, w - 4, 13, key=f"c{i}", size=8, bold=bold, align=a, color=MUTED if bold == "h" else INK) for i, (x, w, a) in enumerate(COLS)}
pform("Doc_Head", 21, {"bg": prect(0, 2, PW, 17, ALT), **cols("h", 5)})
pform("Doc_Row", 17, {"line": prect(0, 16, PW, 1, LINE), **cols(False, 2)})
pform("Doc_Total", 20, {"line": prect(0, 0, PW, 1, INK), **cols(True, 4)})
pform("Doc_Sign", 84, {"a": prect(0, 58, 240, 1, INK), "b": prect(283, 58, 240, 1, INK), "al": ptext(0, 62, 240, 14, key="left", size=8, color=MUTED), "bl": ptext(283, 62, 240, 14, key="right", size=8, color=MUTED)})
pform("Doc_Space", 760, {"s": prect(0, 0, 1, 760, "transparent")})
print(len(list(ROOT.glob("*/form.4DForm"))), "forms")
