// Create Order Line Items and Stock Transactions

List<Order_Line_Item__c> lineItems = new List<Order_Line_Item__c>();
List<Stock_Transaction__c> transactions = new List<Stock_Transaction__c>();

try {
    // Get existing orders and inventory with warehouse info
    List<Order__c> orders = [SELECT Id, Warehouse__c, Status__c FROM Order__c ORDER BY CreatedDate ASC];
    List<Inventory__c> inventory = [SELECT Id, Product__c, Warehouse__c FROM Inventory__c LIMIT 50];
    
    System.debug('=== CREATING ORDER LINE ITEMS ===');
    System.debug('Orders: ' + orders.size() + ', Inventory: ' + inventory.size());
    System.debug('');
    
    // Create 2-3 line items per order from matching warehouse
    for (Order__c order : orders) {
        Integer itemCount = 0;
        for (Inventory__c inv : inventory) {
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
            }
        }
    }
    
    insert lineItems;
    System.debug('✅ Created ' + lineItems.size() + ' Order Line Items');
    
} catch (DmlException e) {
    System.debug('❌ Order Line Items error: ' + e.getMessage());
}

System.debug('');

// Create Stock Transactions with proper handling for Transfer type
try {
    List<Inventory__c> allInv = [SELECT Id, Warehouse__c FROM Inventory__c LIMIT 50];
    List<Warehouse__c> warehouses = [SELECT Id FROM Warehouse__c LIMIT 5];
    
    System.debug('=== CREATING STOCK TRANSACTIONS ===');
    System.debug('');
    
    // In Transaction
    if (allInv.size() > 0) {
        transactions.add(new Stock_Transaction__c(
            Inventory__c = allInv[0].Id,
            Type__c = 'In',
            Quantity__c = 100,
            Notes__c = 'Stock receipt from supplier'
        ));
    }
    
    // Out Transaction
    if (allInv.size() > 1) {
        transactions.add(new Stock_Transaction__c(
            Inventory__c = allInv[1].Id,
            Type__c = 'Out',
            Quantity__c = 25,
            Notes__c = 'Stock issued for sale'
        ));
    }
    
    // Transfer Transaction (requires warehouse fields if they exist)
    if (allInv.size() > 2 && warehouses.size() > 1) {
        Stock_Transaction__c transfer = new Stock_Transaction__c(
            Inventory__c = allInv[2].Id,
            Type__c = 'Transfer',
            Quantity__c = 50,
            Notes__c = 'Inter-warehouse stock transfer'
        );
        // Try to add warehouse fields if they exist
        try {
            transfer.put('Source_Warehouse__c', warehouses[0].Id);
            transfer.put('Destination_Warehouse__c', warehouses[1].Id);
        } catch (Exception e) {
            // Continue if fields don't exist
        }
        transactions.add(transfer);
    }
    
    // Adjustment Transaction
    if (allInv.size() > 3) {
        transactions.add(new Stock_Transaction__c(
            Inventory__c = allInv[3].Id,
            Type__c = 'Adjustment',
            Quantity__c = 15,
            Notes__c = 'Stock count adjustment'
        ));
    }
    
    if (transactions.size() > 0) {
        insert transactions;
        System.debug('✅ Created ' + transactions.size() + ' Stock Transactions');
        System.debug('   Types: In, Out, Transfer, Adjustment');
    }
    
} catch (DmlException e) {
    System.debug('⚠️  Some transactions failed: ' + e.getMessage());
    // Try to insert non-transfer transactions only
    try {
        List<Stock_Transaction__c> safeTx = new List<Stock_Transaction__c>();
        List<Inventory__c> allInv = [SELECT Id FROM Inventory__c LIMIT 50];
        
        if (allInv.size() > 0) safeTx.add(new Stock_Transaction__c(
            Inventory__c = allInv[0].Id, Type__c = 'In', Quantity__c = 100, 
            Notes__c = 'Stock receipt from supplier'));
        if (allInv.size() > 1) safeTx.add(new Stock_Transaction__c(
            Inventory__c = allInv[1].Id, Type__c = 'Out', Quantity__c = 25,
            Notes__c = 'Stock issued for sale'));
        if (allInv.size() > 3) safeTx.add(new Stock_Transaction__c(
            Inventory__c = allInv[3].Id, Type__c = 'Adjustment', Quantity__c = 15,
            Notes__c = 'Stock count adjustment'));
        
        insert safeTx;
        System.debug('✅ Created ' + safeTx.size() + ' Stock Transactions (non-transfer)');
    } catch (DmlException ex) {
        System.debug('⚠️  Failed: ' + ex.getMessage());
    }
}

System.debug('');

// Final Summary
Integer finalOrders = [SELECT COUNT() FROM Order__c];
Integer finalLines = [SELECT COUNT() FROM Order_Line_Item__c];
Integer finalInvoices = [SELECT COUNT() FROM Invoice__c];
Integer finalTx = [SELECT COUNT() FROM Stock_Transaction__c];
Integer finalInv = [SELECT COUNT() FROM Inventory__c];

System.debug('=== FINAL SEED DATA STATUS ===');
System.debug('Orders: ' + finalOrders);
System.debug('Order Line Items: ' + finalLines);
System.debug('Invoices (auto-generated): ' + finalInvoices);
System.debug('Stock Transactions: ' + finalTx);
System.debug('Inventory: ' + finalInv);
System.debug('');
System.debug('✅ SEED DATA DEPLOYMENT COMPLETE');
