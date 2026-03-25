// Check if Stock Transaction has Inventory lookup populated
List<Stock_Transaction__c> txns = [SELECT Id, Inventory__c, Type__c, Quantity__c FROM Stock_Transaction__c ORDER BY CreatedDate DESC LIMIT 1];
if (txns.size() > 0) {
    Stock_Transaction__c txn = txns[0];
    System.debug('Stock Txn ID: ' + txn.Id);
    System.debug('Inventory__c: ' + txn.Inventory__c);
    System.debug('Type: ' + txn.Type__c);
    System.debug('Quantity: ' + txn.Quantity__c);
    
    if (txn.Inventory__c == null) {
       System.debug('❌ ERROR: Inventory__c is NULL - this is why trigger failed!');
    } else {
        System.debug('✓ Inventory__c is populated');
    }
}
