// Update Orders with complete shipping address

List<Order__c> ordersToUpdate = [
    SELECT Id, Customer_Name__c 
    FROM Order__c 
    ORDER BY CreatedDate ASC
];

String[] cities = new String[] {'Kathmandu', 'Pokhara', 'Butwal', 'Lalitpur'};
Integer idx = 0;

for (Order__c order : ordersToUpdate) {
    order.Shipping_Address__c = (100 + idx) + ' Commerce Road';
    order.Shipping_City__c = cities[idx];
    order.Shipping_State__c = 'Bagmati';
    order.Shipping_Country__c = 'Nepal';
    order.Shipping_Postal_Code__c = '4400' + idx;
    idx++;
}

try {
    update ordersToUpdate;
    System.debug('✅ Updated ' + ordersToUpdate.size() + ' orders with shipping address');
} catch (DmlException e) {
    System.debug('❌ Error: ' + e.getMessage());
}

// Verify
Integer count = [SELECT COUNT() FROM Order__c WHERE Shipping_City__c != null];
System.debug('Orders with shipping address: ' + count);
