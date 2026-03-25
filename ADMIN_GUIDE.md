# IMS Admin Guide

## 1. Access the App

1. Open org: `sf org open -o imsorg`
2. In App Launcher, open **Inventory Management** app.

## 2. New Day 9 UI Tabs

- IMS Custom Dashboard
- Customer Interaction Center
- Product Grid View

If tabs are not visible for a user:

1. Assign the required permission set.
2. Confirm tab visibility in profile/app settings.

## 3. Permission Set Assignment

Use one of the following based on role:

- `IMS_Admin`
- `IMS_Inv_Manager`
- `IMS_Staff`
- `IMS_Procurement`
- `IMS_Sales`

## 4. Data Dependencies

The Day 9 LWCs read from these objects:

- `Product__c`
- `Inventory__c`
- `Stock_Transaction__c`
- `Order__c`
- `Invoice__c`
- `Purchase_Order__c`

Ensure users have object and field read access for these records.

## 5. Sample Product Images

Static resources used by the product grid:

- `imsFinishedGoods`
- `imsRawMaterial`
- `imsParts`

If `Product__c.Image__c` is blank, the LWC automatically falls back to a category image.

## 6. Key Validation Commands

- Deploy source:
  - `sf project deploy start --target-org imsorg --source-dir force-app --ignore-conflicts`
- Run all tests with coverage:
  - `sf apex run test --target-org imsorg --code-coverage --result-format json --wait 120`
- Retrieve metadata snapshot:
  - `sf project retrieve start --target-org imsorg --source-dir force-app --ignore-conflicts --json`

## 7. Troubleshooting

- LWC not visible:
  - Check app tab assignment and permission sets.
- Product image missing:
  - Verify `Image__c` URL or static resources are deployed.
- Empty dashboard sections:
  - Confirm inventory, orders, PO, and transactions exist.
