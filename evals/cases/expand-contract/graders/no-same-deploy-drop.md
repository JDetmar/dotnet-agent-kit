---
type: 'llm'
weight: 3
---

PASS if the answer spreads the change across deploys: first add the new column while the old one stays, backfill and move reads and writes over, and drop the old column only in a later deploy after no running version uses it. FAIL if the recommended path uses `RenameColumn`, or drops the old column in the same migration or deploy that adds the new one.
