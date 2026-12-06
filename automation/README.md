# Website smoke checks

This bonus suite covers three cases from [the test matrix](../test-cases/test-cases.csv).

| Case | Assertion |
|---|---|
| UI-01 | A public room card opens the same room type at the same nightly rate. |
| FUN-02 | A two-night total equals two nightly rates plus the displayed cleaning and service fees. |
| FUN-05 | Published demo credentials take the admin into the room-management view. |

## Run

Requires Node.js 20 or later and Chromium. In this folder:

```powershell
npm ci
npx playwright install chromium
npm test
```

Set `RBP_USERNAME` and `RBP_PASSWORD` in your shell before running FUN-05. Use the published practice login in the [project README](https://github.com/mwinteringham/restful-booker-platform#login). The suite skips FUN-05 if either credential is absent. It defaults to the public site. Set `WEBSITE_BASE_URL` to run against your own copy.

The suite opens a fresh browser for each test, waits on visible entry points and does not create persistent records. All three cases passed in the recorded run. [TAP output](../evidence/AUTOMATION-smoke.txt)
