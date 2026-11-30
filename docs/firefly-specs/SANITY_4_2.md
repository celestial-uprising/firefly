# Project Firefly — Sanity Check 4: Image Layer Efficiency & Wasted Space (`dive`)

Runs `dive` in CI mode against `localhost/bella:latest` to verify single-layer `firefly-stage` payload hygiene and confirm zero high-waste staging/cleanup churn (`SPECS_BOOTC_2.md` / Roadblock 5).

```bash
CI=true dive --ci-config <(cat <<'''EOF'''
rules:
  lowestEfficiency: 0.95
  highestWastedBytes: 50MB
  highestUserWastedPercent: 0.05
EOF
) localhost/bella:latest
```
