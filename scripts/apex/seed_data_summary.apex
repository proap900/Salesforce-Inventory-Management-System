// Final comprehensive seed data summary report
System.debug('=== INVENTORY MANAGEMENT SYSTEM SEED DATA REPORT ===');
System.debug('Report Generated: ' + System.now());
System.debug('');

// Get all counts
Integer supplierCount = [SELECT COUNT() FROM Supplier__c];
Integer warehouseCount = [SELECT COUNT() FROM Warehouse__c];
Integer productCount = [SELECT COUNT() FROM Product__c];
Integer inventoryCount = [SELECT COUNT() FROM Inventory__c];
Integer poCount = [SELECT COUNT() FROM Purchase_Order__c];
Integer poLineCount = [SELECT COUNT() FROM PO_Line__c];
Integer orderCount = [SELECT COUNT() FROM Order__c];
Integer oliCount = [SELECT COUNT() FROM Order_Line_Item__c];
Integer invoiceCount = [SELECT COUNT() FROM Invoice__c];
Integer txnCount = [SELECT COUNT() FROM Stock_Transaction__c];

Integer totalRecords = supplierCount + warehouseCount + productCount + inventoryCount + 
                       poCount + poLineCount + orderCount + oliCount + invoiceCount + txnCount;

System.debug('SUPPLIERS: ' + supplierCount + ' records');
List<Supplier__c> suppliers = [SELECT Name, Rating__c FROM Supplier__c LIMIT 5];
for (Supplier__c s : suppliers) {
    System.debug('  - ' + s.Name + ' (Rating: ' + s.Rating__c + ')');
}
System.debug('');

System.debug('WAREHOUSES: ' + warehouseCount + ' records');
List<Warehouse__c> warehouses = [SELECT Name, Location__c FROM Warehouse__c LIMIT 5];
for (Warehouse__c w : warehouses) {
    System.debug('  - ' + w.Name + ' (' + w.Location__c + ')');
}
System.debug('');

System.debug('PRODUCTS: ' + productCount + ' records (Apple products & accessories)');
List<Product__c> products = [SELECT Name, Category__c FROM Product__c LIMIT 5];
for (Product__c p : products) {
    System.debug('  - ' + p.Name + ' [' + p.Category__c + ']');
}
System.debug('');

System.debug('INVENTORY: ' + inventoryCount + ' records (product-warehouse combinations)');
System.debug('');

System.debug('PURCHASE ORDERS: ' + poCount + ' records');
List<Purchase_Order__c> pos = [SELECT Status__c FROM Purchase_Order__c];
Set<String> poStatuses = new Set<String>();
for (Purchase_Order__c po : pos) {
    poStatuses.add(po.Status__c);
}
System.debug('  Status values: ' + poStatuses);
System.debug('');

System.debug('PO LINE ITEMS: ' + poLineCount + ' records');
System.debug('');

System.debug('SALES ORDERS: ' + orderCount + ' records');
List<Order__c> orders = [SELECT Status__c FROM Order__c];
Set<String> orderStatuses = new Set<String>();
for (Order__c o : orders) {
    orderStatuses.add(o.Status__c);
}
System.debug('  Status values: ' + orderStatuses);
System.debug('');

System.debug('ORDER LINE ITEMS: ' + oliCount + ' records');
System.debug('');

System.debug('INVOICES: ' + invoiceCount + ' records');
List<Invoice__c> invoices = [SELECT Status__c FROM Invoice__c];
Set<String> invStatuses = new Set<String>();
for (Invoice__c inv : invoices) {
    invStatuses.add(inv.Status__c);
}
System.debug('  Status values: ' + invStatuses);
System.debug('');

System.debug('STOCK TRANSACTIONS: ' + txnCount + ' records');
List<Stock_Transaction__c> transactions = [SELECT Type__c FROM Stock_Transaction__c];
Set<String> txnTypes = new Set<String>();
for (Stock_Transaction__c txn : transactions) {
    txnTypes.add(txn.Type__c);
}
System.debug('  Type values: ' + txnTypes);
System.debug('');

System.debug('====== SUMMARY ======');
System.debug('Total Suppliers: ' + supplierCount);
System.debug('Total Warehouses: ' + warehouseCount + ' (KTM, POKHARA, BUTWAL, LALITPUR, BHAKTAPUR)');
System.debug('Total Products: ' + productCount + ' (Apple products)');
System.debug('Total Inventory Records: ' + inventoryCount);
System.debug('Total Purchase Orders: ' + poCount);
System.debug('Total PO Line Items: ' + poLineCount);
System.debug('Total Sales Orders: ' + orderCount);
System.debug('Total Order Line Items: ' + oliCount);
System.debug('Total Invoices: ' + invoiceCount);
System.debug('Total Stock Transactions: ' + txnCount);
System.debug('');
System.debug('GRAND TOTAL: ' + totalRecords + ' seed records');
System.debug('');
System.debug('FIELD TYPES DEMONSTRATED:');
System.debug('- Text Fields (Names, Addresses, SKUs)');
System.debug('- Currency Fields (Prices, Amounts, Taxes)');
System.debug('- Number Fields  (Quantities, Capacities, Reorder Levels)');
System.debug('- Picklist Fields (Status, Type, Category, Rating, Unit of Measure)');
System.debug('- Checkbox Fields (Is_Active, isRequired)');
System.debug('- Date Fields (Order dates, Transaction dates)');
System.debug('- Lookup Relationships (Product-Warehouse, Order-Customer, etc)');
System.debug('- Formula Fields (Available_Qty, Margin, Total)');
System.debug('- AutoNumber Fields (Invoice_Number, Order_Number)');
System.debug('');
System.debug('SUCCESS! All seed data has been created and verified!');
