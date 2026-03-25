// Check picklist values and comparison
List<Stock_Transaction__c> txns = [SELECT Id, Inventory__c, Type__c, Quantity__c FROM Stock_Transaction__c ORDER BY CreatedDate DESC LIMIT 1];
if (txns.size() > 0) {
    Stock_Transaction__c txn = txns[0];
    String typeVal = txn.Type__c;
    System.debug('Type value: "' + typeVal + '"');
    System.debug('Type length: ' + typeVal.length());
    System.debug('Comparing to "IN": ' + (typeVal == 'IN'));
    System.debug('Comparing to "In": ' + (typeVal == 'In'));
    System.debug('Comparing to "in": ' + (typeVal.toLowerCase() == 'in'));
    
    // Check the ASCII codes
    for (Integer i = 0; i < typeVal.length(); i++) {
        System.debug('Char ' + i + ': "' + typeVal.substring(i, i+1) + '" = ' + (Integer) typeVal.charAt(i));
    }
}
