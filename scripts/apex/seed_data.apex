// Seed Data Script - Inventory Management System
// Creates realistic test data for Apple products and Nepal warehouses

// First, clear any existing data (optional - comment out if needed)
// delete [SELECT Id FROM Warehouse__c];
// delete [SELECT Id FROM Product__c];
// delete [SELECT Id FROM Supplier__c];

System.debug('Starting seed data insertion...');

List<Supplier__c> suppliers = new List<Supplier__c>();
List<Warehouse__c> warehouses = new List<Warehouse__c>();
List<Product__c> products = new List<Product__c>();
List<Inventory__c> inventories = new List<Inventory__c>();
List<Purchase_Order__c> purchaseOrders = new List<Purchase_Order__c>();
List<PO_Line__c> poLines = new List<PO_Line__c>();
List<Order__c> orders = new List<Order__c>();
List<Order_Line_Item__c> orderLineItems = new List<Order_Line_Item__c>();
List<Invoice__c> invoices = new List<Invoice__c>();
List<Stock_Transaction__c> stockTransactions = new List<Stock_Transaction__c>();

// === CREATE SUPPLIERS ===
suppliers.add(new Supplier__c(
    Name = 'Apple Authorized Distributor Nepal',
    Contact_Person__c = 'Rajesh Kumar',
    Email__c = 'rajesh@apples-distributor.com',
    Phone__c = '+977-1-4123456',
    Address__c = 'Kathmandu, Nepal',
    Is_Active__c = true,
    Rating__c = 'Preferred',
    Lead_Time_Days__c = 7
));

suppliers.add(new Supplier__c(
    Name = 'TechHub Electronics',
    Contact_Person__c = 'Priya Sharma',
    Email__c = 'priya@techhub.np',
    Phone__c = '+977-1-5678901',
    Address__c = 'Pokhara, Nepal',
    Is_Active__c = true,
    Rating__c = 'Approved',
    Lead_Time_Days__c = 5
));

suppliers.add(new Supplier__c(
    Name = 'Digital World Store',
    Contact_Person__c = 'Anish Gupta',
    Email__c = 'anish@digitalworld.com',
    Phone__c = '+977-74-234567',
    Address__c = 'Butwal, Nepal',
    Is_Active__c = true,
    Rating__c = 'Approved',
    Lead_Time_Days__c = 6
));

insert suppliers;
System.debug('Inserted ' + suppliers.size() + ' suppliers');

// === CREATE WAREHOUSES ===
warehouses.add(new Warehouse__c(
    Name = 'Kathmandu Main Warehouse',
    Location__c = 'KTM',
    Capacity__c = 10000,
    Is_Active__c = true
));

warehouses.add(new Warehouse__c(
    Name = 'Pokhara Distribution Center',
    Location__c = 'POKHARA',
    Capacity__c = 5000,
    Is_Active__c = true
));

warehouses.add(new Warehouse__c(
    Name = 'Butwal Regional Hub',
    Location__c = 'BUTWAL',
    Capacity__c = 3000,
    Is_Active__c = true
));

warehouses.add(new Warehouse__c(
    Name = 'Lalitpur Service Center',
    Location__c = 'LALITPUR',
    Capacity__c = 2000,
    Is_Active__c = true
));

warehouses.add(new Warehouse__c(
    Name = 'Bhaktapur Tech Hub',
    Location__c = 'BHAKTAPUR',
    Capacity__c = 1500,
    Is_Active__c = true
));

insert warehouses;
System.debug('Inserted ' + warehouses.size() + ' warehouses');

products.add(new Product__c(
    Name = 'MacBook Pro 16 inch M3 Max',
    SKU__c = 'APP-16000101',
    Category__c = 'Finished',
    Description__c = 'Professional laptop with Apple M3 Max chip, 16-core GPU, 36GB memory',
    Cost_Price__c = 130000,
    Selling_Price__c = 165000,
    Unit_of_Measure__c = 'Each',
    Is_Active__c = true
));

products.add(new Product__c(
    Name = 'iPhone 15 Pro Max',
    SKU__c = 'APP-15000102',
    Category__c = 'Finished',
    Description__c = 'Latest iPhone with A17 Pro chip, titanium design, 256GB storage',
    Cost_Price__c = 45000,
    Selling_Price__c = 55000,
    Unit_of_Measure__c = 'Each',
    Is_Active__c = true
));

products.add(new Product__c(
    Name = 'iPad Pro 12.9 inch',
    SKU__c = 'APP-10300001',
    Category__c = 'Finished',
    Description__c = 'iPad Pro with M2 chip, XDR display, 128GB storage',
    Cost_Price__c = 55000,
    Selling_Price__c = 68000,
    Unit_of_Measure__c = 'Each',
    Is_Active__c = true
));

products.add(new Product__c(
    Name = 'Apple Watch Series 9',
    SKU__c = 'APP-10400001',
    Category__c = 'Finished',
    Description__c = 'Apple Watch Series 9, 45mm, Always-On Retina display, fitness tracking',
    Cost_Price__c = 15000,
    Selling_Price__c = 19000,
    Unit_of_Measure__c = 'Each',
    Is_Active__c = true
));

products.add(new Product__c(
    Name = 'AirPods Pro Gen 2',
    SKU__c = 'APP-10500001',
    Category__c = 'Finished',
    Description__c = 'AirPods Pro with Active Noise Cancellation, Spatial Audio, 6-hour battery',
    Cost_Price__c = 8000,
    Selling_Price__c = 10500,
    Unit_of_Measure__c = 'Each',
    Is_Active__c = true
));

products.add(new Product__c(
    Name = 'iMac 24 inch M3',
    SKU__c = 'APP-10600001',
    Category__c = 'Finished',
    Description__c = 'iMac 24 inch with M3 chip, 8-core GPU, 256GB SSD, 8GB memory',
    Cost_Price__c = 75000,
    Selling_Price__c = 95000,
    Unit_of_Measure__c = 'Each',
    Is_Active__c = true
));

products.add(new Product__c(
    Name = 'Mac Mini M2',
    SKU__c = 'APP-10700001',
    Category__c = 'Finished',
    Description__c = 'Mac Mini with M2 chip, 8GB memory, 256GB SSD storage',
    Cost_Price__c = 30000,
    Selling_Price__c = 38000,
    Unit_of_Measure__c = 'Each',
    Is_Active__c = true
));

products.add(new Product__c(
    Name = 'Apple TV 4K',
    SKU__c = 'APP-10800001',
    Category__c = 'Finished',
    Description__c = 'Apple TV 4K with A15 chip, Dolby Vision, 64GB storage',
    Cost_Price__c = 12000,
    Selling_Price__c = 15000,
    Unit_of_Measure__c = 'Each',
    Is_Active__c = true
));

products.add(new Product__c(
    Name = 'Lightning to USB-C Cable',
    SKU__c = 'APP-10900001',
    Category__c = 'Parts',
    Description__c = 'Official Apple Lightning to USB-C cable, 1 meter',
    Cost_Price__c = 800,
    Selling_Price__c = 1200,
    Unit_of_Measure__c = 'Each',
    Is_Active__c = true
));

products.add(new Product__c(
    Name = 'USB-C Power Adapter 140W',
    SKU__c = 'APP-11000001',
    Category__c = 'Parts',
    Description__c = 'Apple 140W USB-C Power Adapter for MacBook Pro',
    Cost_Price__c = 3000,
    Selling_Price__c = 4200,
    Unit_of_Measure__c = 'Each',
    Is_Active__c = true
));

insert products;
System.debug('Inserted ' + products.size() + ' products');

// === CREATE INVENTORY RECORDS ===
List<Warehouse__c> warehouseList = [SELECT Id, Name FROM Warehouse__c];
for (Product__c prod : products) {
    for (Warehouse__c warehouse : warehouseList) {
        Integer baseQty = 0;
        if (prod.SKU__c.contains('MACBOOK') || prod.SKU__c.contains('IMAC')) {
            baseQty = 15;
        } else if (prod.SKU__c.contains('IPAD') || prod.SKU__c.contains('MINI')) {
            baseQty = 25;
        } else if (prod.SKU__c.contains('IPHONE')) {
            baseQty = 40;
        } else if (prod.SKU__c.contains('AIRPODS') || prod.SKU__c.contains('WATCH')) {
            baseQty = 50;
        } else if (prod.SKU__c.contains('CABLE') || prod.SKU__c.contains('ADAPTER')) {
            baseQty = 100;
        } else {
            baseQty = 20;
        }
        
        Integer variableQty = Math.mod(warehouseList.indexOf(warehouse) + 1, 5) * 5;
        Integer finalQty = baseQty + variableQty;
        
        inventories.add(new Inventory__c(
            Product__c = prod.Id,
            Warehouse__c = warehouse.Id,
            Quantity__c = finalQty,
            Reserved_Qty__c = 0,
            Reorder_Level__c = Math.max(5, finalQty / 4),
            Max_Level__c = finalQty * 2,
            Last_Count_Date__c = System.today()
        ));
    }
}
insert inventories;
System.debug('Inserted ' + inventories.size() + ' inventory records');

// === CREATE PURCHASE ORDERS ===
List<Supplier__c> supplierList = [SELECT Id, Name FROM Supplier__c];
List<Product__c> productList = [SELECT Id, Name, SKU__c, Cost_Price__c FROM Product__c];

Supplier__c mainSupplier = supplierList[0];
Warehouse__c mainWarehouse = warehouseList[0];

purchaseOrders.add(new Purchase_Order__c(
    Supplier__c = mainSupplier.Id,
    Warehouse__c = mainWarehouse.Id,
    Order_Date__c = System.today().addDays(-30),
    Expected_Date__c = System.today().addDays(-10),
    Status__c = 'Received'
));

purchaseOrders.add(new Purchase_Order__c(
    Supplier__c = supplierList[1].Id,
    Warehouse__c = warehouseList[1].Id,
    Order_Date__c = System.today().addDays(-15),
    Expected_Date__c = System.today().addDays(5),
    Status__c = 'Approved'
));

purchaseOrders.add(new Purchase_Order__c(
    Supplier__c = supplierList[2].Id,
    Warehouse__c = warehouseList[2].Id,
    Order_Date__c = System.today(),
    Expected_Date__c = System.today().addDays(7),
    Status__c = 'Submitted'
));

insert purchaseOrders;
System.debug('Inserted ' + purchaseOrders.size() + ' purchase orders');

// === CREATE PO LINE ITEMS ===
List<Purchase_Order__c> poList = [SELECT Id FROM Purchase_Order__c];

// PO 1 - Received (2 items)
poLines.add(new PO_Line__c(
    Purchase_Order__c = poList[0].Id,
    Product__c = productList[0].Id,
    Quantity__c = 10,
    Unit_Price__c = 130000,
    Received_Qty__c = 10
));

poLines.add(new PO_Line__c(
    Purchase_Order__c = poList[0].Id,
    Product__c = productList[1].Id,
    Quantity__c = 20,
    Unit_Price__c = 45000,
    Received_Qty__c = 20
));

// PO 2 - Approved (3 items)
poLines.add(new PO_Line__c(
    Purchase_Order__c = poList[1].Id,
    Product__c = productList[2].Id,
    Quantity__c = 15,
    Unit_Price__c = 55000,
    Received_Qty__c = 0
));

poLines.add(new PO_Line__c(
    Purchase_Order__c = poList[1].Id,
    Product__c = productList[3].Id,
    Quantity__c = 30,
    Unit_Price__c = 15000,
    Received_Qty__c = 0
));

poLines.add(new PO_Line__c(
    Purchase_Order__c = poList[1].Id,
    Product__c = productList[4].Id,
    Quantity__c = 50,
    Unit_Price__c = 8000,
    Received_Qty__c = 0
));

// PO 3 - Submitted (2 items)
poLines.add(new PO_Line__c(
    Purchase_Order__c = poList[2].Id,
    Product__c = productList[5].Id,
    Quantity__c = 8,
    Unit_Price__c = 75000,
    Received_Qty__c = 0
));

poLines.add(new PO_Line__c(
    Purchase_Order__c = poList[2].Id,
    Product__c = productList[6].Id,
    Quantity__c = 12,
    Unit_Price__c = 30000,
    Received_Qty__c = 0
));

insert poLines;
System.debug('Inserted ' + poLines.size() + ' PO line items');

System.debug('=== PHASE 1 SEED DATA INSERTION COMPLETE ===');
System.debug('Summary:');
System.debug('- Suppliers: ' + suppliers.size());
System.debug('- Warehouses: ' + warehouses.size());
System.debug('- Products: ' + products.size());
System.debug('- Inventory Records: ' + inventories.size());
System.debug('- Purchase Orders: ' + purchaseOrders.size());
System.debug('- PO Line Items: ' + poLines.size());

System.debug('\nBase data (Suppliers, Warehouses, Products, Inventory) has been successfully created.');
System.debug('Run seed_data_phase2.apex separately to create Orders, Invoices, and Stock Transactions.');
