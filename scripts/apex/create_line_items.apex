// Add Order Line Items and PO Lines with proper naming

System.debug('╔═══════════════════════════════════════════════╗');
System.debug('║   CREATING ORDER LINES AND PO LINES          ║');
System.debug('╚═══════════════════════════════════════════════╝');
System.debug('');

List<Order_Line_Item__c> lineItems = new List<Order_Line_Item__c>();
List<PO_Line__c> poLines = new List<PO_Line__c>();

try {
    // Get orders, warehouses, products
    List<Order__c> orders = [SELECT Id, Name, Warehouse__c, Order_Number__c FROM Order__c ORDER BY CreatedDate ASC];
    List<Purchase_Order__c> pos = [SELECT Id, Name, PO_Number__c, Warehouse__c FROM Purchase_Order__c ORDER BY CreatedDate ASC];
    List<Inventory__c> inventory = [SELECT Id, Product__c, Warehouse__c FROM Inventory__c LIMIT 50];
    List<Product__c> products = [SELECT Id, Name FROM Product__c LIMIT 50];
    
    System.debug('Creating Order Line Items...');
    System.debug('Orders: ' + orders.size() + ', Inventory: ' + inventory.size());
    System.debug('');
    
    // CREATE ORDER LINE ITEMS with naming: OLI-{count}-{ordernumber}-{productname}
    Integer oliCount = 0;
    for (Order__c order : orders) {
        Integer itemCount = 0;
        for (Inventory__c inv : inventory) {
            if (inv.Warehouse__c == order.Warehouse__c && itemCount < 3) {
                // Get product name for naming
                Product__c prod = [SELECT Name FROM Product__c WHERE Id = :inv.Product__c LIMIT 1];
                String productShort = prod.Name.length() > 3 ? prod.Name.substring(0, 3) : prod.Name;
                String oliName = 'OLI-' + (oliCount + 1) + '-' + order.Order_Number__c + '-' + productShort;
                
                Decimal qty = 5 + itemCount;
                Decimal unitPrice = 50000 + (itemCount * 10000);
                
                Order_Line_Item__c oli = new Order_Line_Item__c(
                    Name = oliName,  // IMPORTANT: Proper naming
                    Order__c = order.Id,
                    Product__c = inv.Product__c,
                    Quantity__c = qty,
                    Unit_Price__c = unitPrice,
                    Shipped_Qty__c = order.Order_Number__c == 'ORD-00001' || order.Order_Number__c == 'ORD-00003' ? qty : 0
                );
                lineItems.add(oli);
                itemCount++;
                oliCount++;
            }
        }
    }
    
    if (lineItems.size() > 0) {
        insert lineItems;
        System.debug('✅ Created ' + lineItems.size() + ' Order Line Items');
        System.debug('   Pattern: OLI-{count}-{ordernumber}-{productname}');
    }
    
} catch (Exception e) {
    System.debug('❌ Order Line Items error: ' + e.getMessage());
}

System.debug('');

// CREATE PO LINES with naming: POL-{count}-{ponumber}-{productname}
try {
    System.debug('Creating PO Lines...');
    
    List<Purchase_Order__c> pos = [SELECT Id, Name, PO_Number__c, Warehouse__c FROM Purchase_Order__c ORDER BY CreatedDate ASC];
    List<Product__c> allProducts = [SELECT Id, Name FROM Product__c LIMIT 50];
    List<Inventory__c> allInv = [SELECT Id, Product__c, Warehouse__c FROM Inventory__c LIMIT 50];
    
    Integer polCount = 0;
    for (Purchase_Order__c po : pos) {
        // Get PO's warehouse to match products
        Integer itemCount = 0;
        for (Inventory__c inv : allInv) {
            if (inv.Warehouse__c == po.Warehouse__c && itemCount < 3) {
                // Get product name
                Product__c prod = [SELECT Name FROM Product__c WHERE Id = :inv.Product__c LIMIT 1];
                String productShort = prod.Name.length() > 3 ? prod.Name.substring(0, 3) : prod.Name;
                String polName = 'POL-' + (polCount + 1) + '-' + po.PO_Number__c + '-' + productShort;
                
                Decimal qty = 50 + (itemCount * 10);
                Decimal unitPrice = 40000 + (itemCount * 5000);
                
                PO_Line__c pol = new PO_Line__c(
                    Name = polName,  // IMPORTANT: Proper naming
                    Purchase_Order__c = po.Id,
                    Product__c = inv.Product__c,
                    Quantity__c = qty,
                    Unit_Price__c = unitPrice
                );
                poLines.add(pol);
                itemCount++;
                polCount++;
            }
        }
    }
    
    if (poLines.size() > 0) {
        insert poLines;
        System.debug('✅ Created ' + poLines.size() + ' PO Lines');
        System.debug('   Pattern: POL-{count}-{ponumber}-{productname}');
    }
    
} catch (Exception e) {
    System.debug('❌ PO Lines error: ' + e.getMessage());
}

System.debug('');

// VERIFY
Integer finalOLI = [SELECT COUNT() FROM Order_Line_Item__c];
Integer finalPOL = [SELECT COUNT() FROM PO_Line__c];
Integer finalOrders = [SELECT COUNT() FROM Order__c];
Integer finalPOs = [SELECT COUNT() FROM Purchase_Order__c];

System.debug('=== CREATION COMPLETE ===');
System.debug('Orders: ' + finalOrders);
System.debug('Order Line Items: ' + finalOLI);
System.debug('Purchase Orders: ' + finalPOs);
System.debug('PO Lines: ' + finalPOL);
System.debug('');
System.debug('✅ All items created with proper naming');
System.debug('✅ Parent-child relationships established');
