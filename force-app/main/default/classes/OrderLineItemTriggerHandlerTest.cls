/**
 * @description Test class for OrderLineItemTriggerHandler
 */
@isTest
public class OrderLineItemTriggerHandlerTest {
    
    @testSetup
    static void setupTestData() {
        // Create test warehouse
        Warehouse__c warehouse = new Warehouse__c(
            Name = 'Test Warehouse',
            Location__c = 'Test Location'
        );
        insert warehouse;

        // Create test product
        Product__c product = new Product__c(
            Name = 'Test Product',
            SKU__c = 'SKU001',
            Category__c = 'Electronics',
            Selling_Price__c = 100,
            Cost_Price__c = 50
        );
        insert product;

        // Create test inventory
        Inventory__c inventory = new Inventory__c(
            Name = 'INV-001',
            Product__c = product.Id,
            Warehouse__c = warehouse.Id,
            Quantity__c = 100,
            Available_Qty__c = 80,
            Reorder_Level__c = 10
        );
        insert inventory;

        // Create test order
        Order__c order = new Order__c(
            Name = 'ORD-001',
            Order_Number__c = 'ORD001',
            Customer_Name__c = 'Test Customer',
            Customer_Email__c = 'customer@test.com',
            Order_Date__c = System.today(),
            Status__c = 'Pending',
            Total_Amount__c = 0
        );
        insert order;
    }

    @isTest
    static void testCreateOrderLineItem() {
        Product__c product = [SELECT Id FROM Product__c LIMIT 1];
        Order__c order = [SELECT Id FROM Order__c LIMIT 1];

        Order_Line_Item__c lineItem = new Order_Line_Item__c(
            Order__c = order.Id,
            Product__c = product.Id,
            Unit_Price__c = 100,
            Quantity__c = 5
        );

        Test.startTest();
        insert lineItem;
        Test.stopTest();

        Order_Line_Item__c insertedItem = [SELECT Id, Total__c FROM Order_Line_Item__c WHERE Id = :lineItem.Id];
        System.assertNotEquals(null, insertedItem.Id);
    }

    @isTest
    static void testReserveInventoryOnLineItemCreate() {
        Product__c product = [SELECT Id FROM Product__c LIMIT 1];
        Inventory__c inventory = [SELECT Id, Reserved_Qty__c FROM Inventory__c LIMIT 1];
        Order__c order = [SELECT Id FROM Order__c LIMIT 1];

        Decimal initialReserved = inventory.Reserved_Qty__c;

        Order_Line_Item__c lineItem = new Order_Line_Item__c(
            Order__c = order.Id,
            Product__c = product.Id,
            Unit_Price__c = 100,
            Quantity__c = 10
        );

        Test.startTest();
        insert lineItem;
        Test.stopTest();

        Inventory__c updatedInv = [SELECT Reserved_Qty__c FROM Inventory__c WHERE Id = :inventory.Id];
        System.assertEquals(initialReserved + 10, updatedInv.Reserved_Qty__c);
    }

    @isTest
    static void testUpdateLineItemQuantity() {
        Product__c product = [SELECT Id FROM Product__c LIMIT 1];
        Inventory__c inventory = [SELECT Id, Reserved_Qty__c FROM Inventory__c LIMIT 1];
        Order__c order = [SELECT Id FROM Order__c LIMIT 1];

        Order_Line_Item__c lineItem = new Order_Line_Item__c(
            Order__c = order.Id,
            Product__c = product.Id,
            Unit_Price__c = 100,
            Quantity__c = 5
        );
        insert lineItem;

        Decimal reservedAfterInsert = 0;
        for (Inventory__c inv : [SELECT Reserved_Qty__c FROM Inventory__c WHERE Id = :inventory.Id]) {
            reservedAfterInsert = inv.Reserved_Qty__c;
        }

        lineItem.Quantity__c = 8;

        Test.startTest();
        update lineItem;
        Test.stopTest();

        Inventory__c updatedInv = [SELECT Reserved_Qty__c FROM Inventory__c WHERE Id = :inventory.Id];
        System.assertEquals(reservedAfterInsert + 3, updatedInv.Reserved_Qty__c);
    }

    @isTest
    static void testCalculateLineItemTotal() {
        Product__c product = [SELECT Id FROM Product__c LIMIT 1];
        Order__c order = [SELECT Id FROM Order__c LIMIT 1];

        Order_Line_Item__c lineItem = new Order_Line_Item__c(
            Order__c = order.Id,
            Product__c = product.Id,
            Unit_Price__c = 100,
            Quantity__c = 5
        );

        Test.startTest();
        insert lineItem;
        Test.stopTest();

        Order_Line_Item__c result = [SELECT Total__c FROM Order_Line_Item__c WHERE Id = :lineItem.Id];
        System.assertEquals(500, result.Total__c);
    }

    @isTest
    static void testMultipleLineItems() {
        Product__c product = [SELECT Id FROM Product__c LIMIT 1];
        Order__c order = [SELECT Id FROM Order__c LIMIT 1];

        List<Order_Line_Item__c> lineItems = new List<Order_Line_Item__c>();
        for (Integer i = 0; i < 5; i++) {
            lineItems.add(new Order_Line_Item__c(
                Order__c = order.Id,
                Product__c = product.Id,
                Unit_Price__c = 100,
                Quantity__c = 5 + i
            ));
        }

        Test.startTest();
        insert lineItems;
        Test.stopTest();

        List<Order_Line_Item__c> result = [SELECT Id FROM Order_Line_Item__c WHERE Order__c = :order.Id];
        System.assertEquals(5, result.size());
    }

    @isTest
    static void testInsufficientInventory() {
        Product__c product = [SELECT Id FROM Product__c LIMIT 1];
        Inventory__c inventory = [SELECT Id FROM Inventory__c LIMIT 1];
        Order__c order = [SELECT Id FROM Order__c LIMIT 1];

        Order_Line_Item__c lineItem = new Order_Line_Item__c(
            Order__c = order.Id,
            Product__c = product.Id,
            Unit_Price__c = 100,
            Quantity__c = 500 // Request more than available
        );

        Test.startTest();
        insert lineItem;
        Test.stopTest();

        List<Order_Line_Item__c> result = [SELECT Id FROM Order_Line_Item__c WHERE Id = :lineItem.Id];
        System.assertEquals(1, result.size()); // Item should still be created, validation happens elsewhere
    }

    @isTest
    static void testLineItemDeletion() {
        Product__c product = [SELECT Id FROM Product__c LIMIT 1];
        Inventory__c inventory = [SELECT Id, Reserved_Qty__c FROM Inventory__c LIMIT 1];
        Order__c order = [SELECT Id FROM Order__c LIMIT 1];

        Order_Line_Item__c lineItem = new Order_Line_Item__c(
            Order__c = order.Id,
            Product__c = product.Id,
            Unit_Price__c = 100,
            Quantity__c = 10
        );
        insert lineItem;

        Decimal reservedAfterInsert = inventory.Reserved_Qty__c + 10;

        Test.startTest();
        delete lineItem;
        Test.stopTest();

        Inventory__c updatedInv = [SELECT Reserved_Qty__c FROM Inventory__c WHERE Id = :inventory.Id];
        System.assertEquals(inventory.Reserved_Qty__c, updatedInv.Reserved_Qty__c);
    }

    @isTest
    static void testZeroQuantity() {
        Product__c product = [SELECT Id FROM Product__c LIMIT 1];
        Order__c order = [SELECT Id FROM Order__c LIMIT 1];

        Order_Line_Item__c lineItem = new Order_Line_Item__c(
            Order__c = order.Id,
            Product__c = product.Id,
            Unit_Price__c = 100,
            Quantity__c = 0
        );

        Test.startTest();
        insert lineItem;
        Test.stopTest();

        Order_Line_Item__c result = [SELECT Total__c FROM Order_Line_Item__c WHERE Id = :lineItem.Id];
        System.assertEquals(0, result.Total__c);
    }

    @isTest
    static void testBatchLineItemCreation() {
        Product__c product = [SELECT Id FROM Product__c LIMIT 1];
        Order__c order = [SELECT Id FROM Order__c LIMIT 1];

        List<Order_Line_Item__c> lineItems = new List<Order_Line_Item__c>();
        for (Integer i = 0; i < 20; i++) {
            lineItems.add(new Order_Line_Item__c(
                Order__c = order.Id,
                Product__c = product.Id,
                Unit_Price__c = 100,
                Quantity__c = 1
            ));
        }

        Test.startTest();
        insert lineItems;
        Test.stopTest();

        List<Order_Line_Item__c> result = [SELECT Id FROM Order_Line_Item__c WHERE Order__c = :order.Id];
        System.assertEquals(20, result.size());
    }
}
