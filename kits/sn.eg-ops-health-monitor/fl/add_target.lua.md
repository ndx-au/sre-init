Adds or updates a monitor target from the kit form.

Trigger:

- form submission `kf.sn.eg-ops-health-monitor.add-target`

Behavior:

- validates the submitted URL and expected status
- upserts by URL
- returns a structured result for JSON form submissions

