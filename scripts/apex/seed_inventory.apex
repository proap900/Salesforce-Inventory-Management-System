// Seed Inventory Records with proper naming: INV-{ProductName}-{WarehouseName}

List<Inventory__c> inventories = new List<Inventory__c>();

try {
    // Get products and warehouses
    List<Product__c> products = [SELECT Id, Name FROM Product__c LIMIT 10];
    List<Warehouse__c> warehouses = [SELECT Id, Name FROM Warehouse__c LIMIT 5];
    
    System.debug('=== SEEDING INVENTORY ===');
    System.debug('Products: ' + products.size());
    System.debug('Warehouses: ' + warehouses.size());
    System.debug('');
    
    // Create inventory for each product-warehouse combination
    Integer inventoryCount = 0;
    
    for (Product__c prod : products) {
        for (Warehouse__c wh : warehouses) {
            // Naming convention: INV-{ProductName}-{WarehouseName}
            String productNameShort = prod.Name.length() > 5 ? prod.Name.substring(0, 5) : prod.Name;
            String warehouseNameShort = wh.Name.length() > 3 ? wh.Name.substring(0, 3) : wh.Name;
            String inventoryName = 'INV-' + productNameShort + '-' + warehouseNameShort;
            
            // Fixed, safe quantities
            Decimal baseQty = 100;
            Decimal reservedQty = 10;
            
            Inventory__c inv = new Inventory__c(
                Name = inventoryName,
                Product__c = prod.Id,
                Warehouse__c = wh.Id,
                Quantity__c = baseQty,
                Reserved_Qty__c = reservedQty,
                Reorder_Level__c = 20,
                Max_Level__c = 500,
                Last_Count_Date__c = System.today()
            );
            inventories.add(inv);
            inventoryCount++;
        }
    }
    
    if (inventories.size() > 0) {
        insert inventories;
        System.debug('✅ Created ' + inventories.size() + ' Inventory Records');
        System.debug('   Naming: INV-{ProductName}-{WarehouseName}');
        System.debug('   Quantity: 100, Reserved: 10, Reorder Level: 20');
    }
    
} catch (DmlException e) {
    System.debug('❌ Error creating inventory: ' + e.getMessage());
    System.debug('   Row: ' + e.getDmlIndex(0));
}

System.debug('');

// Verify
Integer totalInv = [SELECT COUNT() FROM Inventory__c];
System.debug('=== VERIFICATION ===');
System.debug('Total Inventory Records: ' + totalInv);
System.debug('✅ INVENTORY SEED COMPLETE');
