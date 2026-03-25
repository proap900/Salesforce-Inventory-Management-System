# Day 4 Security and Access Setup

This setup implements the security model defined in systemdesignlatest.txt.

## Profiles Used
- System Administrator: existing org admin user
- Standard User: assigned to created functional users

## Permission Sets Added
- IMS_Admin
- IMS_Inv_Manager
- IMS_Staff
- IMS_Procurement
- IMS_Sales

## Users Added by Setup Script
- IMS Manager (alias: imsmgr, Standard User profile)
- IMS Staff (alias: imsstf, Standard User profile)

Developer Edition role simulation approach:
- imsmgr assigned IMS_Inv_Manager and IMS_Procurement
- imsstf assigned IMS_Staff and IMS_Sales
- current admin assigned IMS_Admin

## Tabs Added
Tabs created for all IMS custom objects:
- Inventory__c
- Invoice__c
- Order__c
- Order_Line_Item__c
- PO_Line__c
- Product__c
- Purchase_Order__c
- Stock_Transaction__c
- Supplier__c
- Warehouse__c

## Run Command
sf apex run --target-org imsorg --file scripts/apex/setup_day4_security.apex
