# Ordered recovery of WordPress Edge content

Both scheduled replay and webhook delivery use the same event writer. A webhook for a later sequence waits for scheduled replay to fill the gap. Fetches happen outside the SQLite transaction. Inside the transaction a second receipt check handles competing deliveries before committing replica changes and the unique event receipt together. A separate monotonic acknowledgement avoids rewinding progress. An interruption after commit can therefore leave the receipt ahead of the cursor. The next delivery uses the receipt to advance safely.

This assumes a single authoritative feed with stable, unique IDs and contiguous sequences starting at one. Unknown events stop processing until the kit or origin is corrected. An existing cursor advanced by a previous version needs separate reconciliation with the origin. Exactly-once checks cover local content mutations. Cache and event notifications are outside this guarantee.

## Updates followed by permanent deletion

A REST fetch sees current WordPress state. If an update and permanent deletion arrive together after an outage, the earlier version can no longer be fetched. On HTTP 404 only, read ahead from the update sequence over contiguous pages through the first response’s maximum sequence. Require the same entity type, numeric ID and matching deletion kind. Commit only a receipt for that obsolete update. Process intervening events normally and apply the deletion at its own sequence. An unconfirmed 404, trash event, unavailable page, gap or transient server error leaves progress at the previous event.

## Reproduce

From the source repository, run `python3 scripts/check-wp-replay.py --sentinel /path/to/sentinel --controls` with Python 3 and room for disposable projects in TMPDIR. The trial serves a loopback feed, provisions a disposable vault and invokes installed flows via HTTP. It disables cron in the fixture so deliveries occur only at controlled times. A test-only observation flow uses SQLite triggers to count committed writes and abort an acknowledgement. The harness restarts between each injected failure and recovery.

The five restart controls reject independently mutated copies that skip a sequence, return success after a failed page, apply a received media change twice, accept every 404 or stall despite a confirmed deletion. The deletion trial also checks unrelated work between events on separate pages. The fixture exercises a simulated WordPress feed. A live origin requires separate qualification.

## Concurrent scheduled deliveries

Reloading an Edge project can cause several scheduled deliveries of the same event to overlap. A deferred SQLite transaction that reads the receipt first may fail when it tries to write from a stale snapshot. Start the transaction with a zero-row update on the receipt table to acquire the SQLite writer before checking the receipt. Competing deliveries now see the previous commit before deciding whether to mutate content. Keep remote requests outside the transaction and let genuine database errors propagate.

The replay trial synchronizes three real flow executions while each looks ahead for a matching deletion. Require all three executions to succeed, two events to be processed in total, four contiguous receipts, a single deletion and no residual failure in health. The sixth negative control removes the reservation and synchronizes the readers after the receipt check. Its SQLite lock failure must be visible even when the other worker reaches the final cursor.
