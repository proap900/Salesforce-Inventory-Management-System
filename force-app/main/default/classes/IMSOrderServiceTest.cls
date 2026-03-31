/**
 * @description Test class for IMSOrderService
 */
@isTest
public class IMSOrderServiceTest {
    
    @testSetup
    static void setupTestData() {
        // Create test customer
        Account customer = new Account(Name = 'Test Customer');
        insert customer;

        // Create test product
        Product__c product = new Product__c(
            Name = 'Test Product',
            SKU__c = 'SKU001',
            Category__c = 'Electronics',
            Selling_Price__c = 100,
            Cost_Price__c = 50
        );
        insert product;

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
    static void testGetOrderLineItems() {
        Product__c product = [SELECT Id FROM Product__c LIMIT 1];
        Order__c order = [SELECT Id FROM Order__c LIMIT 1];

        Order_Line_Item__c lineItem = new Order_Line_Item__c(
            Order__c = order.Id,
            Product__c = product.Id,
            Unit_Price__c = 100,
            Quantity__c = 5,
            Shipped_Qty__c = 0
        );
        insert lineItem;

        Test.startTest();
        List<Order_Line_Item__c> result = IMSOrderService.getOrderLineItems(order.Id);
        Test.stopTest();

        System.assertEquals(1, result.size());
        System.assertEquals(lineItem.Id, result[0].Id);
    }

    @isTest
    static void testGetOrderLineItemsMultiple() {
        Product__c product = [SELECT Id FROM Product__c LIMIT 1];
        Order__c order = [SELECT Id FROM Order__c LIMIT 1];

        List<Order_Line_Item__c> lineItems = new List<Order_Line_Item__c>();
        for (Integer i = 0; i < 5; i++) {
            lineItems.add(new Order_Line_Item__c(
                Order__c = order.Id,
                Product__c = product.Id,
                Unit_Price__c = 100,
                Quantity__c = 5 + i,
                Shipped_Qty__c = 0
            ));
        }
        insert lineItems;

        Test.startTest();
        List<Order_Line_Item__c> result = IMSOrderService.getOrderLineItems(order.Id);
        Test.stopTest();

        System.assertEquals(5, result.size());
    }

    @isTest
    static void testGetOrderLineItemsEmptyOrder() {
        Order__c order = [SELECT Id FROM Order__c LIMIT 1];

        Test.startTest();
        List<Order_Line_Item__c> result = IMSOrderService.getOrderLineItems(order.Id);
        Test.stopTest();

        System.assertEquals(0, result.size());
    }

    @isTest
    static void testIncrementShippedQuantity() {
        Product__c product = [SELECT Id FROM Product__c LIMIT 1];
        Order__c order = [SELECT Id FROM Order__c LIMIT 1];

        Order_Line_Item__c lineItem = new Order_Line_Item__c(
            Order__c = order.Id,
            Product__c = product.Id,
            Unit_Price__c = 100,
            Quantity__c = 10,
            Shipped_Qty__c = 0
        );
        insert lineItem;

        Test.startTest();
        IMSOrderService.incrementShippedQuantity(lineItem.Id, 5);
        Test.stopTest();

        Order_Line_Item__c result = [SELECT Shipped_Qty__c FROM Order_Line_Item__c WHERE Id = :lineItem.Id];
        System.assertEquals(5, result.Shipped_Qty__c);
    }

    @isTest
    static void testIncrementShippedQuantityMultipleTimes() {
        Product__c product = [SELECT Id FROM Product__c LIMIT 1];
        Order__c order = [SELECT Id FROM Order__c LIMIT 1];

        Order_Line_Item__c lineItem = new Order_Line_Item__c(
            Order__c = order.Id,
            Product__c = product.Id,
            Unit_Price__c = 100,
            Quantity__c = 20,
            Shipped_Qty__c = 5
        );
        insert lineItem;

        Test.startTest();
        IMSOrderService.incrementShippedQuantity(lineItem.Id, 3);
        Test.stopTest();

        Order_Line_Item__c result = [SELECT Shipped_Qty__c FROM Order_Line_Item__c WHERE Id = :lineItem.Id];
        System.assertEquals(8, result.Shipped_Qty__c);
    }

   @isTest
    static void testDecrementShippedQuantity() {
        Product__c product = [SELECT Id FROM Product__c LIMIT 1];
        Order__c order = [SELECT Id FROM Order__c LIMIT 1];

        Order_Line_Item__c lineItem = new Order_Line_Item__c(
            Order__c = order.Id,
            Product__c = product.Id,
            Unit_Price__c = 100,
            Quantity__c = 10,
            Shipped_Qty__c = 5
        );
        insert lineItem;

        Test.startTest();
        IMSOrderService.decrementShippedQuantity(lineItem.Id, 2);
        Test.stopTest();

        Order_Line_Item__c result = [SELECT Shipped_Qty__c FROM Order_Line_Item__c WHERE Id = :lineItem.Id];
        System.assertEquals(3, result.Shipped_Qty__c);
    }

    @isTest
    static void testDecrementShippedQuantityToZero() {
        Product__c product = [SELECT Id FROM Product__c LIMIT 1];
        Order__c order = [SELECT Id FROM Order__c LIMIT 1];

        Order_Line_Item__c lineItem = new Order_Line_Item__c(
            Order__c = order.Id,
            Product__c = product.Id,
            Unit_Price__c = 100,
            Quantity__c = 10,
            Shipped_Qty__c = 5
        );
        insert lineItem;

        Test.startTest();
        IMSOrderService.decrementShippedQuantity(lineItem.Id, 5);
        Test.stopTest();

        Order_Line_Item__c result = [SELECT Shipped_Qty__c FROM Order_Line_Item__c WHERE Id = :lineItem.Id];
        System.assertEquals(0, result.Shipped_Qty__c);
    }

    @isTest
    static void testUpdateShippedQuantityDirectly() {
        Product__c product = [SELECT Id FROM Product__c LIMIT 1];
        Order__c order = [SELECT Id FROM Order__c LIMIT 1];

        Order_Line_Item__c lineItem = new Order_Line_Item__c(
            Order__c = order.Id,
            Product__c = product.Id,
            Unit_Price__c = 100,
            Quantity__c = 20,
            Shipped_Qty__c = 0
        );
        insert lineItem;

        Test.startTest();
        IMSOrderService.updateShippedQuantity(lineItem.Id, 15);
        Test.stopTest();

        Order_Line_Item__c result = [SELECT Shipped_Qty__c FROM Order_Line_Item__c WHERE Id = :lineItem.Id];
        System.assertEquals(15, result.Shipped_Qty__c);
    }

    @isTest
    static void testGetOrderLineItemsNullOrderId() {
        Test.startTest();
        List<Order_Line_Item__c> result = IMSOrderService.getOrderLineItems(null);
        Test.stopTest();

        System.assertEquals(0, result.size());
    }

    @isTest
    static void testBatchOperations() {
        Product__c product = [SELECT Id FROM Product__c LIMIT 1];
        Order__c order = [SELECT Id FROM Order__c LIMIT 1];

        List<Order_Line_Item__c> lineItems = new List<Order_Line_Item__c>();
        for (Integer i = 0; i < 10; i++) {
            lineItems.add(new Order_Line_Item__c(
                Order__c = order.Id,
                Product__c = product.Id,
                Unit_Price__c = 100,
                Quantity__c = 10,
                Shipped_Qty__c = 0
            ));
        }
        insert lineItems;

        Test.startTest();
        List<Order_Line_Item__c> result = IMSOrderService.getOrderLineItems(order.Id);
        Test.stopTest();

        System.assertEquals(10, result.size());
    }
}

    @isTest
    static void testGetOrderLineItems() {
        Product__c product = [SELECT Id FROM Product__c LIMIT 1];
        Order__c order = [SELECT Id FROM Order__c LIMIT 1];

        Order_Line__c lineItem = new Order_Line__c(
            Order__c = order.Id,
            Product__c = product.Id,
            Unit_Price__c = 100,
            Quantity__c = 5,
            Shipped_Qty__c = 0
        );
        insert lineItem;

        Test.startTest();
        List<Order_Line__c> result = IMSOrderService.getOrderLineItems(order.Id);
        Test.stopTest();

        System.assertEquals(1, result.size());
        System.assertEquals(lineItem.Id, result[0].Id);
    }

    @isTest
    static void testGetOrderLineItemsMultiple() {
        Product__c product = [SELECT Id FROM Product__c LIMIT 1];
        Order__c order = [SELECT Id FROM Order__c LIMIT 1];

        List<Order_Line__c> lineItems = new List<Order_Line__c>();
        for (Integer i = 0; i < 5; i++) {
            lineItems.add(new Order_Line__c(
                Order__c = order.Id,
                Product__c = product.Id,
                Unit_Price__c = 100,
                Quantity__c = 5 + i,
                Shipped_Qty__c = 0
            ));
        }
        insert lineItems;

        Test.startTest();
        List<Order_Line__c> result = IMSOrderService.getOrderLineItems(order.Id);
        Test.stopTest();

        System.assertEquals(5, result.size());
    }

    @isTest
    static void testGetOrderLineItemsEmptyOrder() {
        Order__c order = [SELECT Id FROM Order__c LIMIT 1];

        Test.startTest();
        List<Order_Line__c> result = IMSOrderService.getOrderLineItems(order.Id);
        Test.stopTest();

        System.assertEquals(0, result.size());
    }

    @isTest
    static void testIncrementShippedQuantity() {
        Product__c product = [SELECT Id FROM Product__c LIMIT 1];
        Order__c order = [SELECT Id FROM Order__c LIMIT 1];

        Order_Line__c lineItem = new Order_Line__c(
            Order__c = order.Id,
            Product__c = product.Id,
            Unit_Price__c = 100,
            Quantity__c = 10,
            Shipped_Qty__c = 0
        );
        insert lineItem;

        Test.startTest();
        IMSOrderService.incrementShippedQuantity(lineItem.Id, 5);
        Test.stopTest();

        Order_Line__c result = [SELECT Shipped_Qty__c FROM Order_Line__c WHERE Id = :lineItem.Id];
        System.assertEquals(5, result.Shipped_Qty__c);
    }

    @isTest
    static void testIncrementShippedQuantityMultipleTimes() {
        Product__c product = [SELECT Id FROM Product__c LIMIT 1];
        Order__c order = [SELECT Id FROM Order__c LIMIT 1];

        Order_Line__c lineItem = new Order_Line__c(
            Order__c = order.Id,
            Product__c = product.Id,
            Unit_Price__c = 100,
            Quantity__c = 20,
            Shipped_Qty__c = 5
        );
        insert lineItem;

        Test.startTest();
        IMSOrderService.incrementShippedQuantity(lineItem.Id, 3);
        Test.stopTest();

        Order_Line__c result = [SELECT Shipped_Qty__c FROM Order_Line__c WHERE Id = :lineItem.Id];
        System.assertEquals(8, result.Shipped_Qty__c);
    }

    @isTest
    static void testDecrementShippedQuantity() {
        Product__c product = [SELECT Id FROM Product__c LIMIT 1];
        Order__c order = [SELECT Id FROM Order__c LIMIT 1];

        Order_Line__c lineItem = new Order_Line__c(
            Order__c = order.Id,
            Product__c = product.Id,
            Unit_Price__c = 100,
            Quantity__c = 10,
            Shipped_Qty__c = 5
        );
        insert lineItem;

        Test.startTest();
        IMSOrderService.decrementShippedQuantity(lineItem.Id, 2);
        Test.stopTest();

        Order_Line__c result = [SELECT Shipped_Qty__c FROM Order_Line__c WHERE Id = :lineItem.Id];
        System.assertEquals(3, result.Shipped_Qty__c);
    }

    @isTest
    static void testDecrementShippedQuantityToZero() {
        Product__c product = [SELECT Id FROM Product__c LIMIT 1];
        Order__c order = [SELECT Id FROM Order__c LIMIT 1];

        Order_Line__c lineItem = new Order_Line__c(
            Order__c = order.Id,
            Product__c = product.Id,
            Unit_Price__c = 100,
            Quantity__c = 10,
            Shipped_Qty__c = 5
        );
        insert lineItem;

        Test.startTest();
        IMSOrderService.decrementShippedQuantity(lineItem.Id, 5);
        Test.stopTest();

        Order_Line__c result = [SELECT Shipped_Qty__c FROM Order_Line__c WHERE Id = :lineItem.Id];
        System.assertEquals(0, result.Shipped_Qty__c);
    }

    @isTest
    static void testUpdateShippedQuantityDirectly() {
        Product__c product = [SELECT Id FROM Product__c LIMIT 1];
        Order__c order = [SELECT Id FROM Order__c LIMIT 1];

        Order_Line__c lineItem = new Order_Line__c(
            Order__c = order.Id,
            Product__c = product.Id,
            Unit_Price__c = 100,
            Quantity__c = 20,
            Shipped_Qty__c = 0
        );
        insert lineItem;

        Test.startTest();
        IMSOrderService.updateShippedQuantity(lineItem.Id, 15);
        Test.stopTest();

        Order_Line__c result = [SELECT Shipped_Qty__c FROM Order_Line__c WHERE Id = :lineItem.Id];
        System.assertEquals(15, result.Shipped_Qty__c);
    }

    @isTest
    static void testUpdateShippedQuantityPartial() {
        Product__c product = [SELECT Id FROM Product__c LIMIT 1];
        Order__c order = [SELECT Id FROM Order__c LIMIT 1];

        Order_Line__c lineItem = new Order_Line__c(
            Order__c = order.Id,
            Product__c = product.Id,
            Unit_Price__c = 100,
            Quantity__c = 20,
            Shipped_Qty__c = 10
        );
        insert lineItem;

        Test.startTest();
        IMSOrderService.updateShippedQuantity(lineItem.Id, 15);
        Test.stopTest();

        Order_Line__c result = [SELECT Shipped_Qty__c FROM Order_Line__c WHERE Id = :lineItem.Id];
        System.assertEquals(15, result.Shipped_Qty__c);
    }

    @isTest
    static void testGetOrderLineItemsNullOrderId() {
        Test.startTest();
        List<Order_Line__c> result = IMSOrderService.getOrderLineItems(null);
        Test.stopTest();

        System.assertEquals(0, result.size());
    }

    @isTest
    static void testBatchOperations() {
        Product__c product = [SELECT Id FROM Product__c LIMIT 1];
        Order__c order = [SELECT Id FROM Order__c LIMIT 1];

        List<Order_Line__c> lineItems = new List<Order_Line__c>();
        for (Integer i = 0; i < 10; i++) {
            lineItems.add(new Order_Line__c(
                Order__c = order.Id,
                Product__c = product.Id,
                Unit_Price__c = 100,
                Quantity__c = 10,
                Shipped_Qty__c = 0
            ));
        }
        insert lineItems;

        Test.startTest();
        List<Order_Line__c> result = IMSOrderService.getOrderLineItems(order.Id);
        Test.stopTest();

        System.assertEquals(10, result.size());
    }
}
