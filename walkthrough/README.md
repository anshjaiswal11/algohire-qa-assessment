# Walkthrough notes

[Play the 1:12 recording](qa-walkthrough.mp4). The screen capture uses fresh live results and synthesized narration.

## 0:00–0:36 · Run the API chain

Start from folder **01 Chained booking lifecycle** and run all seven requests. Explain that authentication supplies a token and that create supplies the booking ID used by all later requests. Show the readback, the full replacement and the patch that changes only the deposit flag. Point to the checks for HTTP status, Content-Type, response body and the diagnostic response-time budget. Delete and verify GET returns 404 for that same ID.

## 0:36–1:12 · Reproduce DATA-01

Open the [PostgreSQL execution](https://dbfiddle.uk/BD1cnRDc) and select **run**. Locate A01 and show room 1, bookings 1 and 2, start 2026-03-12, checkout boundary 2026-03-14 and two nights. Explain that March 12 and 13 are double-booked because checkout is exclusive. Cross-check the seven booked versus five occupied nights in Q04. Explain how a range exclusion constraint rejects two simultaneous overlapping confirmed writes while allowing adjacent stays.

## Questions to rehearse

- **Why use the ID returned by POST?** The public environment can reset and contains other people’s records. The chain tests and removes only the fixture it created.
- **Why does API-18 use a name filter?** It makes the checkout boundary assertion attributable to the controlled fixture.
- **Why is SQL separate from the live website?** The supplied dataset is a reproducible fixture. The API date probes exercise analogous fields without implying shared storage.
- **What does a 409 prove in the website replay?** That one equal-date variation was rejected. The generic body leaves the exact rejection reason open.
- **Why rank the overlap Critical?** The guest sees a valid confirmation, but the room cannot accommodate both bookings.
