// Seed Data Script - Phase 2 (Final): Orders, Invoices, and Stock Transactions
// This version ensures order line items only reference products with existing inventory

System.debug('=== PHASE 2: CREATE ORDERS, INVOICES, AND STOCK TRANSACTIONS ===');

List<Order__c> orders = new List<Order__c>();
List<Order_Line_Item__c> orderLineItems = new List<Order_Line_Item__c>();
List<Invoice__c> invoices = new List<Invoice__c>();
List<Stock_Transaction__c> stockTransactions = new List<Stock_Transaction__c>();

// Query existing data - ensure we get data actually created by Phase 1
AggregateResult[] groupResult = [SELECT Warehouse__c FROM Inventory__c GROUP BY Warehouse__c];
List<Warehouse__c> warehouseList = [SELECT Id, Name, Location__c FROM Warehouse__c ORDER BY CreatedDate];
List<Product__c> productList = [SELECT Id, Name, Cost_Price__c, Selling_Price__c FROM Product__c ORDER BY CreatedDate];
List<Inventory__c> inventoryList = [SELECT Id, Warehouse__c, Product__c FROM Inventory__c ORDER BY CreatedDate LIMIT 50];

System.debug('📊 Data Status:');
System.debug('  - Warehouses: ' + warehouseList.size());
System.debug('  - Products: ' + productList.size());
System.debug('  - Inventory Records: ' + inventoryList.size());

if (warehouseList.size() == 0 || inventoryList.size() == 0) {
    System.debug('❌ ERROR: Phase 1 data not found. Cannot proceed with orders.');
    return;
}

Warehouse__c mainWarehouse = warehouseList[0];

// === CREATE ORDERS ===
System.debug('\n📦 Creating Sales Orders...');
orders.add(new Order__c(
    Customer_Name__c = 'Tech Solutions Pvt Ltd',
    Customer_Email__c = 'orders@techsolutions.com.np',
    Warehouse__c = mainWarehouse.Id,
    Status__c = 'Confirmed',
    Shipping_Address__c = 'Kathmandu Main Office',
    Shipping_City__c = 'Kathmandu',
    Shipping_Country__c = 'Nepal',
    Order_Date__c = System.today().addDays(-10)
));

if (warehouseList.size() > 1) {
    orders.add(new Order__c(
        Customer_Name__c = 'Digital Store Nepal',
        Customer_Email__c = 'sales@digitalstore.np',
        Warehouse__c = warehouseList[1].Id,
        Status__c = 'Confirmed',
        Shipping_Address__c = 'Pokhara Branch',
        Shipping_City__c = 'Pokhara',
        Shipping_Country__c = 'Nepal',
        Order_Date__c = System.today().addDays(-8)
    ));
}

if (warehouseList.size() > 2) {
    orders.add(new Order__c(
        Customer_Name__c = 'Consumer Direct',
        Customer_Email__c = 'customer@consumer.np',
        Warehouse__c = warehouseList[2].Id,
        Status__c = 'Fulfilled',
        Shipping_Address__c = 'Butwal Hub',
        Shipping_City__c = 'Butwal',
        Shipping_Country__c = 'Nepal',
        Order_Date__c = System.today().addDays(-20)
    ));
}

orders.add(new Order__c(
    Customer_Name__c = 'Education Hub Nepal',
    Customer_Email__c = 'orders@eduhubnp.com',
    Warehouse__c = mainWarehouse.Id,
    Status__c = 'Draft',
    Shipping_Address__c = 'Lalitpur Campus',
    Shipping_City__c = 'Lalitpur',
    Shipping_Country__c = 'Nepal',
    Order_Date__c = System.today().addDays(-2)
));

insert orders;
System.debug('✅ Created ' + orders.size() + ' sales orders');

// === CREATE ORDER LINE ITEMS ===
System.debug('\n📋 Creating Order Line Items...');
List<Order__c> createdOrders = [SELECT Id, Warehouse__c, Status__c FROM Order__c ORDER BY CreatedDate DESC LIMIT 10];

// Build a map of warehouse->products that have inventory
Map<Id, List<Inventory__c>> warehouseInventoryMap = new Map<Id, List<Inventory__c>>();
for (Inventory__c inv : inventoryList) {
    if (!warehouseInventoryMap.containsKey(inv.Warehouse__c)) {
        warehouseInventoryMap.put(inv.Warehouse__c, new List<Inventory__c>());
    }
    warehouseInventoryMap.get(inv.Warehouse__c).add(inv);
}

System.debug('Warehouse inventory map size: ' + warehouseInventoryMap.size());

// Create order line items for each order using products that have inventory in that warehouse
Integer oliCount = 0;
for (Integer i = 0; i < createdOrders.size() && i < 4; i++) {
    Order__c order = createdOrders[i];
    List<Inventory__c> warehouseInventory = warehouseInventoryMap.get(order.Warehouse__c);
    
    if (warehouseInventory != null && warehouseInventory.size() > 0) {
        System.debug('  Order ' + (i+1) + ' (Warehouse ' + order.Warehouse__c + '): Adding ' + Math.min(2, warehouseInventory.size()) + ' items');
        
        // Add up to 2 items for each order
        for (Integer j = 0; j < Math.min(2, warehouseInventory.size()); j++) {
            Decimal unitPrice = 15000 + (j * 10000);
            Integer quantity = 2 + j;
            
            orderLineItems.add(new Order_Line_Item__c(
                Order__c = order.Id,
                Product__c = warehouseInventory[j].Product__c,
                Quantity__c = quantity,
                Unit_Price__c = unitPrice,
                Shipped_Qty__c = (order.Status__c == 'Fulfilled') ? quantity : 0
            ));
            oliCount++;
        }
    } else {
        System.debug('  ⚠️  Order ' + (i+1) + ' has no inventory in warehouse ' + order.Warehouse__c);
    }
}

if (orderLineItems.size() > 0) {
    try {
        insert orderLineItems;
        System.debug('✅ Created ' + orderLineItems.size() + ' order line items');
    } catch (DmlException e) {
        System.debug('❌ Failed to insert order line items');
        System.debug('Error: ' + e.getMessage());
        for (Integer i = 0; i < Math.min(3, e.getNumDml()); i++) {
            System.debug('  Row ' + i + ': ' + e.getDmlMessage(i));
        }
    }
} else {
    System.debug('⚠️  No order line items created - check inventory availability');
}

// === CREATE INVOICES ===
System.debug('\n💰 Creating Invoices...');
List<Order__c> invoicedOrders = [SELECT Id FROM Order__c WHERE Status__c IN ('Confirmed', 'Fulfilled') ORDER BY CreatedDate DESC LIMIT 3];

if (invoicedOrders.size() > 0) {
    invoices.add(new Invoice__c(
        Order__c = invoicedOrders[0].Id,
        Amount__c = 330000,
        Tax__c = 41250,
        Status__c = 'Paid',
        Paid_Date__c = System.today().addDays(-8),
        Due_Date__c = System.today().addDays(22),
        Shipping_City__c = 'Kathmandu',
        Shipping_Country__c = 'Nepal'
    ));
}

if (invoicedOrders.size() > 1) {
    invoices.add(new Invoice__c(
        Order__c = invoicedOrders[1].Id,
        Amount__c = 550000,
        Tax__c = 68750,
        Status__c = 'Sent',
        Due_Date__c = System.today().addDays(30),
        Shipping_City__c = 'Pokhara',
        Shipping_Country__c = 'Nepal'
    ));
}

if (invoicedOrders.size() > 2) {
    invoices.add(new Invoice__c(
        Order__c = invoicedOrders[2].Id,
        Amount__c = 234000,
        Tax__c = 29250,
        Status__c = 'Draft',
        Due_Date__c = System.today().addDays(45),
        Shipping_City__c = 'Butwal',
        Shipping_Country__c = 'Nepal'
    ));
}

if (invoices.size() > 0) {
    insert invoices;
    System.debug('✅ Created ' + invoices.size() + ' invoices');
}

// === CREATE STOCK TRANSACTIONS ===
System.debug('\n📊 Creating Stock Transactions...');
if (inventoryList.size() > 0) {
    stockTransactions.add(new Stock_Transaction__c(
        Inventory__c = inventoryList[0].Id,
        Type__c = 'In',
        Quantity__c = 50,
        Transaction_Date__c = System.today().addDays(-12),
        Source_Warehouse__c = mainWarehouse.Id,
        Performed_By__c = UserInfo.getUserId(),
        Notes__c = 'Stock receipt from supplier'
    ));
}

if (inventoryList.size() > 1) {
    stockTransactions.add(new Stock_Transaction__c(
        Inventory__c = inventoryList[1].Id,
        Type__c = 'Out',
        Quantity__c = 10,
        Transaction_Date__c = System.today().addDays(-9),
        Dest_Warehouse__c = (warehouseList.size() > 1) ? warehouseList[1].Id : mainWarehouse.Id,
        Performed_By__c = UserInfo.getUserId(),
        Notes__c = 'Stock dispatch for sales order'
    ));
}

if (inventoryList.size() > 2) {
    stockTransactions.add(new Stock_Transaction__c(
        Inventory__c = inventoryList[2].Id,
        Type__c = 'Transfer',
        Quantity__c = 20,
        Transaction_Date__c = System.today().addDays(-6),
        Source_Warehouse__c = mainWarehouse.Id,
        Dest_Warehouse__c = (warehouseList.size() > 1) ? warehouseList[1].Id : mainWarehouse.Id,
        Performed_By__c = UserInfo.getUserId(),
        Notes__c = 'Inter-warehouse stock transfer'
    ));
}

if (inventoryList.size() > 3) {
    stockTransactions.add(new Stock_Transaction__c(
        Inventory__c = inventoryList[3].Id,
        Type__c = 'Adjustment',
        Quantity__c = 5,
        Transaction_Date__c = System.today().addDays(-3),
        Performed_By__c = UserInfo.getUserId(),
        Notes__c = 'Stock adjustment - damaged goods'
    ));
}

if (stockTransactions.size() > 0) {
    insert stockTransactions;
    System.debug('✅ Created ' + stockTransactions.size() + ' stock transactions');
}

// === FINAL SUMMARY ===
System.debug('\n========== SEED DATA COMPLETE ==========');
System.debug('📊 FINAL RECORD COUNTS:');
System.debug('  ✅ Suppliers: ' + [SELECT COUNT() FROM Supplier__c]);
System.debug('  ✅ Warehouses: ' + [SELECT COUNT() FROM Warehouse__c]);
System.debug('  ✅ Products: ' + [SELECT COUNT() FROM Product__c]);
System.debug('  ✅ Inventory Records: ' + [SELECT COUNT() FROM Inventory__c]);
System.debug('  ✅ Purchase Orders: ' + [SELECT COUNT() FROM Purchase_Order__c]);
System.debug('  ✅ PO Line Items: ' + [SELECT COUNT() FROM PO_Line__c]);
System.debug('  ✅ Sales Orders: ' + [SELECT COUNT() FROM Order__c]);
System.debug('  ✅ Order Line Items: ' + [SELECT COUNT() FROM Order_Line_Item__c]);
System.debug('  ✅ Invoices: ' + [SELECT COUNT() FROM Invoice__c]);
System.debug('  ✅ Stock Transactions: ' + [SELECT COUNT() FROM Stock_Transaction__c]);
System.debug('');
System.debug('🎉 All seed data has been successfully created!');
System.debug('🎉 System is ready for testing!');
