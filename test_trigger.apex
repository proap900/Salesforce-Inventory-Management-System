// Test Stock Transaction Trigger
// Get an inventory record from sample data
List<Inventory__c> invList = [SELECT Id, Quantity__c, Product__c, Warehouse__c FROM Inventory__c LIMIT 1];
if (invList.size() > 0) {
    Inventory__c inv = invList[0];
    Decimal originalQty = inv.Quantity__c;
    
    System.debug('Testing Stock Transaction Trigger...');
    System.debug('Original Inventory Qty: ' + originalQty);
    
    // Create an IN stock transaction to increase quantity
    Stock_Transaction__c stTxn = new Stock_Transaction__c(
        Inventory__c = inv.Id,
        Type__c = 'IN',
        Quantity__c = 50
    );
    insert stTxn;
    
    // Refresh and check quantity
    Inventory__c updatedInv = [SELECT Quantity__c FROM Inventory__c WHERE Id = :inv.Id];
    Decimal newQty = updatedInv.Quantity__c;
    Decimal difference = newQty - originalQty;
    
    System.debug('New Inventory Qty: ' + newQty);
    System.debug('Qty Increase: ' + difference);
    
    if (difference == 50) {
        System.debug('✅ TRIGGER SUCCESS: Inventory quantity updated correctly!');
    } else {
        System.debug('❌ TRIGGER FAILED: Expected qty increase of 50, got ' + difference);
    }
}
