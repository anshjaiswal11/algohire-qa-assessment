# Algohire QA Engineer take-home

QA assessment for the Shady Meadows B&B website, the independent Restful-booker API and the supplied PostgreSQL fixture. Live checks used only synthetic records and normal low-volume requests.

## Submission index

| Part | Weight | Artifact and outcome |
|---|---:|---|
| 1. Product understanding | 10 | [Report, p. 1](report/report.pdf) has three user types, four core flows, five ranked risks, assumptions and questions. |
| 2. Exploratory testing | 10 | [Report, p. 2](report/report.pdf) and [session logs](evidence/WEB-sessions.json) record three chartered discovery passes. The full 45–60 minute timeboxes remain to be run. |
| 3. Test design | 20 | [35 test cases](test-cases/test-cases.csv) cover 5 UI, 5 UX, 12 functional, 7 negative and edge, 3 integration and 3 non-functional cases. Eight have automation rationale. |
| 4. API testing | 20 | [31-request Postman collection](api/collection.json) and [blank environment](api/environment.example.json). Seven-request lifecycle passed 27 assertions. Four documentation differences and the website replay are described on pp. 3–4. |
| 5. SQL verification | 15 | [SQL queries](sql/queries.sql), [fixture](sql/fixture.sql), [hosted PostgreSQL run](https://dbfiddle.uk/BD1cnRDc) and [captured results](evidence/SQL-results.json). Four required queries, 18 audit rules, two API analogues and an overlap report. |
| 6. Issue reports | 15 | [Report, pp. 7–10](report/report.pdf) describes 12 evidence-backed issues. [Evidence index](evidence/README.md) links the corresponding records. |
| 7. Test strategy | 5 | [Report, pp. 11–12](report/report.pdf) covers the test pyramid, suites, release checklist, shared resets, three measures and five improvements. |
| Communication | 5 | The report, evidence index and [walkthrough](walkthrough/qa-walkthrough.mp4) show how to reproduce the findings. |
| Automation bonus | +5 | [Three Playwright smoke cases](automation/README.md) passed. [Execution output](evidence/AUTOMATION-smoke.txt). |

## Test environment

- Website and website API on [automationintesting.online](https://automationintesting.online/), Restful-booker standalone on [Heroku](https://restful-booker.herokuapp.com/apidoc/index.html), and PostgreSQL 17.11 on db<>fiddle.
- HP Victus 15-fb0xxx, Windows 11 Home (10.0.26300), Chromium 151.0.7922.34, at 1440 × 900 and 390 × 844 mobile emulation. Node.js v22.23.2 and Newman 6.2.3 ran API checks.
- Findings were captured 4 December 2026 IST. Run JSON records carry exact UTC timestamps. The SQL fixture uses 2026-03-01 00:00 as the business clock. The walkthrough is a fresh run.

## Reproduce in order

1. Import the [collection](api/collection.json) and [blank environment](api/environment.example.json) into Postman. Keep the base URL unchanged. Enter `rb_username` and `rb_password` as local values from the official CreateToken documentation and select the environment.
2. Run **01 Chained booking lifecycle** in collection order. View the assertion panel. The token and booking ID are runtime variables, and the final GET verifies the same ID is gone.
3. Run **02 Contract and data probes** separately. Keep the runner going through failures so cleanup requests execute. Contract failures reproduce the findings. On a partial run, recover a synthetic ID from the response and verify its fixture identity before cleanup.
4. Reproduce the website comparison using the [recorded browser request](evidence/WEB-API-replay.json). Sign in with the published demo account. In DevTools Network, capture POST /ui-api/room. Replay it with a unique room number and custom synthetic description in an authorized admin session. Verify persisted properties and remove only the rooms you created.
5. Open the [PostgreSQL run](https://dbfiddle.uk/BD1cnRDc) and select **run**, or load the fixture and queries in order on a fresh PostgreSQL database. Locate A01 for room 101.
6. Use the [automation README](automation/README.md) for the bonus smoke checks.

## Walkthrough

[Walkthrough MP4, 1:12](walkthrough/qa-walkthrough.mp4) · [Narration and review notes](walkthrough/README.md)

The video shows a fresh seven-request Newman run and a rerun of DATA-01 in PostgreSQL. Narration is synthesized. The recording is available in this repo. The assessment also requests a viewable Google Drive or Loom URL, which is pending.

## Before submitting

Complete and log the three required exploration timeboxes. Rehearse the API lifecycle and overlap query, then replace or re-record the walkthrough if needed in your own voice. Add the Drive or Loom view link above, confirm the public repository and video both open in a private window, and supply both links in the assessment form. The form asks for the resume as its only upload.

## AI assistance

Codex helped design cases, run browser/API/SQL checks, organize evidence and draft documentation.
Reported results were checked against live responses, rendered UI, executed PostgreSQL output and a Newman run.
The walkthrough uses synthesized narration. The candidate should rerun and verify the work before submission.
