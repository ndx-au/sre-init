# Disposable WordPress replication trial

Return to the [operator manual](README.md) or the [WordPress setup guide](wordpress.md). Use isolated test data throughout. Plan for two scheduled recovery windows. Keep the profiles unqualified until an independent reviewer confirms all prerequisites and observations.

## Prepare the three kits

Use two empty directories and separate API ports. Set `SRE_INIT` to the absolute checkout path. Select a private network where the test origin can reach Edge. Give the Compose project unique container names, unused loopback ports, isolated volumes and tested image versions. Match the internal port to `wp_central.wordpress_internal_origin`. Keep the managed database and raw WordPress port private.

```sh
mkdir central edge
(cd central && sentinel sre init -p . --with-local "$SRE_INIT" --wp-central -n)
(cd edge && sentinel sre init -p . --with-local "$SRE_INIT" --wp-edge -n)
sentinel sre validate -p central
sentinel sre validate -p edge
```

Add the [must-use plugin loader mount](wordpress.md#initialize-central). Verify that both mounts are readable by the WordPress container. Start Central and Edge in separate terminals. The port numbers below are examples.

```sh
sentinel harness start -p central --port 28842 --wp-port 28841
sentinel harness start -p edge --port 28843
```

## Check the vault before any external write

Start once without a vault passphrase. Pipe each configuration response directly to the checker. Do not save or publish raw responses. Use the correct local API token for each process.

```bash
set -eo pipefail
check_vault() {
  curl -fsS -H "Authorization: Bearer $SENTINEL_API_KEY" "$1/api/config" |
    python3 "$SRE_INIT/scripts/check-wp-trial.py" --preflight
}
check_vault http://127.0.0.1:28842
```

The negative trial must stop with a vault initialization message, exit nonzero and perform zero external writes. Restart each harness with its own disposable vault passphrase supplied through the process environment. Repeat the check for both ports. Continue only after both report `Vault ready`.

1. Start the disposable stack through the Central profile with `--compose-up wp-central` or its dashboard controls. Finish the install at the dedicated ingress. Save Post name permalinks. Verify `GET /wp-json/sn-wp/v1/status` returns the tested plugin version. Create a dedicated editor with an application password.
2. Use the dashboard or `POST /sc` with name and value on each harness to set `wp_central_origin` to the dedicated ingress, `wp_central_username`, `wp_central_app_password` and the integration's `wp_webhook_secret`. Match the WordPress integration setting `sn_wp_webhook_secret`. Register a disposable callback through `POST /wp-json/sn-wp/v1/edge/register` with a unique node ID and callback URL. Record how delivery can be interrupted independently of the replay feed.
3. Create an isolated S3-compatible test bucket. Allow reads of the synthetic media through its test public URL. Follow [storage setup](storage.md) with `POST /st` and confirm both credential and remote-list checks on `POST /st/{id}/test`. Set Central's `wp_site_id` and `wp_media_storage_point` to the test site identifier and storage stub. Keep all credentials in the vault.
4. Run `sn-wp-preview:full_sync` on Central and `sn-wp-edge:full_sync` on Edge before rendering pages. Run `sn-wp-edge:reconcile` to catch up to the origin. Use `POST /fl/{id}/run` with JSON arguments and poll `GET /ex/{execution_id}`. Require successful execution and successful result. The listing may be empty before first sync.

## Capture two consecutive runs

Use a fresh unique post title and slug for each run. Record the starting Edge `sync_health` acknowledgement. Compare the authenticated origin feed at `/wp-json/sn-wp/v1/events?since_seq=…` with Edge acknowledgements, execution records and rendered results. Keep the same origin and Edge across both runs. Do not reset progress or omit failed attempts.

| Stage | Required observation |
|---|---|
| publish | Upload a test image and a published post referencing it. Call `sn-wp-central:publish_media` with the attachment ID, ingress source URL and MIME type. Confirm equal SHA-256 digests of source and published bytes. Forward the unchanged signed callbacks to `POST /wh/sn-wp-edge/change` in order. Confirm both execution results succeed and advance the cursor without calling reconcile. Verify the title on both `/kt/sn/wp-edge/listing` and `/kt/sn/wp-edge/post?slug=…`. |
| preview | Save a distinct autosave. Run `sn-wp-preview:preview_fetch` with `post_id` and `preview=true`. Require the new marker and `is_preview=true` while public content remains unchanged. |
| promote | Change a visible template marker. Run `sn-wp-preview:promote_templates`, execute the returned copy instructions and transfer the contents of the three dispatch directories to the matching Edge directories. Reload via `POST /hl/reload`. Confirm the marker in rendered HTML. The flow returns instructions and does not perform the copy itself. |
| interrupt | Suspend callback delivery using the trial relay or replace the test node's callback with an offline test receiver. Leave the origin replay feed available. |
| update | Publish a changed title. Record a higher origin sequence, the previous Edge title and the unchanged acknowledgement. |
| delete | Permanently delete the same post before the next scheduled replay. The origin must show absence and a further sequence increase. Edge must still display the previous version. Keep the media object. |
| recover | Wait for the scheduled run without manual intervention. Capture the whole scheduled window using the procedure below. Verify Edge catches up, the post disappears from both pages and media still matches. Restore delivery and confirm no duplicates on redelivery. |

For every stage record origin and Edge triples of title (JSON null for absence), media digest and template marker. During the controlled gap the Edge triple must remain frozen. Observe `wp_processed_events` in commit order through a test-only kit flow using `sn.db.query` and the harness HTTP API. Record each effective sequence once and compare with actual visible changes and acknowledgements. A superseded update followed by permanent deletion can have a receipt without a new visible version. Investigate discrepancies before accepting the run.

### Capture the whole recovery window

Record the publication execution IDs as `media_callback` and `post_callback`. Pause relay forwarding before updating and deleting the post. Hold both original signed messages in memory. Do not log the headers or edit the messages.

1. Record the start of the delivery gap. Enumerate **every** Edge reconciliation trigger from that point through recovery in the scheduler log. Check for overlapping workers after reloads. Save all unique execution IDs as `scheduled_ids` in the recovery observation.
2. Wait for a terminal result from `GET /ex/{id}` for each ID. Rescan the log before closing the observation window. Add one entry to `results` per trigger with `id`, `status`, `result.ok` as `ok` and `result.last_seq` as `last_seq`. Require every worker to succeed at the final sequence. An omitted, failed or unfinished worker invalidates the trial even if another one succeeded.
3. Run `sn-wp-edge:sync_health` and record `sync.failed_seq` and `sync.retries` as `failed_seq` and `retries`. Require zero for both. Check all receipts and pages before resuming delivery.
4. Restore relay forwarding and redeliver the queued callbacks. Save the execution IDs as `restored_ids`. Record `delivery_restored` and `redelivery_skipped` as true only after confirming successful duplicate skips through the API with unchanged receipts, acknowledgement and visible state.

### Check page navigation

Before and after promotion, visit both kit roots (`/kt/sn/wp-edge` and `/kt/sn/wp-preview`) with and without a final slash. Also open `/listing`, `/post?slug=…` and `/page?slug=…` under each root using published content. Resolve the stylesheet, Home and post links against the actual page URL. Require the serving kit prefix, CSS content type for styles and HTML with the expected marker for navigation. A JSON error at HTTP 200 fails this check. In a disposable copy strip the prefix from a link and verify the same check rejects it.

## Check evidence and controls

```sh
python3 "$SRE_INIT/scripts/check-wp-trial.py" --example
python3 "$SRE_INIT/scripts/check-wp-trial.py" --controls
python3 "$SRE_INIT/scripts/check-wp-trial.py" --observations trial.json
```

Use the example only to learn the structure. Build the observed file from actual redacted results with `source` set to `observed`. Keep release and plugin versions, timestamps, schedules, execution IDs, logs and independent review alongside it. The checker tests consistency. It cannot authenticate evidence. Keep accelerated test schedules separate from observations of the standard quarter-hour schedule.

Repeat the positive check with a disabled vault. In separate disposable trials suppress scheduled recovery after a confirmed gap, retain stale content after the acknowledgement advances and omit a stage. Every case must prevent acceptance. The built-in controls also test duplicate effects, reused executions, nonconsecutive cursors a preview that returns the published title, failed sibling executions, missing results, unhealthy recovery and absent redelivery evidence.

## Clean up

Stop only the trial harnesses and test receiver. Revoke the test user's application password and remove the callback registration or destroy its disposable origin. Remove the trial bucket and test storage service. Tear down only the uniquely named trial Compose project, its temporary volumes and its bind-mounted data. Delete the disposable project directories after preserving redacted evidence.
