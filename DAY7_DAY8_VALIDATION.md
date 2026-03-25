# Day 7 and Day 8 Validation

## Day 7 Status

- Implemented in source:
  - Report folder metadata: `IMS_Reports`
  - Dashboard folder metadata: `IMS_Dashboards`
  - Custom report types:
    - `Inventory_Overview_IMS`
    - `Stock_Transaction_History_IMS`
    - `Purchase_Order_Supplier_IMS`
  - Report metadata files for:
    - Stock Level
    - Movement History
    - Supplier Performance
    - Aging Inventory
  - Dashboard metadata file:
    - Executive Inventory Overview

- Deployed successfully:
  - Custom report types deployment succeeded (`0AfdL00000XaYBRSA3`).
  - Report folder and all Day 7 reports deployed successfully after correcting report column tokens to the case-sensitive format `ObjectApiName$FieldApiName`.
  - Dashboard folder and executive dashboard deployed successfully (`0AfdL00000XaIQ2SAN`).

- Day 7 outcome:
  - All planned Day 7 analytics artifacts (report types, reports, dashboard folder, and dashboard) are now deployed in `imsorg`.

## Day 8 Status

- Required Apex test classes are implemented and deployed:
  - `InventoryServiceTest`
  - `StockTxnTriggerHandlerTest`
  - `PurchaseOrderServiceTest`
  - `InventoryRESTControllerTest`

- Day 8 test execution result:
  - Tests ran: 18
  - Passing: 18
  - Failing: 0
  - Test run coverage: 90%
  - Org-wide coverage: 63%

- Command used:
  - `sf apex run test --tests InventoryServiceTest --tests StockTxnTriggerHandlerTest --tests PurchaseOrderServiceTest --tests InventoryRESTControllerTest --target-org imsorg --code-coverage --result-format json --wait 30`

## Additional Runtime Fixes Included During Day 8

- Added required `Name` population for records created in code paths used by tests and APIs:
  - Inventory records
  - Stock transactions
  - Purchase orders
  - PO lines
- Updated reserve API payload handling and response query fields to remove a 500 error path in reserve endpoint testing.
