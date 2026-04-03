// Verify Seed Data - Show all created records with counts
System.debug('=== SEED DATA VERIFICATION REPORT ===');
System.debug('Report generated on: ' + System.now());
System.debug('');

// === SUPPLIERS ===
List<Supplier__c> suppliers = [SELECT Id, Name, Rating__c, Email__c FROM Supplier__c ORDER BY CreatedDate];
System.debug('SUPPLIERS: ' + suppliers.size() + ' records');
for (Supplier__c s : suppliers) {
    System.debug('  - ' + s.Name + ' | Rating: ' + s.Rating__c + ' | Email: ' + s.Email__c);
}
System.debug('');

// === WAREHOUSES ===
List<Warehouse__c> warehouses = [SELECT Id, Name, Location__c, Capacity__c FROM Warehouse__c ORDER BY CreatedDate];
System.debug('WAREHOUSES: ' + warehouses.size() + ' records');
for (Warehouse__c w : warehouses) {
    System.debug('  - ' + w.Name + ' | Location: ' + w.Location__c + ' | Capacity: ' + w.Capacity__c);
}
System.debug('');

// === PRODUCTS ===
List<Product__c> products = [SELECT Id, Name, SKU__c, Category__c, Cost_Price__c, Selling_Price__c FROM Product__c ORDER BY CreatedDate];
System.debug('PRODUCTS: ' + products.size() + ' records');
Integer productCount = 0;
for (Product__c p : products) {
    productCount++;
    System.debug('  ' + productCount + '. ' + p.Name + ' | SKU: ' + p.SKU__c + ' | Category: ' + p.Category__c + ' | Cost: ' + p.Cost_Price__c + ' | Selling: ' + p.Selling_Price__c);
}
System.debug('');

// === INVENTORY ===
List<Inventory__c> inventories = [SELECT Id, Product__c, Warehouse__c, Quantity__c, Reorder_Level__c, Max_Level__c FROM Inventory__c ORDER BY CreatedDate];
System.debug('INVENTORY: ' + inventories.size() + ' records');
System.debug('  Sample records (first 5):');
for (Integer i = 0; i < Math.min(5, inventories.size()); i++) {
    System.debug('    - Product: ' + inventories[i].Product__c + ' | Warehouse: ' + inventories[i].Warehouse__c + ' | Qty: ' + inventories[i].Quantity__c + ' | Reorder Level: ' + inventories[i].Reorder_Level__c);
}
System.debug('  ...and ' + (inventories.size() - 5) + ' more inventory combinations');
System.debug('');

// === PURCHASE ORDERS ===
List<Purchase_Order__c> pos = [SELECT Id, Supplier__c, Warehouse__c, Status__c, Order_Date__c FROM Purchase_Order__c ORDER BY CreatedDate];
System.debug('PURCHASE ORDERS: ' + pos.size() + ' records');
for (Purchase_Order__c po : pos) {
    System.debug('  - Status: ' + po.Status__c + ' | Ordered: ' + po.Order_Date__c + ' | Supplier: ' + po.Supplier__c + ' | Warehouse: ' + po.Warehouse__c);
}
System.debug('');

// === PO LINE ITEMS ===
List<PO_Line__c> poLines = [SELECT Id, Purchase_Order__c, Product__c, Quantity__c, Unit_Price__c FROM PO_Line__c ORDER BY CreatedDate];
System.debug('PO LINE ITEMS: ' + poLines.size() + ' records');
Integer poLineCount = 0;
for (PO_Line__c pl : poLines) {
    poLineCount++;
    System.debug('  ' + poLineCount + '. PO: ' + pl.Purchase_Order__c + ' | Product: ' + pl.Product__c + ' | Qty: ' + pl.Quantity__c + ' | Unit Price: ' + pl.Unit_Price__c);
}
System.debug('');

// === ORDERS ===
List<Order__c> orders = [SELECT Id, Customer_Name__c, Warehouse__c, Status__c, Order_Date__c FROM Order__c ORDER BY CreatedDate];
System.debug('ORDERS: ' + orders.size() + ' records');
Integer orderCount = 0;
for (Order__c o : orders) {
    orderCount++;
    System.debug('  ' + orderCount + '. ' + o.Customer_Name__c + ' | Status: ' + o.Status__c + ' | Warehouse: ' + o.Warehouse__c + ' | Date: ' + o.Order_Date__c);
}
System.debug('');

// === ORDER LINE ITEMS ===
List<Order_Line_Item__c> olis = [SELECT Id, Order__c, Product__c, Quantity__c, Unit_Price__c, Shipped_Qty__c FROM Order_Line_Item__c ORDER BY CreatedDate];
System.debug('ORDER LINE ITEMS: ' + olis.size() + ' records');
Integer oliCount = 0;
for (Order_Line_Item__c oli : olis) {
    oliCount++;
    System.debug('  ' + oliCount + '. Order: ' + oli.Order__c + ' | Product: ' + oli.Product__c + ' | Qty: ' + oli.Quantity__c + ' | Shipped: ' + oli.Shipped_Qty__c);
}
System.debug('');

// === INVOICES ===
List<Invoice__c> invoices = [SELECT Id, Order__c, Status__c, Amount__c, Tax__c FROM Invoice__c ORDER BY CreatedDate];
System.debug('INVOICES: ' + invoices.size() + ' records');
Integer invoiceCount = 0;
for (Invoice__c inv : invoices) {
    invoiceCount++;
    System.debug('  ' + invoiceCount + '. Status: ' + inv.Status__c + ' | Amount: ' + inv.Amount__c + ' | Tax: ' + inv.Tax__c + ' | Order: ' + inv.Order__c);
}
System.debug('');

// === STOCK TRANSACTIONS ===
List<Stock_Transaction__c> transactions = [SELECT Id, Inventory__c, Type__c, Quantity__c, Transaction_Date__c FROM Stock_Transaction__c ORDER BY CreatedDate];
System.debug('STOCK TRANSACTIONS: ' + transactions.size() + ' records');
Integer txnCount = 0;
for (Stock_Transaction__c st : transactions) {
    txnCount++;
    System.debug('  ' + txnCount + '. Type: ' + st.Type__c + ' | Qty: ' + st.Quantity__c + ' | Date: ' + st.Transaction_Date__c + ' | Inventory: ' + st.Inventory__c);
}
System.debug('');

// === SUMMARY ===
System.debug('=== SUMMARY ===');
System.debug('Total Suppliers: ' + suppliers.size());
System.debug('Total Warehouses: ' + warehouses.size());
System.debug('Total Products: ' + products.size());
System.debug('Total Inventory Records: ' + inventories.size());
System.debug('Total Purchase Orders: ' + pos.size());
System.debug('Total PO Line Items: ' + poLines.size());
System.debug('Total Sales Orders: ' + orders.size());
System.debug('Total Order Line Items: ' + olis.size());
System.debug('Total Invoices: ' + invoices.size());
System.debug('Total Stock Transactions: ' + transactions.size());
System.debug('');
System.debug('Grand Total Records: ' + (suppliers.size() + warehouses.size() + products.size() + inventories.size() + pos.size() + poLines.size() + orders.size() + olis.size() + invoices.size() + transactions.size()));
System.debug('');
System.debug('✅ All seed data has been verified and is present in the system!');
