# Retrofit

A renovation and energy consultancy as a native 4D 21.3 desktop application: building surveys, energy assessments, renovation scenarios, quotations, contractors, site phases, change orders, and a check of the promised savings against the meters.

**Site:** <https://miyako.github.io/4d-demo-retrofit-ai/> · **Brochure:** [PDF](site/public/Retrofit-brochure.pdf)

![The portfolio drawn as a street](docs/screenshots/01-street.png)

## Features

- **The street.** Every building drawn to scale and coloured by energy band, above a list of what needs a decision.
- **Thermal section.** The building cut open; arrows show where heat is lost, before and after works.
- **Scenario modeller.** Thirteen measures, calculated one after the other, with cost, payback, present value and comparison.
- **Quotation to contract** in one transaction: project, phases, budgets, material reservations.
- **Contractor orders** checked for trade, free crews, insurance and budget.
- **Change orders** with approval limits that move budget, contract and programme together. Cost waterfall to forecast margin.
- **Projected against metered energy**, corrected for the weather.
- **Five PDF documents**, numbered, versioned and reprintable from a stored snapshot.
- Search with combined criteria, saved searches, history and CSV export.
- Three theme families in light, dark or system appearance; accents, row height, start page.
- Guided tour in eight steps, demonstration data with a confirmed reset.
- Live data from OpenStreetMap, Open-Meteo and the French energy certificate register. No plug-ins, no web server, no paid services.

| | |
|---|---|
| ![Assessment](docs/screenshots/02-building-assessed.png) | ![Scenarios](docs/screenshots/03-scenarios.png) |
| ![Works](docs/screenshots/06-order-refused-then-placed.png) | ![Cost control](docs/screenshots/07-cost-control.png) |
| ![Performance](docs/screenshots/08-performance.png) | ![Blueprint theme](docs/screenshots/21-blueprint-street.png) |

## Install and launch

1. Install 4D 21.3 or later on macOS.
2. Clone this repository and open `Project/Retrofit.4DProject`.
3. Create a data file when asked. Fourteen fictional buildings, dated 15 December 2026, are created at first start.
4. **File ▸ Open Retrofit** (⌘O) brings the window back.

## The main workflow

Press **Guided tour**, then **Do it for me** at each step, or do it by hand:

1. Résidence Les Tilleuls is surveyed but not assessed. Complete the findings and issue the assessment: band D.
2. Compare *Light touch* with *Warm homes*, which reaches band A.
3. Issue the quotation; the investment proposal is written as a PDF. Accept it.
4. Order the scaffolding. The best-rated firm has no free crew and is refused; the second is accepted.
5. Decide a change order at École du Vieux Moulin. It exceeds the project manager's limit, so the director approves it.
6. Ateliers de la Leysse uses 23 % more than projected. Print the verification report.

More in the [user guide](docs/user-guide.md).

## Verify

```bash
tools/test.sh
```

```bash
tools/evidence.sh
```

The first compiles for both processors and runs the automated tests, headless. The second opens the real application on a new data file, works through the tour and all dialogs with live services, takes screenshots, quits, reopens and checks again.

Last run: compiled without errors or warnings; 158 of 158 automated tests; 52 of 52 checks in the application; 7 of 7 after reopening. The in-application run calls the button handlers and does not press the real mouse. One earlier run ended in a crash of 4D at start, described under [limitations](docs/limitations.md). Acceptance steps by hand: [testing](docs/testing.md).

## Documentation

| | |
|---|---|
| [Architecture and domain model](docs/architecture.md) | [Data model](docs/data-model.md) |
| [Design rationale, two concepts](docs/design.md) | [External services](docs/apis.md) |
| [User guide](docs/user-guide.md) | [Limitations](docs/limitations.md) |
| [Tests and evidence](docs/testing.md) | [Sample PDFs](docs/evidence/samples/) |

## Limitations in brief

Single user, no sign-in, tried on macOS only. The energy band is an estimate, not a regulated certificate. Buildings, staff, materials and measures cannot be edited in the app. [Full list](docs/limitations.md).

## Site and brochure

`site/` is an Astro project, published by `.github/workflows/pages.yml`. `tools/brochure.sh` rebuilds the brochure with Google Chrome. The five paper-model pictures were generated through OpenRouter; the application itself does not use them.

## Run statistics

Built autonomously by Claude Code. Figures come from this session's transcript, up to the writing of this section (26 December 2026, 16:04 UTC). Later work (commit, publication, live check, report) is **not** counted, nor is the session that started this one.

| Measure | Value |
|---|---|
| Model | Claude Opus 5.6 |
| Total tokens | ≈ 15.2 million |
| of which uncached input | 126 |
| of which cache write | 658,741 |
| of which cache read | 14,240,686 |
| of which output | 254,985 |
| Model requests | 59 |
| Work time | ≈ 50 minutes (15:14–16:04 UTC, wall clock) |
| OpenRouter | 5 pictures with Gemini Nano Banana 3, $0.26 as reported per picture |

Token counts are the API usage fields, summed once per response.

## Credits

4D conventions, pitfalls, form schema and form checks: [miyako/skills](https://github.com/miyako/skills) (`4d-skills`). Weather data by [Open-Meteo](https://open-meteo.com/) (CC BY 4.0). © [OpenStreetMap](https://www.openstreetmap.org/copyright) contributors (ODbL). Energy certificates: [ADEME](https://data.ademe.fr/) (Licence Ouverte 2.0). All clients, firms, people and buildings are fictional.
