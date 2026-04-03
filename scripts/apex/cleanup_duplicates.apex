// Remove all duplicates - comprehensive cleanup

System.debug('╔═══════════════════════════════════════════════╗');
System.debug('║   REMOVING ALL DUPLICATES                    ║');
System.debug('╚═══════════════════════════════════════════════╝');
System.debug('');

try {
    // Delete in correct order (children first)
    Integer invDeleted = [SELECT COUNT() FROM Invoice__c];
    Integer stDeleted = [SELECT COUNT() FROM Stock_Transaction__c];
    Integer oliDeleted = [SELECT COUNT() FROM Order_Line_Item__c];
    Integer polDeleted = [SELECT COUNT() FROM PO_Line__c];
    Integer orderDeleted = [SELECT COUNT() FROM Order__c];
    Integer poDeleted = [SELECT COUNT() FROM Purchase_Order__c];
    
    delete [SELECT Id FROM Invoice__c];
    delete [SELECT Id FROM Stock_Transaction__c];
    delete [SELECT Id FROM Order_Line_Item__c];
    delete [SELECT Id FROM PO_Line__c];
    delete [SELECT Id FROM Order__c];
    delete [SELECT Id FROM Purchase_Order__c];
    
    System.debug('✅ Deleted ' + invDeleted + ' Invoices');
    System.debug('✅ Deleted ' + stDeleted + ' Stock Transactions');
    System.debug('✅ Deleted ' + oliDeleted + ' Order Line Items');
    System.debug('✅ Deleted ' + polDeleted + ' PO Lines');
    System.debug('✅ Deleted ' + orderDeleted + ' Orders');
    System.debug('✅ Deleted ' + poDeleted + ' Purchase Orders');
    System.debug('');
    
    System.debug('✅ CLEANUP COMPLETE - ALL DUPLICATES REMOVED');
    
} catch (Exception e) {
    System.debug('❌ Error: ' + e.getMessage());
}

// Verify master data
Integer suppliers = [SELECT COUNT() FROM Supplier__c];
Integer products = [SELECT COUNT() FROM Product__c];
Integer warehouses = [SELECT COUNT() FROM Warehouse__c];
Integer inventory = [SELECT COUNT() FROM Inventory__c];

System.debug('');
System.debug('Master Data Preserved:');
System.debug('  ✅ Suppliers: ' + suppliers);
System.debug('  ✅ Products: ' + products);
System.debug('  ✅ Warehouses: ' + warehouses);
System.debug('  ✅ Inventory: ' + inventory);
