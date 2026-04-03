// Add Order Line Items and Stock Transactions to existing orders

List<Order_Line_Item__c> lineItems = new List<Order_Line_Item__c>();
List<Stock_Transaction__c> transactions = new List<Stock_Transaction__c>();

try {
    // Get existing orders
    List<Order__c> orders = [SELECT Id, Warehouse__c, Status__c FROM Order__c ORDER BY CreatedDate ASC];
    System.debug('=== ADDING ORDER DETAILS ===');
    System.debug('Found ' + orders.size() + ' orders');
    
    // Get inventory for line items
    List<Inventory__c> inventory = [SELECT Id, Product__c, Warehouse__c, Quantity__c FROM Inventory__c LIMIT 50];
    System.debug('Found ' + inventory.size() + ' inventory records');
    System.debug('');
    
    // For each order, add 2-3 line items from its warehouse
    Integer lineItemCount = 0;
    for (Order__c order : orders) {
        Integer itemCount = 0;
        
        for (Inventory__c inv : inventory) {
            // Only add items from order's warehouse, max 3 per order
            if (inv.Warehouse__c == order.Warehouse__c && itemCount < 3) {
                Decimal qty = 5 + itemCount;
                Decimal unitPrice = 50000 + (itemCount * 10000);
                
                Order_Line_Item__c oli = new Order_Line_Item__c(
                    Order__c = order.Id,
                    Product__c = inv.Product__c,
                    Quantity__c = qty,
                    Unit_Price__c = unitPrice,
                    Shipped_Qty__c = order.Status__c == 'Fulfilled' ? qty : 0
                );
                lineItems.add(oli);
                itemCount++;
                lineItemCount++;
            }
        }
    }
    
    if (lineItems.size() > 0) {
        insert lineItems;
        System.debug('✅ Created ' + lineItems.size() + ' Order Line Items');
    }
    
} catch (DmlException e) {
    System.debug('⚠️  Order Line Items error: ' + e.getMessage());
}

System.debug('');

// Create Stock Transactions for inventory movement
try {
    List<Inventory__c> allInventory = [SELECT Id FROM Inventory__c LIMIT 50];
    
    // Create 4 transaction types: In, Out, Transfer, Adjustment
    String[] types = new String[] {'In', 'Out', 'Transfer', 'Adjustment'};
    Integer invIndex = 0;
    
    for (String transType : types) {
        if (invIndex < allInventory.size()) {
            Stock_Transaction__c st = new Stock_Transaction__c(
                Inventory__c = allInventory[invIndex].Id,
                Type__c = transType,
                Quantity__c = 10 + Math.mod(invIndex, 5),
                Notes__c = 'Seed data - ' + transType + ' transaction'
            );
            transactions.add(st);
            invIndex++;
        }
    }
    
    if (transactions.size() > 0) {
        insert transactions;
        System.debug('✅ Created ' + transactions.size() + ' Stock Transactions');
        System.debug('   Types: ' + String.join(types, ', '));
    }
    
} catch (DmlException e) {
    System.debug('⚠️  Stock Transactions error: ' + e.getMessage());
}

System.debug('');

// Final Summary
Integer finalOrders = [SELECT COUNT() FROM Order__c];
Integer finalLines = [SELECT COUNT() FROM Order_Line_Item__c];
Integer finalInvoices = [SELECT COUNT() FROM Invoice__c];
Integer finalTransactions = [SELECT COUNT() FROM Stock_Transaction__c];
Integer finalInventory = [SELECT COUNT() FROM Inventory__c];

System.debug('=== FINAL DATA STATE ===');
System.debug('Orders: ' + finalOrders);
System.debug('Order Line Items: ' + finalLines);
System.debug('Invoices (auto-generated): ' + finalInvoices);
System.debug('Stock Transactions: ' + finalTransactions);
System.debug('Inventory: ' + finalInventory);
System.debug('');
System.debug('✅ COMPLETE SEED DATA DEPLOYED');
System.debug('✅ Invoices will auto-generate from fulfilled orders');
