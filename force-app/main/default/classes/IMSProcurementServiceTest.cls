/**
 * @description Test class for IMSProcurementService
 */
@isTest
public class IMSProcurementServiceTest {
    
    @testSetup
    static void setupTestData() {
        // Create test supplier
        Supplier__c supplier = new Supplier__c(
            Name = 'Test Supplier',
            Contact_Person__c = 'John Doe',
            Email__c = 'supplier@test.com'
        );
        insert supplier;

        // Create test product
        Product__c product = new Product__c(
            Name = 'Test Product',
            SKU__c = 'SKU001',
            Category__c = 'Electronics',
            Selling_Price__c = 100,
            Cost_Price__c = 50
        );
        insert product;

        // Create test purchase order
        Purchase_Order__c po = new Purchase_Order__c(
            Name = 'PO-001',
            Supplier__c = supplier.Id,
            Order_Date__c = System.today(),
            Status__c = 'Draft',
            Total_Amount__c = 0
        );
        insert po;
    }

    @isTest
    static void testGetPOLineItems() {
        Product__c product = [SELECT Id FROM Product__c LIMIT 1];
        Purchase_Order__c po = [SELECT Id FROM Purchase_Order__c LIMIT 1];

        PO_Line__c lineItem = new PO_Line__c(
            Purchase_Order__c = po.Id,
            Product__c = product.Id,
            Unit_Price__c = 50,
            Quantity__c = 10,
            Received_Qty__c = 0
        );
        insert lineItem;

        Test.startTest();
        List<PO_Line__c> result = IMSProcurementService.getPOLineItems(po.Id);
        Test.stopTest();

        System.assertEquals(1, result.size());
        System.assertEquals(lineItem.Id, result[0].Id);
    }

    @isTest
    static void testGetPOLineItemsMultiple() {
        Product__c product = [SELECT Id FROM Product__c LIMIT 1];
        Purchase_Order__c po = [SELECT Id FROM Purchase_Order__c LIMIT 1];

        List<PO_Line__c> lineItems = new List<PO_Line__c>();
        for (Integer i = 0; i < 5; i++) {
            lineItems.add(new PO_Line__c(
                Purchase_Order__c = po.Id,
                Product__c = product.Id,
                Unit_Price__c = 50,
                Quantity__c = 10 + i,
                Received_Qty__c = 0
            ));
        }
        insert lineItems;

        Test.startTest();
        List<PO_Line__c> result = IMSProcurementService.getPOLineItems(po.Id);
        Test.stopTest();

        System.assertEquals(5, result.size());
    }

    @isTest
    static void testGetPOLineItemsEmptyPO() {
        Purchase_Order__c po = [SELECT Id FROM Purchase_Order__c LIMIT 1];

        Test.startTest();
        List<PO_Line__c> result = IMSProcurementService.getPOLineItems(po.Id);
        Test.stopTest();

        System.assertEquals(0, result.size());
    }

    @isTest
    static void testGetPOLineItemsNullPOId() {
        Test.startTest();
        List<PO_Line__c> result = IMSProcurementService.getPOLineItems(null);
        Test.stopTest();

        System.assertEquals(0, result.size());
    }

    @isTest
    static void testGetPOLineItemWithDetails() {
        Product__c product = [SELECT Id, Name, SKU__c FROM Product__c LIMIT 1];
        Purchase_Order__c po = [SELECT Id FROM Purchase_Order__c LIMIT 1];

        PO_Line__c lineItem = new PO_Line__c(
            Purchase_Order__c = po.Id,
            Product__c = product.Id,
            Unit_Price__c = 50,
            Quantity__c = 20,
            Received_Qty__c = 5
        );
        insert lineItem;

        Test.startTest();
        List<PO_Line__c> result = IMSProcurementService.getPOLineItems(po.Id);
        Test.stopTest();

        System.assertEquals(1, result.size());
        System.assertNotEquals(null, result[0].Product__c);
    }

    @isTest
    static void testBatchPOLineItems() {
        Product__c product = [SELECT Id FROM Product__c LIMIT 1];
        Purchase_Order__c po = [SELECT Id FROM Purchase_Order__c LIMIT 1];

        List<PO_Line__c> lineItems = new List<PO_Line__c>();
        for (Integer i = 0; i < 20; i++) {
            lineItems.add(new PO_Line__c(
                Purchase_Order__c = po.Id,
                Product__c = product.Id,
                Unit_Price__c = 50,
                Quantity__c = 5,
                Received_Qty__c = 0
            ));
        }
        insert lineItems;

        Test.startTest();
        List<PO_Line__c> result = IMSProcurementService.getPOLineItems(po.Id);
        Test.stopTest();

        System.assertEquals(20, result.size());
    }

    @isTest
    static void testGetPOLineItemsPartiallyReceived() {
        Product__c product = [SELECT Id FROM Product__c LIMIT 1];
        Purchase_Order__c po = [SELECT Id FROM Purchase_Order__c LIMIT 1];

        List<PO_Line__c> lineItems = new List<PO_Line__c>();
        lineItems.add(new PO_Line__c(
            Purchase_Order__c = po.Id,
            Product__c = product.Id,
            Unit_Price__c = 50,
            Quantity__c = 10,
            Received_Qty__c = 10
        ));
        lineItems.add(new PO_Line__c(
            Purchase_Order__c = po.Id,
            Product__c = product.Id,
            Unit_Price__c = 50,
            Quantity__c = 10,
            Received_Qty__c = 5
        ));
        lineItems.add(new PO_Line__c(
            Purchase_Order__c = po.Id,
            Product__c = product.Id,
            Unit_Price__c = 50,
            Quantity__c = 10,
            Received_Qty__c = 0
        ));
        insert lineItems;

        Test.startTest();
        List<PO_Line__c> result = IMSProcurementService.getPOLineItems(po.Id);
        Test.stopTest();

        System.assertEquals(3, result.size());
    }

    @isTest
    static void testMultiplePOs() {
        Supplier__c supplier = [SELECT Id FROM Supplier__c LIMIT 1];
        Product__c product = [SELECT Id FROM Product__c LIMIT 1];

        Purchase_Order__c po2 = new Purchase_Order__c(
            Name = 'PO-002',
            Supplier__c = supplier.Id,
            Order_Date__c = System.today(),
            Status__c = 'Draft',
            Total_Amount__c = 0
        );
        insert po2;

        Purchase_Order__c po1 = [SELECT Id FROM Purchase_Order__c WHERE Name = 'PO-001'];

        PO_Line__c line1 = new PO_Line__c(
            Purchase_Order__c = po1.Id,
            Product__c = product.Id,
            Unit_Price__c = 50,
            Quantity__c = 10,
            Received_Qty__c = 0
        );
        insert line1;

        PO_Line__c line2 = new PO_Line__c(
            Purchase_Order__c = po2.Id,
            Product__c = product.Id,
            Unit_Price__c = 50,
            Quantity__c = 20,
            Received_Qty__c = 0
        );
        insert line2;

        Test.startTest();
        List<PO_Line__c> po1Lines = IMSProcurementService.getPOLineItems(po1.Id);
        List<PO_Line__c> po2Lines = IMSProcurementService.getPOLineItems(po2.Id);
        Test.stopTest();

        System.assertEquals(1, po1Lines.size());
        System.assertEquals(1, po2Lines.size());
    }
}

        Test.startTest();
        List<PO_Line__c> result = IMSProcurementService.getPOLineItems(po.Id);
        Test.stopTest();

        System.assertEquals(1, result.size());
        System.assertEquals(lineItem.Id, result[0].Id);
    }

    @isTest
    static void testGetPOLineItemsMultiple() {
        Product__c product = [SELECT Id FROM Product__c LIMIT 1];
        Purchase_Order__c po = [SELECT Id FROM Purchase_Order__c LIMIT 1];

        List<PO_Line__c> lineItems = new List<PO_Line__c>();
        for (Integer i = 0; i < 5; i++) {
            lineItems.add(new PO_Line__c(
                Purchase_Order__c = po.Id,
                Product__c = product.Id,
                Unit_Price__c = 50,
                Quantity__c = 10 + i,
                Received_Qty__c = 0
            ));
        }
        insert lineItems;

        Test.startTest();
        List<PO_Line__c> result = IMSProcurementService.getPOLineItems(po.Id);
        Test.stopTest();

        System.assertEquals(5, result.size());
    }

    @isTest
    static void testGetPOLineItemsEmptyPO() {
        Purchase_Order__c po = [SELECT Id FROM Purchase_Order__c LIMIT 1];

        Test.startTest();
        List<PO_Line__c> result = IMSProcurementService.getPOLineItems(po.Id);
        Test.stopTest();

        System.assertEquals(0, result.size());
    }

    @isTest
    static void testGetPOLineItemsNullPOId() {
        Test.startTest();
        List<PO_Line__c> result = IMSProcurementService.getPOLineItems(null);
        Test.stopTest();

        System.assertEquals(0, result.size());
    }

    @isTest
    static void testGetPOLineItemWithDetails() {
        Product__c product = [SELECT Id, Name, SKU__c FROM Product__c LIMIT 1];
        Purchase_Order__c po = [SELECT Id FROM Purchase_Order__c LIMIT 1];

        PO_Line__c lineItem = new PO_Line__c(
            Purchase_Order__c = po.Id,
            Product__c = product.Id,
            Unit_Price__c = 50,
            Quantity__c = 20,
            Received_Qty__c = 5
        );
        insert lineItem;

        Test.startTest();
        List<PO_Line__c> result = IMSProcurementService.getPOLineItems(po.Id);
        Test.stopTest();

        System.assertEquals(1, result.size());
        System.assertNotEquals(null, result[0].Product__c);
    }

    @isTest
    static void testBatchPOLineItems() {
        Product__c product = [SELECT Id FROM Product__c LIMIT 1];
        Purchase_Order__c po = [SELECT Id FROM Purchase_Order__c LIMIT 1];

        List<PO_Line__c> lineItems = new List<PO_Line__c>();
        for (Integer i = 0; i < 20; i++) {
            lineItems.add(new PO_Line__c(
                Purchase_Order__c = po.Id,
                Product__c = product.Id,
                Unit_Price__c = 50,
                Quantity__c = 5,
                Received_Qty__c = 0
            ));
        }
        insert lineItems;

        Test.startTest();
        List<PO_Line__c> result = IMSProcurementService.getPOLineItems(po.Id);
        Test.stopTest();

        System.assertEquals(20, result.size());
    }

    @isTest
    static void testGetPOLineItemsPartiallyReceived() {
        Product__c product = [SELECT Id FROM Product__c LIMIT 1];
        Purchase_Order__c po = [SELECT Id FROM Purchase_Order__c LIMIT 1];

        List<PO_Line__c> lineItems = new List<PO_Line__c>();
        lineItems.add(new PO_Line__c(
            Purchase_Order__c = po.Id,
            Product__c = product.Id,
            Unit_Price__c = 50,
            Quantity__c = 10,
            Received_Qty__c = 10
        ));
        lineItems.add(new PO_Line__c(
            Purchase_Order__c = po.Id,
            Product__c = product.Id,
            Unit_Price__c = 50,
            Quantity__c = 10,
            Received_Qty__c = 5
        ));
        lineItems.add(new PO_Line__c(
            Purchase_Order__c = po.Id,
            Product__c = product.Id,
            Unit_Price__c = 50,
            Quantity__c = 10,
            Received_Qty__c = 0
        ));
        insert lineItems;

        Test.startTest();
        List<PO_Line__c> result = IMSProcurementService.getPOLineItems(po.Id);
        Test.stopTest();

        System.assertEquals(3, result.size());
    }

    @isTest
    static void testMultiplePOs() {
        Supplier__c supplier = [SELECT Id FROM Supplier__c LIMIT 1];
        Product__c product = [SELECT Id FROM Product__c LIMIT 1];

        Purchase_Order__c po2 = new Purchase_Order__c(
            Name = 'PO-002',
            Supplier__c = supplier.Id,
            Order_Date__c = System.today(),
            Status__c = 'Draft',
            Total__c = 0
        );
        insert po2;

        Purchase_Order__c po1 = [SELECT Id FROM Purchase_Order__c WHERE Name = 'PO-001'];

        PO_Line__c line1 = new PO_Line__c(
            Purchase_Order__c = po1.Id,
            Product__c = product.Id,
            Unit_Price__c = 50,
            Quantity__c = 10,
            Received_Qty__c = 0
        );
        insert line1;

        PO_Line__c line2 = new PO_Line__c(
            Purchase_Order__c = po2.Id,
            Product__c = product.Id,
            Unit_Price__c = 50,
            Quantity__c = 20,
            Received_Qty__c = 0
        );
        insert line2;

        Test.startTest();
        List<PO_Line__c> po1Lines = IMSProcurementService.getPOLineItems(po1.Id);
        List<PO_Line__c> po2Lines = IMSProcurementService.getPOLineItems(po2.Id);
        Test.stopTest();

        System.assertEquals(1, po1Lines.size());
        System.assertEquals(1, po2Lines.size());
    }
}
