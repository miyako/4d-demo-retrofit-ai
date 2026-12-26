# Architecture and domain model

## Layers

| Layer | Classes | Knows about |
|---|---|---|
| Forms | `Workspace`, `Sheet`, 15 print forms | nothing; they forward events |
| Presentation | `cs.Workspace`, `cs.Sheet`, `cs.Drawing`, `cs.Theme`, `cs.Tour`, `cs.PdfRenderer` | services, never writes records itself |
| Services | `SurveyService`, `ScenarioService`, `QuoteService`, `ProjectService`, `StockService`, `PerformanceService`, `DocumentService`, `SearchService`, `BuildingService`, `RegistryService` | ORDA |
| Calculation | `EnergyModel`, `FinanceModel` | numbers only |
| Integration | `Http`, `GeoAPI`, `ClimateAPI`, `BenchmarkAPI` | one service each |
| Support | `Db`, `Clock`, `Fmt`, `Prefs`, `Seeder` | |

Every service method that writes returns `{success, message, …}` and runs inside `cs.Db.atomic()`: one transaction, rolled back completely when any rule fails. `Db.move()` is the only way to change a status; it refuses transitions that are not allowed and writes the audit trail.

## Lifecycles

```mermaid
stateDiagram-v2
    direction LR
    state Survey { planned --> inProgress
        inProgress --> completed }
    state Scenario { draft --> quoted
        quoted --> accepted }
    state Quotation { d: draft
        i: issued
        d --> i
        i --> a: accept
        i --> x: decline / expire
        a: accepted
        x: closed }
    state Project { p: planned
        p --> onSite
        onSite --> c: last phase done
        c: completed }
```

## Rules worth knowing

| Area | Rule |
|---|---|
| Assessment | One current assessment per building. A new one supersedes the old; history stays. Same survey and climate give no duplicate. |
| Scenario | One measure per element. Plant is sized after the envelope. Quoted scenarios are frozen; duplicate to vary. |
| Quotation | Prices are copied at creation. Accepting twice creates one project. Accepting closes rival offers and reserves material. |
| Contractor | Trade must match, insurance must cover the last day, simultaneous orders cannot exceed the number of crews. |
| Phase | In sequence; needs an order and all its material; closes only without an open change. |
| Change order | Approver's limit applies. Approval moves budget, contract and later phases together, and rechecks contractors. |
| Invoice | Unique per firm and reference; approved invoices never exceed the order. |
| Performance | Projection scaled by the degree days of each month; a gap above 10 % is an exception. |
| Document | Content is stored as a snapshot. Unchanged content returns the same document; changed content a new version. |

## Energy model DD-1.2

Heat demand = (Σ area × U + 0.34 × air changes × volume) × 0.024 × degree days × 0.75. The factor 0.75 allows for sun and people. Hot water adds 22 kWh/m², lighting, fans, pumps and lifts 14 kWh/m². Fuel use divides by plant efficiency. Half of the solar output is used on site, covering at most 40 % of electricity. The band is the worse of primary energy and carbon, with the French thresholds. It is a planning estimate, not a regulated certificate.

## Cost position

Contract = quotation + approved changes. Forecast = ordered + unspent phase budgets + undecided changes. Margin = contract − forecast; it includes engineering fee and contingency.

## Data

31 tables, 35 relations: [data-model.md](data-model.md). Demonstration data is made by `cs.Seeder`: fixed random seed, fixed date (15 December 2026), and history replayed through the same services the user works with.
