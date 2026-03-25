// Debug: Test Stock Transaction Trigger
List<Inventory__c> invList = [SELECT Id, Quantity__c, Product__c, Warehouse__c FROM Inventory__c LIMIT 1];
if (invList.size() > 0) {
    Inventory__c inv = invList[0];
    Decimal originalQty = inv.Quantity__c;
    
    System.debug('=== TRIGGER TEST ===');
    System.debug('Inventory ID: ' + inv.Id);
    System.debug('Original Qty: ' + originalQty);
    
    // Create a stock transaction
    Stock_Transaction__c txn = new Stock_Transaction__c(
        Inventory__c = inv.Id,
        Type__c = 'IN',
        Quantity__c = 50
    );
    insert txn;
    System.debug('Stock Transaction inserted: ' + txn.Id);
    
    // Query inventory directly from org
    Inventory__c checkInv = [SELECT Id, Quantity__c FROM Inventory__c WHERE Id = :inv.Id];
    System.debug('Refreshed Qty: ' + checkInv.Quantity__c);
    System.debug('Expected Qty: ' + (originalQty + 50));
    
    if (checkInv.Quantity__c == (originalQty + 50)) {
        System.debug('✅ TRIGGER WORKS');
    } else {
        System.debug('❌ TRIGGER FAILED - No update received');
    }
}
