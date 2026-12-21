# Engineering changes
- Critical: replace the destructive live reset with candidate builds and transactional promotion. Require a single active run. See RELEASE.md for operational constraints.
- High: reject invalid item and payment amounts before loading. Preserve missing product measurements. Keep original raw files.
- High: check both geographic roles, payment identity and totals, customer coverage and order consistency. Expose three chronology warnings. Add monthly regression checks.
- Medium: count each reviewed order once in the monthly KPI. Keep the item and order semantics separate. Synchronize fresh setup and operational SQL.
- Update README diagrams to show the actual star and pipeline order. Preserve original artwork for reference.
- Evidence: independent source reconciliation produced 112650 distinct items, BRL 13591643.70 product price, BRL 2251909.54 freight, 942 missing item reviews and 302 / 253 unknown geography roles. The 24-month simulation changed 21 rounded ratings without changing units or revenue. These are source results. Hop, PostgreSQL and Power BI runtime acceptance remains pending.
