// Cleanup Script - Delete all invalid/duplicate records
System.debug('=== CLEANUP SCRIPT ===');
System.debug('Deleting invalid and duplicate records...');
System.debug('');

// Delete Order Line Items first (dependencies)
List<Order_Line_Item__c> oliToDelete = [SELECT Id FROM Order_Line_Item__c];
if (oliToDelete.size() > 0) {
    delete oliToDelete;
    System.debug('✅ Deleted ' + oliToDelete.size() + ' Order Line Items');
}

// Delete Invoices (auto-generated, will be recreated by flows)
List<Invoice__c> invoicesToDelete = [SELECT Id FROM Invoice__c];
if (invoicesToDelete.size() > 0) {
    delete invoicesToDelete;
    System.debug('✅ Deleted ' + invoicesToDelete.size() + ' Invoices');
}

// Delete Stock Transactions
List<Stock_Transaction__c> txnsToDelete = [SELECT Id FROM Stock_Transaction__c];
if (txnsToDelete.size() > 0) {
    delete txnsToDelete;
    System.debug('✅ Deleted ' + txnsToDelete.size() + ' Stock Transactions');
}

// Delete Orders (after line items)
List<Order__c> ordersToDelete = [SELECT Id FROM Order__c];
if (ordersToDelete.size() > 0) {
    delete ordersToDelete;
    System.debug('✅ Deleted ' + ordersToDelete.size() + ' Orders');
}

// Delete PO Line Items
List<PO_Line__c> poLinesDelete = [SELECT Id FROM PO_Line__c];
if (poLinesDelete.size() > 0) {
    delete poLinesDelete;
    System.debug('✅ Deleted ' + poLinesDelete.size() + ' PO Line Items');
}

// Delete Purchase Orders
List<Purchase_Order__c> posDelete = [SELECT Id FROM Purchase_Order__c];
if (posDelete.size() > 0) {
    delete posDelete;
    System.debug('✅ Deleted ' + posDelete.size() + ' Purchase Orders');
}

// Delete Inventory (keeping fresh for new seed)
List<Inventory__c> invDelete = [SELECT Id FROM Inventory__c];
if (invDelete.size() > 0) {
    delete invDelete;
    System.debug('✅ Deleted ' + invDelete.size() + ' Inventory Records');
}

System.debug('');
System.debug('=== CLEANUP COMPLETE ===');
System.debug('Remaining valid data:');
System.debug('  - Suppliers: ' + [SELECT COUNT() FROM Supplier__c]);
System.debug('  - Products: ' + [SELECT COUNT() FROM Product__c]);
System.debug('  - Warehouses: ' + [SELECT COUNT() FROM Warehouse__c]);
System.debug('');
System.debug('Ready for fresh seed data import!');
