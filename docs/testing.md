# Tests and evidence

Four kinds of evidence, kept apart:

| Kind | How | Result file |
|---|---|---|
| Static check | Forms against the 4D form schema and the form audit of [miyako/skills](https://github.com/miyako/skills) | [form-validation.txt](evidence/form-validation.txt) |
| Compilation | `tools/test.sh`, for Apple silicon and Intel | [compile.json](evidence/compile.json) |
| Automated tests | `tools/test.sh`, headless, new data file, hand-calculated expectations | [test-results.txt](evidence/test-results.txt) |
| In the application | `tools/evidence.sh`, real windows, new data file, live services, screenshots, quit, reopen | [gui-results.txt](evidence/gui-results.txt), [gui-reopen.txt](evidence/gui-reopen.txt), [screenshots](screenshots/) |

Sample PDFs written by the in-application run: [samples](evidence/samples/).

The tests cover energy and finance formulas, input rules, status changes, sample data integrity, duplicate prevention, contractor capacity, stock, invoices and change orders, document totals, versions and page breaks, API answers, preferences, rollback and reset.

## Acceptance by hand, about ten minutes

1. Open the project with a new data file. Expect 14 buildings and nine lines under *Needs a decision*.
2. Press **Guided tour** and use **Do it for me** in all eight steps. In step 6 Échafaudages Rhodaniens is refused and Alpes Accès accepted. In step 7 the project manager is refused and the director accepted.
3. On *Building*, click the walls in the section. Only wall findings remain in the list.
4. On *Scenarios*, choose a draft scenario of another building and tick a measure. Section, waterfall and comparison change.
5. On *Documents*, select a document and press **Save PDF again**. The content is the same.
6. In *Settings*, choose a dark theme. Save the same PDF again: its colours do not change.
7. Quit and open again. Project, order, documents and theme are still there.
