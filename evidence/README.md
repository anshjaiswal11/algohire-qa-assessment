# Evidence index

Request captures retain redacted authentication markers. Timestamps use UTC. The HTML screenshots were taken in the Chromium contexts recorded by the corresponding run.

| Report or case | Evidence |
|---|---|
| WEB-01, NFR-01 | [Availability](WEB-01-date-labels.png) and [session ARIA snapshot](WEB-sessions.json) |
| WEB-02 | [Fresh public API results versus rendered links](WEB-API-replay.json) |
| WEB-03, UX-01 | [Empty booking feedback](WEB-sessions.json), EXP-01 |
| WEB-04, EDGE-02 | [Equal-date quote](WEB-sessions.json) and [booking response/replay](WEB-retest.json) |
| WEB-05 | [Fixture detail and placeholder](WEB-02-public-fixture.png), [UI request and replay](WEB-API-replay.json) |
| INT-02 contact exploration | [Public submit and admin readback](WEB-sessions.json), EXP-03, [contact acknowledgment](INT-02-contact-result.png) and [synthetic inbox message](INT-02-inbox-readback.png) |
| API-B01 to API-B05 | [HTTP request and response records](API-live.json), API-17 through API-26 |
| API lifecycle | [Live Newman assertions](API-newman-chain.json) |
| API probes | [Live Newman assertions](API-newman-probes.json), including expected failed contract checks |
| DATA-01 | [Overlap output](DATA-01-postgresql.png), [executed rows](SQL-results.json), A01/A18 and Q04 |
| DATA-02 and additional SQL audits | [Executed rows](SQL-results.json), A14/A15 and the remaining audit rows |
| Bonus automation | [TAP run](AUTOMATION-smoke.txt) for UI-01, FUN-02 and FUN-05 |
