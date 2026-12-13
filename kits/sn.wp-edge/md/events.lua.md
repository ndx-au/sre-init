# Ordered WordPress events

Both Edge delivery paths call `sn.md.wp_events.apply(client, event)` after repository bootstrap. A gap, invalid event, unsupported type or failed entity fetch raises an error. The feed must deliver contiguous positive sequences with stable unique event IDs. The transaction commits content and its receipt together. If interrupted before the monotonic cursor write, a matching receipt suppresses repeated effects. A duplicate returns `changed=false`. Post deletion leaves a tombstone. Term deletion removes the term and links. Media deletion removes the local row only.
