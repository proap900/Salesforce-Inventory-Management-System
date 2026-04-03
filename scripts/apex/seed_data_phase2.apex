// Seed Data Script - Phase 2: Orders, Invoices, and Stock Transactions
// Assumes Phase 1 has already been run (Suppliers, Warehouses, Products, Inventory)

System.debug('=== STARTING PHASE 2: ORDERS, INVOICES, AND STOCK TRANSACTIONS ===');

List<Order__c> orders = new List<Order__c>();
List<Order_Line_Item__c> orderLineItems = new List<Order_Line_Item__c>();
List<Invoice__c> invoices = new List<Invoice__c>();
List<Stock_Transaction__c> stockTransactions = new List<Stock_Transaction__c>();

// Query existing data
List<Warehouse__c> warehouseList = [SELECT Id, Name, Location__c FROM Warehouse__c ORDER BY CreatedDate];
List<Product__c> productList = [SELECT Id, Name, SKU__c, Selling_Price__c FROM Product__c ORDER BY CreatedDate];
List<Inventory__c> inventoryList = [SELECT Id, Warehouse__c, Product__c, Quantity__c FROM Inventory__c LIMIT 10];

System.debug('Found ' + warehouseList.size() + ' warehouses and ' + productList.size() + ' products');

if (warehouseList.size() == 0 || productList.size() == 0) {
    System.debug('ERROR: Phase 1 data not found. Please run seed_data.apex first.');
    return;
}

Warehouse__c mainWarehouse = warehouseList[0];

// === CREATE ORDERS ===
// Create orders for different warehouses with status progression
orders.add(new Order__c(
    Customer_Name__c = 'Tech Solutions Pvt Ltd',
    Customer_Email__c = 'orders@techsolutions.com.np',
    Warehouse__c = mainWarehouse.Id,
    Status__c = 'Confirmed',
    Shipping_Address__c = 'Kathmandu Plaza, GPO Box 5678',
    Shipping_City__c = 'Kathmandu',
    Shipping_State__c = 'Bagmati',
    Shipping_Country__c = 'Nepal',
    Shipping_Postal_Code__c = '44600',
    Order_Date__c = System.today().addDays(-10)
));

if (warehouseList.size() > 1) {
    orders.add(new Order__c(
        Customer_Name__c = 'Digital Store Nepal',
        Customer_Email__c = 'sales@digitalstore.np',
        Warehouse__c = warehouseList[1].Id,
        Status__c = 'Confirmed',
        Shipping_Address__c = 'Lakeside Complex, New Road',
        Shipping_City__c = 'Pokhara',
        Shipping_State__c = 'Gandaki',
        Shipping_Country__c = 'Nepal',
        Shipping_Postal_Code__c = '33700',
        Order_Date__c = System.today().addDays(-8)
    ));
}

if (warehouseList.size() > 2) {
    orders.add(new Order__c(
        Customer_Name__c = 'Consumer Direct',
        Customer_Email__c = 'customer@consumer.np',
        Warehouse__c = warehouseList[2].Id,
        Status__c = 'Fulfilled',
        Shipping_Address__c = 'Market Area, Main Street',
        Shipping_City__c = 'Butwal',
        Shipping_State__c = 'Lumbini',
        Shipping_Country__c = 'Nepal',
        Shipping_Postal_Code__c = '32900',
        Order_Date__c = System.today().addDays(-20)
    ));
}

// Add a draft order in main warehouse
orders.add(new Order__c(
    Customer_Name__c = 'Education Hub Nepal',
    Customer_Email__c = 'orders@eduhubnp.com',
    Warehouse__c = mainWarehouse.Id,
    Status__c = 'Draft',
    Shipping_Address__c = 'Education Complex, Near University',
    Shipping_City__c = 'Lalitpur',
    Shipping_State__c = 'Bagmati',
    Shipping_Country__c = 'Nepal',
    Shipping_Postal_Code__c = '44700',
    Order_Date__c = System.today().addDays(-2)
));

insert orders;
System.debug('Inserted ' + orders.size() + ' orders');

// === CREATE ORDER LINE ITEMS ===
List<Order__c> orderList = [SELECT Id, Warehouse__c FROM Order__c WHERE Warehouse__c != null ORDER BY CreatedDate];

if (orderList.size() > 0 && productList.size() > 0) {
    // Order 1: 2 line items
    if (orderList.size() > 0) {
        orderLineItems.add(new Order_Line_Item__c(
            Order__c = orderList[0].Id,
            Product__c = productList[0].Id,
            Quantity__c = 2,
            Unit_Price__c = 165000,
            Shipped_Qty__c = 2
        ));
        
        if (productList.size() > 4) {
            orderLineItems.add(new Order_Line_Item__c(
                Order__c = orderList[0].Id,
                Product__c = productList[4].Id,
                Quantity__c = 5,
                Unit_Price__c = 10500,
                Shipped_Qty__c = 5
            ));
        }
    }
    
    // Order 2: 1 line item
    if (orderList.size() > 1 && productList.size() > 1) {
        orderLineItems.add(new Order_Line_Item__c(
            Order__c = orderList[1].Id,
            Product__c = productList[1].Id,
            Quantity__c = 10,
            Unit_Price__c = 55000,
            Shipped_Qty__c = 10
        ));
    }
    
    // Order 3: 2 line items
    if (orderList.size() > 2 && productList.size() > 7) {
        orderLineItems.add(new Order_Line_Item__c(
            Order__c = orderList[2].Id,
            Product__c = productList[2].Id,
            Quantity__c = 3,
            Unit_Price__c = 68000,
            Shipped_Qty__c = 3
        ));
        
        orderLineItems.add(new Order_Line_Item__c(
            Order__c = orderList[2].Id,
            Product__c = productList[7].Id,
            Quantity__c = 2,
            Unit_Price__c = 15000,
            Shipped_Qty__c = 2
        ));
    }
    
    // Order 4: 1 line item
    if (orderList.size() > 3 && productList.size() > 3) {
        orderLineItems.add(new Order_Line_Item__c(
            Order__c = orderList[3].Id,
            Product__c = productList[3].Id,
            Quantity__c = 20,
            Unit_Price__c = 19000,
            Shipped_Qty__c = 0
        ));
    }
    
    if (orderLineItems.size() > 0) {
        try {
            insert orderLineItems;
            System.debug('Inserted ' + orderLineItems.size() + ' order line items');
        } catch (DmlException e) {
            System.debug('ERROR inserting order line items: ' + e.getMessage());
            for (Integer i = 0; i < e.getNumDml(); i++) {
                System.debug('Row ' + i + ': ' + e.getDmlMessage(i));
            }
        }
    }
}

// === CREATE INVOICES ===
List<Order__c> completedOrders = [SELECT Id, Warehouse__c FROM Order__c WHERE Status__c IN ('Confirmed', 'Fulfilled') ORDER BY CreatedDate];

if (completedOrders.size() > 0) {
    invoices.add(new Invoice__c(
        Order__c = completedOrders[0].Id,
        Amount__c = 330000,
        Tax__c = 41250,
        Status__c = 'Paid',
        Paid_Date__c = System.today().addDays(-8),
        Due_Date__c = System.today().addDays(22),
        Shipping_Address__c = 'Kathmandu Plaza, GPO Box 5678',
        Shipping_City__c = 'Kathmandu',
        Shipping_State__c = 'Bagmati',
        Shipping_Country__c = 'Nepal',
        Shipping_Postal_Code__c = '44600'
    ));
}

if (completedOrders.size() > 1) {
    invoices.add(new Invoice__c(
        Order__c = completedOrders[1].Id,
        Amount__c = 550000,
        Tax__c = 68750,
        Status__c = 'Sent',
        Due_Date__c = System.today().addDays(30),
        Shipping_Address__c = 'Lakeside Complex, New Road',
        Shipping_City__c = 'Pokhara',
        Shipping_State__c = 'Gandaki',
        Shipping_Country__c = 'Nepal',
        Shipping_Postal_Code__c = '33700'
    ));
}

if (completedOrders.size() > 2) {
    invoices.add(new Invoice__c(
        Order__c = completedOrders[2].Id,
        Amount__c = 234000,
        Tax__c = 29250,
        Status__c = 'Draft',
        Due_Date__c = System.today().addDays(45),
        Shipping_Address__c = 'Market Area, Main Street',
        Shipping_City__c = 'Butwal',
        Shipping_State__c = 'Lumbini',
        Shipping_Country__c = 'Nepal',
        Shipping_Postal_Code__c = '32900'
    ));
}

if (invoices.size() > 0) {
    try {
        insert invoices;
        System.debug('Inserted ' + invoices.size() + ' invoices');
    } catch (DmlException e) {
        System.debug('ERROR inserting invoices: ' + e.getMessage());
    }
}

// === CREATE STOCK TRANSACTIONS ===
if (inventoryList.size() > 0) {
    Warehouse__c firstWarehouse = (warehouseList.size() > 0) ? warehouseList[0] : null;
    Warehouse__c secondWarehouse = (warehouseList.size() > 1) ? warehouseList[1] : null;
    
    stockTransactions.add(new Stock_Transaction__c(
        Inventory__c = inventoryList[0].Id,
        Type__c = 'In',
        Quantity__c = 50,
        Transaction_Date__c = System.today().addDays(-12),
        Source_Warehouse__c = firstWarehouse.Id,
        Performed_By__c = UserInfo.getUserId(),
        Notes__c = 'Purchase Order received from Apple Authorized Distributor'
    ));
}

if (inventoryList.size() > 1 && warehouseList.size() > 1) {
    stockTransactions.add(new Stock_Transaction__c(
        Inventory__c = inventoryList[1].Id,
        Type__c = 'Out',
        Quantity__c = 10,
        Transaction_Date__c = System.today().addDays(-9),
        Dest_Warehouse__c = warehouseList[1].Id,
        Performed_By__c = UserInfo.getUserId(),
        Notes__c = 'Stock issued against sales order to Pokhara branch'
    ));
}

if (inventoryList.size() > 2 && warehouseList.size() > 1) {
    stockTransactions.add(new Stock_Transaction__c(
        Inventory__c = inventoryList[2].Id,
        Type__c = 'Transfer',
        Quantity__c = 20,
        Transaction_Date__c = System.today().addDays(-6),
        Source_Warehouse__c = warehouseList[0].Id,
        Dest_Warehouse__c = warehouseList[1].Id,
        Performed_By__c = UserInfo.getUserId(),
        Notes__c = 'Inter-warehouse transfer for regional stock balance'
    ));
}

if (inventoryList.size() > 3) {
    stockTransactions.add(new Stock_Transaction__c(
        Inventory__c = inventoryList[3].Id,
        Type__c = 'Adjustment',
        Quantity__c = 5,
        Transaction_Date__c = System.today().addDays(-3),
        Performed_By__c = UserInfo.getUserId(),
        Notes__c = 'Physical count adjustment - damaged items written off'
    ));
}

if (stockTransactions.size() > 0) {
    try {
        insert stockTransactions;
        System.debug('Inserted ' + stockTransactions.size() + ' stock transactions');
    } catch (DmlException e) {
        System.debug('ERROR inserting stock transactions: ' + e.getMessage());
    }
}

System.debug('=== PHASE 2 SEED DATA INSERTION COMPLETE ===');
System.debug('Summary:');
System.debug('- Orders: ' + orders.size());
System.debug('- Order Line Items: ' + orderLineItems.size());
System.debug('- Invoices: ' + invoices.size());
System.debug('- Stock Transactions: ' + stockTransactions.size());
System.debug('\nAll seed data has been successfully created!');
