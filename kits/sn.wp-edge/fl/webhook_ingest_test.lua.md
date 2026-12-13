# webhook_ingest tests

Checks rejection before any database writes when the webhook secret is unavailable or a manual invocation supplies event parameters. Exercise authenticated delivery through the actual WordPress trial.

Run the kit suite in a disposable Sentinel project using `sentinel sre test sn.wp-edge -p .`.
