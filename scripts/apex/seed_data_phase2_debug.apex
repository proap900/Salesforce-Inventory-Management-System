// Seed Data Script - Phase 2 (Debug Version): Orders, Invoices, and Stock Transactions
// Assumes Phase 1 has already been run (Suppliers, Warehouses, Products, Inventory)

System.debug('=== STARTING PHASE 2 (DEBUG): ORDERS, INVOICES, AND STOCK TRANSACTIONS ===');

List<Order__c> orders = new List<Order__c>();
List<Order_Line_Item__c> orderLineItems = new List<Order_Line_Item__c>();
List<Invoice__c> invoices = new List<Invoice__c>();
List<Stock_Transaction__c> stockTransactions = new List<Stock_Transaction__c>();

// Query existing data
List<Warehouse__c> warehouseList = [SELECT Id, Name, Location__c FROM Warehouse__c ORDER BY CreatedDate];
List<Product__c> productList = [SELECT Id, Name, SKU__c, Selling_Price__c FROM Product__c ORDER BY CreatedDate];
List<Inventory__c> inventoryList = [SELECT Id, Warehouse__c, Product__c, Quantity__c FROM Inventory__c LIMIT 10];
List<Inventory__c> allInventory = [SELECT Id, Warehouse__c, Product__c FROM Inventory__c];

System.debug('Found ' + warehouseList.size() + ' warehouses, ' + productList.size() + ' products, ' + allInventory.size() + ' inventory records');

if (warehouseList.size() == 0 || productList.size() == 0) {
    System.debug('ERROR: Phase 1 data not found. Please run seed_data.apex first.');
    return;
}

Warehouse__c mainWarehouse = warehouseList[0];

// === CREATE ORDERS ===
System.debug('Creating orders...');
orders.add(new Order__c(
    Customer_Name__c = 'Tech Solutions Pvt Ltd',
    Customer_Email__c = 'orders@techsolutions.com.np',
    Warehouse__c = mainWarehouse.Id,
    Status__c = 'Confirmed',
    Shipping_Address__c = 'Kathmandu Plaza, GPO Box 5678',
    Shipping_City__c = 'Kathmandu',
    Shipping_Country__c = 'Nepal',
    Order_Date__c = System.today().addDays(-10)
));

orders.add(new Order__c(
    Customer_Name__c = 'Digital Store Nepal',
    Customer_Email__c = 'sales@digitalstore.np',
    Warehouse__c = warehouseList[1].Id,
    Status__c = 'Confirmed',
    Shipping_Address__c = 'Lakeside Complex, New Road',
    Shipping_City__c = 'Pokhara',
    Shipping_Country__c = 'Nepal',
    Order_Date__c = System.today().addDays(-8)
));

orders.add(new Order__c(
    Customer_Name__c = 'Consumer Direct',
    Customer_Email__c = 'customer@consumer.np',
    Warehouse__c = warehouseList[2].Id,
    Status__c = 'Fulfilled',
    Shipping_Address__c = 'Market Area, Main Street',
    Shipping_City__c = 'Butwal',
    Shipping_Country__c = 'Nepal',
    Order_Date__c = System.today().addDays(-20)
));

orders.add(new Order__c(
    Customer_Name__c = 'Education Hub Nepal',
    Customer_Email__c = 'orders@eduhubnp.com',
    Warehouse__c = mainWarehouse.Id,
    Status__c = 'Draft',
    Shipping_Address__c = 'Education Complex, Near University',
    Shipping_City__c = 'Lalitpur',
    Shipping_Country__c = 'Nepal',
    Order_Date__c = System.today().addDays(-2)
));

insert orders;
System.debug('Inserted ' + orders.size() + ' orders');

// Check if orders have Warehouse__c
List<Order__c> orderList = [SELECT Id, Warehouse__c FROM Order__c];
System.debug('Queried ' + orderList.size() + ' orders');

// === CREATE ORDER LINE ITEMS ===
System.debug('Creating order line items...');
System.debug('Product list size: ' + productList.size());

if (orderList.size() > 0 && productList.size() > 0) {
    System.debug('Order 0 Warehouse: ' + orderList[0].Warehouse__c);
    
    // Check if inventory exists for order[0].warehouse and product[0]
    List<Inventory__c> invCheck = [SELECT Id FROM Inventory__c 
                                   WHERE Warehouse__c = :orderList[0].Warehouse__c 
                                   AND Product__c = :productList[0].Id 
                                   LIMIT 1];
    System.debug('Inventory check for Order 0, Product 0: ' + invCheck.size() + ' records found');
    
    // Create first line item with detailed logging
    Order_Line_Item__c oli1 = new Order_Line_Item__c(
        Order__c = orderList[0].Id,
        Product__c = productList[0].Id,
        Quantity__c = 2,
        Unit_Price__c = 165000,
        Shipped_Qty__c = 2
    );
    orderLineItems.add(oli1);
    System.debug('Added OLI 1: Order=' + oli1.Order__c + ', Product=' + oli1.Product__c);
    
    if (productList.size() > 4) {
        Order_Line_Item__c oli2 = new Order_Line_Item__c(
            Order__c = orderList[0].Id,
            Product__c = productList[4].Id,
            Quantity__c = 5,
            Unit_Price__c = 10500,
            Shipped_Qty__c = 5
        );
        orderLineItems.add(oli2);
        System.debug('Added OLI 2: Order=' + oli2.Order__c + ', Product=' + oli2.Product__c);
    }
    
    if (orderList.size() > 1 && productList.size() > 1) {
        Order_Line_Item__c oli3 = new Order_Line_Item__c(
            Order__c = orderList[1].Id,
            Product__c = productList[1].Id,
            Quantity__c = 10,
            Unit_Price__c = 55000,
            Shipped_Qty__c = 10
        );
        orderLineItems.add(oli3);
        System.debug('Added OLI 3: Order=' + oli3.Order__c + ', Product=' + oli3.Product__c);
    }
    
    System.debug('Total OLI records to insert: ' + orderLineItems.size());
    
    if (orderLineItems.size() > 0) {
        try {
            insert orderLineItems;
            System.debug('✅ Successfully inserted ' + orderLineItems.size() + ' order line items');
        } catch (DmlException e) {
            System.debug('❌ ERROR inserting order line items');
            System.debug('Error Message: ' + e.getMessage());
            System.debug('Number of DML errors: ' + e.getNumDml());
            for (Integer i = 0; i < e.getNumDml(); i++) {
                System.debug('  Row ' + i + ': ' + e.getDmlFieldNames(i));
                System.debug('  Row ' + i + ' Message: ' + e.getDmlMessage(i));
                System.debug('  Row ' + i + ' Index: ' + e.getDmlIndex(i));
            }
        }
    }
}

// === CREATE INVOICES ===
System.debug('Creating invoices...');
List<Order__c> completedOrders = [SELECT Id FROM Order__c WHERE Status__c IN ('Confirmed', 'Fulfilled')];

invoices.add(new Invoice__c(
    Order__c = completedOrders[0].Id,
    Amount__c = 330000,
    Tax__c = 41250,
    Status__c = 'Paid',
    Paid_Date__c = System.today().addDays(-8),
    Due_Date__c = System.today().addDays(22),
    Shipping_Address__c = 'Kathmandu Plaza',
    Shipping_City__c = 'Kathmandu',
    Shipping_Country__c = 'Nepal'
));

if (completedOrders.size() > 1) {
    invoices.add(new Invoice__c(
        Order__c = completedOrders[1].Id,
        Amount__c = 550000,
        Tax__c = 68750,
        Status__c = 'Sent',
        Due_Date__c = System.today().addDays(30),
        Shipping_Address__c = 'Pokhara',
        Shipping_City__c = 'Pokhara',
        Shipping_Country__c = 'Nepal'
    ));
}

if (completedOrders.size() > 2) {
    invoices.add(new Invoice__c(
        Order__c = completedOrders[2].Id,
        Amount__c = 234000,
        Tax__c = 29250,
        Status__c = 'Draft',
        Due_Date__c = System.today().addDays(45),
        Shipping_Address__c = 'Butwal',
        Shipping_City__c = 'Butwal',
        Shipping_Country__c = 'Nepal'
    ));
}

if (invoices.size() > 0) {
    insert invoices;
    System.debug('✅ Inserted ' + invoices.size() + ' invoices');
}

// === CREATE STOCK TRANSACTIONS ===
System.debug('Creating stock transactions...');
if (inventoryList.size() > 0) {
    stockTransactions.add(new Stock_Transaction__c(
        Inventory__c = inventoryList[0].Id,
        Type__c = 'In',
        Quantity__c = 50,
        Transaction_Date__c = System.today().addDays(-12),
        Source_Warehouse__c = mainWarehouse.Id,
        Performed_By__c = UserInfo.getUserId(),
        Notes__c = 'Purchase Order received'
    ));
}

if (inventoryList.size() > 1) {
    stockTransactions.add(new Stock_Transaction__c(
        Inventory__c = inventoryList[1].Id,
        Type__c = 'Out',
        Quantity__c = 10,
        Transaction_Date__c = System.today().addDays(-9),
        Dest_Warehouse__c = warehouseList[1].Id,
        Performed_By__c = UserInfo.getUserId(),
        Notes__c = 'Stock issued'
    ));
}

if (inventoryList.size() > 2) {
    stockTransactions.add(new Stock_Transaction__c(
        Inventory__c = inventoryList[2].Id,
        Type__c = 'Transfer',
        Quantity__c = 20,
        Transaction_Date__c = System.today().addDays(-6),
        Source_Warehouse__c = warehouseList[0].Id,
        Dest_Warehouse__c = warehouseList[1].Id,
        Performed_By__c = UserInfo.getUserId(),
        Notes__c = 'Inter-warehouse transfer'
    ));
}

if (inventoryList.size() > 3) {
    stockTransactions.add(new Stock_Transaction__c(
        Inventory__c = inventoryList[3].Id,
        Type__c = 'Adjustment',
        Quantity__c = 5,
        Transaction_Date__c = System.today().addDays(-3),
        Performed_By__c = UserInfo.getUserId(),
        Notes__c = 'Physical count adjustment'
    ));
}

if (stockTransactions.size() > 0) {
    insert stockTransactions;
    System.debug('✅ Inserted ' + stockTransactions.size() + ' stock transactions');
}

System.debug('=== PHASE 2 (DEBUG) COMPLETE ===');
System.debug('Final Summary:');
System.debug('- Orders: ' + [SELECT COUNT() FROM Order__c]);
System.debug('- Order Line Items: ' + [SELECT COUNT() FROM Order_Line_Item__c]);
System.debug('- Invoices: ' + [SELECT COUNT() FROM Invoice__c]);
System.debug('- Stock Transactions: ' + [SELECT COUNT() FROM Stock_Transaction__c]);
