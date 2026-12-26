#!/usr/bin/env python3
"""Generates Project/Sources/catalog.4DCatalog and docs/data-model.md (deterministic UUIDs)."""
from pathlib import Path
ROOT = Path(__file__).resolve().parent.parent
# I integer, R real, B boolean, D date, A text(255), T long text, O object; ! unique, ^ indexed
TYPES = {"I": 4, "R": 6, "B": 1, "D": 8, "A": 10, "T": 14, "O": 21}
LABEL = {"I": "integer", "R": "real", "B": "boolean", "D": "date", "A": "text", "T": "long text", "O": "object"}
TABLES = {
 "Client": ("Building owners and their contact.", "code:A! name:A^ contactName:A email:A phone:A segment:A city:A"),
 "Staff": ("Engineers and managers of the consultancy, with their approval limit.", "code:A! name:A role:A approvalLimit:R"),
 "Property": ("A building under advice. `hdd` is the yearly heating demand of its climate.", "code:A! name:A^ clientID:I address:A city:A postcode:A country:A latitude:R longitude:R buildingType:A yearBuilt:I floorArea:R storeys:I storeyHeight:R occupants:I hdd:R hddSource:A geoSource:A geocodedAt:A"),
 "Survey": ("One site visit. Completed surveys are never edited; a new visit makes a new survey.", "number:A! propertyID:I engineerID:I status:A^ scheduledOn:D completedOn:D airChange:R heatingSystem:A fuel:A efficiency:R notes:T"),
 "SurveyElement": ("A measured element of the envelope, as found during a survey.", "surveyID:I kind:A label:A area:R uValue:R condition:I remark:A"),
 "Assessment": ("Versioned energy assessment. Result columns are a justified snapshot: an issued assessment must not change when prices or the model do.", "number:A! propertyID:I surveyID:I version:I status:A^ issuedOn:D modelVersion:A hdd:R delivered:R intensity:R co2:R cost:R band:A results:O"),
 "EnergyPrice": ("Versioned reference data: price, carbon and primary factor per fuel from a date.", "fuel:A^ validFrom:D pricePerKWh:R co2PerKWh:R primaryFactor:R source:A"),
 "Measure": ("Library of renovation measures and their physical effect.", "code:A! category:A name:A unit:A effect:A targetValue:R fuel:A lifeYears:I upkeepPct:R phaseSeq:I seq:I description:A"),
 "MeasurePrice": ("Versioned unit prices of measures.", "measureID:I validFrom:D unitCost:R"),
 "MeasureMaterial": ("Bill of materials: junction between measures and materials.", "measureID:I materialID:I qtyPerUnit:R"),
 "Scenario": ("A bundle of measures applied to one assessment, with its financial assumptions.", "number:A! propertyID:I assessmentID:I name:A status:A^ createdOn:D horizonYears:I discountPct:R escalationPct:R grantPct:R"),
 "ScenarioMeasure": ("Junction between scenarios and measures. The unit cost is copied when the measure is added.", "scenarioID:I measureID:I quantity:R unitCost:R seq:I"),
 "Quotation": ("Commercial offer made from a scenario. Totals are frozen at creation.", "number:A! propertyID:I scenarioID:I version:I status:A^ createdOn:D issuedOn:D validUntil:D decidedOn:D worksTotal:R contingencyPct:R feePct:R vatPct:R netTotal:R grossTotal:R"),
 "QuotationLine": ("Priced line of a quotation, assigned to a works phase.", "quotationID:I measureID:I seq:I phaseSeq:I description:A quantity:R unit:A unitCost:R"),
 "Project": ("Works contract created when a quotation is accepted.", "number:A! propertyID:I quotationID:I managerID:I name:A status:A^ startOn:D plannedEnd:D completedOn:D contractValue:R"),
 "Phase": ("Stage of a project, with budget, planned and actual dates.", "projectID:I seq:I name:A trade:A status:A^ plannedStart:D plannedEnd:D actualStart:D actualEnd:D budget:R"),
 "Contractor": ("Firms that carry out the works.", "code:A! name:A^ trade:A city:A contactName:A rating:R insuredUntil:D maxParallel:I"),
 "Commitment": ("Order placed with a contractor for a phase.", "number:A! projectID:I phaseID:I contractorID:I status:A^ amount:R startOn:D endOn:D committedOn:D dedupeKey:A!"),
 "Invoice": ("Contractor invoice against a commitment.", "number:A! commitmentID:I contractorID:I reference:A amount:R receivedOn:D status:A^ approvedOn:D dedupeKey:A!"),
 "ChangeOrder": ("Change to cost, price or programme after contract.", "number:A! projectID:I phaseID:I title:A reason:A status:A^ costImpact:R clientImpact:R daysImpact:I raisedOn:D decidedOn:D decidedByID:I"),
 "Material": ("Stocked materials with their physical properties.", "code:A! name:A unit:A stockQty:R reorderLevel:R unitCost:R conductivity:R embodiedCO2:R"),
 "Reservation": ("Material allocated to a phase: short, reserved, issued or released.", "materialID:I projectID:I phaseID:I quantity:R status:A^"),
 "StockMovement": ("Ledger of every stock change.", "materialID:I projectID:I onDay:D quantity:R reason:A"),
 "MeterReading": ("Metered energy per month, with the degree days of that month.", "propertyID:I period:A^ kWh:R hdd:R source:A dedupeKey:A!"),
 "ClimateMonth": ("Cached Open-Meteo degree days per month.", "propertyID:I period:A^ hdd:R meanTemp:R source:A fetchedAt:A"),
 "BenchmarkBand": ("Cached ADEME count of energy certificates per band and postcode.", "postcode:A^ band:A total:I source:A fetchedAt:A"),
 "IssuedDocument": ("Issued document with the content snapshot needed for an identical reprint.", "number:A! kind:A^ title:A propertyID:I refID:I version:I issuedOn:D snapshot:O"),
 "AuditEntry": ("Who changed which state, and when.", "atTime:A entity:A^ entityID:I action:A fromState:A toState:A detail:A"),
 "Counter": ("Number sequences.", "name:A! current:I"),
 "ApiLog": ("Provenance of every external request.", "service:A^ url:T fetchedAt:A httpStatus:I success:B detail:A"),
 "AppMeta": ("Data file metadata, such as the working date of the demonstration.", "metaKey:A! metaValue:A"),
}
R = """Property.clientID Client client properties
Survey.propertyID Property property surveys
Survey.engineerID Staff engineer surveys
SurveyElement.surveyID Survey survey elements
Assessment.propertyID Property property assessments
Assessment.surveyID Survey survey assessments
MeasurePrice.measureID Measure measure prices
MeasureMaterial.measureID Measure measure materials
MeasureMaterial.materialID Material material measures
Scenario.propertyID Property property scenarios
Scenario.assessmentID Assessment assessment scenarios
ScenarioMeasure.scenarioID Scenario scenario items
ScenarioMeasure.measureID Measure measure scenarioItems
Quotation.propertyID Property property quotations
Quotation.scenarioID Scenario scenario quotations
QuotationLine.quotationID Quotation quotation lines
QuotationLine.measureID Measure measure quotationLines
Project.propertyID Property property projects
Project.quotationID Quotation quotation projects
Project.managerID Staff manager projects
Phase.projectID Project project phases
Commitment.projectID Project project commitments
Commitment.phaseID Phase phase commitments
Commitment.contractorID Contractor contractor commitments
Invoice.commitmentID Commitment commitment invoices
Invoice.contractorID Contractor contractor invoices
ChangeOrder.projectID Project project changes
ChangeOrder.phaseID Phase phase changes
Reservation.materialID Material material reservations
Reservation.projectID Project project reservations
Reservation.phaseID Phase phase reservations
StockMovement.materialID Material material movements
MeterReading.propertyID Property property readings
ClimateMonth.propertyID Property property climate
IssuedDocument.propertyID Property property documents"""
RELATIONS = [(*l.split()[0].split("."), *l.split()[1:]) for l in R.splitlines()]
def u(p, t, f=0): return f"{p}{t:03d}{f:04d}".ljust(32, "0")
names, info, out, idx = list(TABLES), {}, [], []
out.append('<?xml version="1.0" encoding="UTF-8"?>\n<!DOCTYPE base SYSTEM "http://www.4d.com/dtd/2007/base.dtd" >\n<base name="Retrofit" uuid="%s" collation_locale="en-gb">\n\t<schema name="DEFAULT_SCHEMA"/>' % u("E", 9))
def index(t, f, unique, typ):
    ti, fields = info[t]
    idx.append(f'\t<index kind="regular" unique_keys="{str(unique).lower()}" uuid="{u("C",ti,fields[f])}" type="{typ}">\n\t\t<field_ref uuid="{u("F",ti,fields[f])}" name="{f}">\n\t\t\t<table_ref uuid="{u("A",ti)}" name="{t}"/>\n\t\t</field_ref>\n\t</index>')
def parse(t):
    for c in TABLES[t][1].split():
        n, k = c.split(":")
        yield n, k[0], "!" in k, "^" in k
for ti, t in enumerate(names, 1):
    fields = {"ID": 1}
    out.append(f'\t<table name="{t}" uuid="{u("A",ti)}" id="{ti}">\n\t\t<field name="ID" uuid="{u("F",ti,1)}" type="4" unique="true" autosequence="true" not_null="true" id="1"/>')
    for fi, (n, k, uniq, _) in enumerate(parse(t), 2):
        fields[n] = fi
        x = ' unique="true"' if uniq else ""
        if k == "A": x += ' limiting_length="255"'
        x += ' blob_switch_size="2147483647"' if k == "O" else ' never_null="true"'
        out.append(f'\t\t<field name="{n}" uuid="{u("F",ti,fi)}" type="{TYPES[k]}"{x} id="{fi}"/>')
    out.append(f'\t\t<primary_key field_name="ID" field_uuid="{u("F",ti,1)}"/>\n\t</table>')
    info[t] = (ti, fields)
for t in names:
    index(t, "ID", True, 7)
    fks = {r[1] for r in RELATIONS if r[0] == t}
    for n, k, uniq, ix in parse(t):
        if uniq: index(t, n, True, 7)
        elif ix or n in fks: index(t, n, False, 3)
for ri, (m, fk, o, n1, nn) in enumerate(RELATIONS, 1):
    mi, mf = info[m]; oi, _ = info[o]
    out.append(f'\t<relation name_Nto1="{n1}" name_1toN="{nn}" uuid="{u("D",ri)}" auto_load_Nto1="false" auto_load_1toN="false" integrity="reject" state="1">\n\t\t<related_field kind="source">\n\t\t\t<field_ref uuid="{u("F",mi,mf[fk])}" name="{fk}"><table_ref uuid="{u("A",mi)}" name="{m}"/></field_ref>\n\t\t</related_field>\n\t\t<related_field kind="destination">\n\t\t\t<field_ref uuid="{u("F",oi,1)}" name="ID"><table_ref uuid="{u("A",oi)}" name="{o}"/></field_ref>\n\t\t</related_field>\n\t</relation>')
out += idx
out.append('\t<base_extra>\n\t\t<journal_file journal_file_enabled="false"/>\n\t</base_extra>\n</base>')
(ROOT / "Project/Sources/catalog.4DCatalog").write_text("\n".join(out) + "\n")
md = ["# Data model", "", f"{len(names)} tables and {len(RELATIONS)} relations. Generated by `tools/build_catalog.py`, together with `catalog.4DCatalog`; edit the script, not this file.", "",
 "Every table has an auto-incremented integer primary key `ID`. Relations refuse the deletion of a parent that still has children.", "", "```mermaid", "erDiagram"]
md += [f"    {o} ||--o{{ {m} : {nn}" for m, fk, o, n1, nn in RELATIONS] + ["```", ""]
for t in names:
    md += [f"## {t}", "", TABLES[t][0], "", "| Field | Type | Notes |", "|---|---|---|"]
    fk = {r[1]: r[2] for r in RELATIONS if r[0] == t}
    md += [f"| {n} | {LABEL[k]} | {('unique' if uq else '')}{('→ ' + fk[n]) if n in fk else ''} |" for n, k, uq, _ in parse(t)] + [""]
(ROOT / "docs/data-model.md").write_text("\n".join(md))
print(len(names), "tables", len(RELATIONS), "relations")
