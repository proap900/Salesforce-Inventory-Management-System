# Inventory Management System (IMS)

Salesforce-based Inventory Management System aligned to the 9-day implementation plan in `systemdesignlatest.txt`.

## Current Build Status

- Day 7: Reports and dashboard deployed
- Day 8: Testing complete (target exceeded)
- Day 9: Deployment and handover complete

## Open the Application

1. Open org:
	 - `sf org open -o imsorg`
2. Open app:
	 - **Inventory Management**

## Day 9 Custom UI Tabs

- IMS Custom Dashboard
- Customer Interaction Center
- Product Grid View

## Key Commands

- Deploy source:
	- `sf project deploy start --target-org imsorg --source-dir force-app --ignore-conflicts`
- Run all tests with coverage:
	- `sf apex run test --target-org imsorg --code-coverage --result-format json --wait 120`
- Retrieve metadata:
	- `sf project retrieve start --target-org imsorg --source-dir force-app --ignore-conflicts --json`

## Validation and Handover Docs

- `DAY7_DAY8_VALIDATION.md`
- `DAY9_VALIDATION.md`
- `ADMIN_GUIDE.md`
- `USER_GUIDE.md`
- `DEMO_WALKTHROUGH_DAY9.md`
- `PHASE2_ROADMAP.md`

## Design Reference

- `systemdesignlatest.txt`
