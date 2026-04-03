// COMPLETE WIPE AND RESEED - with proper naming conventions

System.debug('╔═══════════════════════════════════════════════╗');
System.debug('║   COMPLETE DATA WIPE AND RESEED               ║');
System.debug('╚═══════════════════════════════════════════════╝');
System.debug('');

// PHASE 1: DELETE ALL TRANSACTIONAL DATA
try {
    System.debug('PHASE 1: DELETING TRANSACTIONAL DATA');
    System.debug('');
    
    // Delete in order: child tables first
    Integer invDeleted = [SELECT COUNT() FROM Invoice__c];
    Integer stDeleted = [SELECT COUNT() FROM Stock_Transaction__c];
    Integer oliDeleted = [SELECT COUNT() FROM Order_Line_Item__c];
    Integer orderDeleted = [SELECT COUNT() FROM Order__c];
    Integer polDeleted = [SELECT COUNT() FROM PO_Line__c];
    Integer poDeleted = [SELECT COUNT() FROM Purchase_Order__c];
    
    delete [SELECT Id FROM Invoice__c];
    delete [SELECT Id FROM Stock_Transaction__c];
    delete [SELECT Id FROM Order_Line_Item__c];
    delete [SELECT Id FROM Order__c];
    delete [SELECT Id FROM PO_Line__c];
    delete [SELECT Id FROM Purchase_Order__c];
    
    System.debug('✅ Deleted ' + invDeleted + ' Invoices');
    System.debug('✅ Deleted ' + stDeleted + ' Stock Transactions');
    System.debug('✅ Deleted ' + oliDeleted + ' Order Line Items');
    System.debug('✅ Deleted ' + orderDeleted + ' Orders');
    System.debug('✅ Deleted ' + polDeleted + ' PO Lines');
    System.debug('✅ Deleted ' + poDeleted + ' Purchase Orders');
    System.debug('');
    
} catch (Exception e) {
    System.debug('Error during deletion: ' + e.getMessage());
}

// PHASE 2: VERIFY MASTER DATA
System.debug('PHASE 2: VERIFYING MASTER DATA');
Integer suppliers = [SELECT COUNT() FROM Supplier__c];
Integer products = [SELECT COUNT() FROM Product__c];
Integer warehouses = [SELECT COUNT() FROM Warehouse__c];
Integer inventory = [SELECT COUNT() FROM Inventory__c];

System.debug('✅ Suppliers: ' + suppliers);
System.debug('✅ Products: ' + products);
System.debug('✅ Warehouses: ' + warehouses);
System.debug('✅ Inventory: ' + inventory);
System.debug('');

// PHASE 3: RESEED WITH PROPER NAMING
System.debug('PHASE 3: RESEEDING DATA WITH PROPER NAMING');
System.debug('');

List<Order__c> ordersToCreate = new List<Order__c>();
List<Purchase_Order__c> posToCreate = new List<Purchase_Order__c>();

try {
    // Get master data
    List<Warehouse__c> whList = [SELECT Id, Name FROM Warehouse__c];
    List<Product__c> prodList = [SELECT Id, Name FROM Product__c LIMIT 10];
    List<Supplier__c> supplierList = [SELECT Id, Name FROM Supplier__c LIMIT 4];
    List<Inventory__c> invList = [SELECT Id, Product__c, Warehouse__c FROM Inventory__c LIMIT 50];
    
    String[] customerNames = new String[] {'Solutions', 'Store', 'Direct', 'Hub'};
    String[] locations = new String[] {'Kathmandu', 'Pokhara', 'Butwal', 'Lalitpur'};
    String[] statuses = new String[] {'Fulfilled', 'Confirmed', 'Fulfilled', 'Draft'};
    
    // CREATE ORDERS with proper naming: order{count}-{customerlastname}-{location}
    System.debug('Creating Orders...');
    for (Integer i = 0; i < 4 && i < whList.size(); i++) {
        String orderName = 'order' + (i + 1) + '-' + customerNames[i] + '-' + locations[i];
        
        Order__c o = new Order__c(
            Name = orderName,  // IMPORTANT: Set Name field for proper naming
            Customer_Name__c = customerNames[i] + ' Pvt Ltd',
            Customer_Email__c = 'contact@' + customerNames[i].toLowerCase() + '.np',
            Warehouse__c = whList[i].Id,
            Status__c = statuses[i],
            Order_Date__c = System.today().addDays(-15 + i),
            Shipping_Address__c = (100 + i) + ' Commerce Road',
            Shipping_City__c = locations[i],
            Shipping_State__c = 'Bagmati',
            Shipping_Country__c = 'Nepal',
            Shipping_Postal_Code__c = '4400' + i
        );
        ordersToCreate.add(o);
    }
    
    insert ordersToCreate;
    System.debug('✅ Created ' + ordersToCreate.size() + ' Orders');
    System.debug('   Pattern: order{count}-{lastname}-{location}');
    System.debug('');
    
} catch (DmlException e) {
    System.debug('❌ Error creating orders: ' + e.getMessage());
}

// CREATE PURCHASE ORDERS with proper naming: PO-{count}-{suppliername}-{location}
try {
    System.debug('Creating Purchase Orders...');
    List<Supplier__c> suppliers = [SELECT Id, Name FROM Supplier__c LIMIT 4];
    List<Warehouse__c> warehouses = [SELECT Id FROM Warehouse__c LIMIT 5];
    
    String[] poLocations = new String[] {'KTM', 'PKR', 'BTL', 'LLP'};
    
    for (Integer i = 0; i < 3 && i < suppliers.size(); i++) {
        String poName = 'PO-' + (i + 1) + '-' + suppliers[i].Name.substring(0, Math.min(3, suppliers[i].Name.length())) + '-' + poLocations[i];
        
        Purchase_Order__c po = new Purchase_Order__c(
            Name = poName,  // IMPORTANT: Set Name field
            Supplier__c = suppliers[i].Id,
            Warehouse__c = warehouses[i].Id,
            Order_Date__c = System.today(),
            Expected_Date__c = System.today().addDays(30),
            Status__c = 'Draft'
        );
        posToCreate.add(po);
    }
    
    insert posToCreate;
    System.debug('✅ Created ' + posToCreate.size() + ' Purchase Orders');
    System.debug('   Pattern: PO-{count}-{suppliername}-{location}');
    System.debug('');
    
} catch (DmlException e) {
    System.debug('❌ Error creating POs: ' + e.getMessage());
}

// Verify
Integer finalOrders = [SELECT COUNT() FROM Order__c];
Integer finalPOs = [SELECT COUNT() FROM Purchase_Order__c];
Integer finalOLIs = [SELECT COUNT() FROM Order_Line_Item__c];
Integer finalPOLs = [SELECT COUNT() FROM PO_Line__c];

System.debug('=== RESEED COMPLETE ===');
System.debug('Orders: ' + finalOrders);
System.debug('Order Line Items: ' + finalOLIs);
System.debug('Purchase Orders: ' + finalPOs);
System.debug('PO Lines: ' + finalPOLs);
System.debug('');
System.debug('✅ Ready for Order Line Item and PO Line creation');
