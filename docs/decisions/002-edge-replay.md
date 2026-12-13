# Ordered recovery of WordPress Edge content

Both scheduled replay and webhook delivery use the same event writer. A webhook for a later sequence waits for scheduled replay to fill the gap. Fetches happen outside the SQLite transaction. Inside the transaction a second receipt check handles competing deliveries before committing replica changes and the unique event receipt together. A separate monotonic acknowledgement avoids rewinding progress. An interruption after commit can therefore leave the receipt ahead of the cursor. The next delivery uses the receipt to advance safely.

This assumes a single authoritative feed with stable, unique IDs and contiguous sequences starting at one. Unknown events stop processing until the kit or origin is corrected. An existing cursor advanced by a previous version needs separate reconciliation with the origin. Exactly-once checks cover local content mutations. Cache and event notifications are outside this guarantee.

## Reproduce

From the source repository, run `python3 scripts/check-wp-replay.py --sentinel /path/to/sentinel --controls` with Python 3 and room for disposable projects in TMPDIR. The trial serves a loopback feed, provisions a disposable vault and invokes installed flows via HTTP. It disables cron in the fixture so deliveries occur only at controlled times. A test-only observation flow uses SQLite triggers to count committed writes and abort an acknowledgement. The harness restarts between each injected failure and recovery.

The runner rejects three independently mutated copies that skip a sequence, return success after a failed page or apply a received media change twice. The fixture exercises a simulated WordPress feed. A live origin requires separate qualification.
