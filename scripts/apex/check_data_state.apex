System.debug('=== CURRENT DATA STATE ===');

List<Order__c> orders = [SELECT Id, Name FROM Order__c ORDER BY Name];
System.debug('Orders:');
for (Order__c o : orders) {
    System.debug('  • ' + o.Name);
}

List<Order_Line_Item__c> olis = [SELECT Id, Name FROM Order_Line_Item__c LIMIT 5];
System.debug('Sample Order Line Items: ' + olis.size() + ' total');
for (Order_Line_Item__c oli : olis) {
    System.debug('  • ' + oli.Name);
}

Integer poCount = [SELECT COUNT() FROM Purchase_Order__c];
System.debug('Purchase Orders: ' + poCount);

Integer polCount = [SELECT COUNT() FROM PO_Line__c];
System.debug('PO Lines: ' + polCount);
