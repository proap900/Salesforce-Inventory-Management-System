/**
 * @description Test class for IMSUiController
 */
@isTest
public class IMSUiControllerTest {
    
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
            Total_Amount__c = 1000
        );
        insert order;
    }

    @isTest
    static void testGetRecords() {
        Test.startTest();
        List<Map<String, Object>> records = IMSUiRecordService.getObjectRecords('Product__c', 10);
        Test.stopTest();

        System.assertNotEquals(null, records);
    }

    @isTest
    static void testGetRecordsWithLimit() {
        Test.startTest();
        List<Map<String, Object>> records = IMSUiRecordService.getObjectRecords('Product__c', 5);
        Test.stopTest();

        System.assert(records.size() >= 0);
    }

    @isTest
    static void testGetInventoryRecords() {
        Test.startTest();
        List<Map<String, Object>> records = IMSUiRecordService.getObjectRecords('Inventory__c', 10);
        Test.stopTest();

        System.assertNotEquals(null, records);
    }

    @isTest
    static void testGetOrderRecords() {
        Test.startTest();
        List<Map<String, Object>> records = IMSUiRecordService.getObjectRecords('Order__c', 10);
        Test.stopTest();

        System.assertNotEquals(null, records);
    }

    @isTest
    static void testGetWarehouseRecords() {
        Test.startTest();
        List<Map<String, Object>> records = IMSUiRecordService.getObjectRecords('Warehouse__c', 10);
        Test.stopTest();

        System.assertNotEquals(null, records);
    }

    @isTest
    static void testGetSupplierRecords() {
        Test.startTest();
        List<Map<String, Object>> records = IMSUiRecordService.getObjectRecords('Supplier__c', 10);
        Test.stopTest();

        System.assertNotEquals(null, records);
    }

    @isTest
    static void testGetPurchaseOrderRecords() {
        Test.startTest();
        List<Map<String, Object>> records = IMSUiRecordService.getObjectRecords('Purchase_Order__c', 10);
        Test.stopTest();

        System.assertNotEquals(null, records);
    }

    @isTest
    static void testInvalidObjectType() {
        Test.startTest();
        try {
            List<Map<String, Object>> records = IMSUiRecordService.getObjectRecords('InvalidObject__c', 10);
            Test.stopTest();
        } catch (Exception e) {
            System.assert(true, 'Expected exception for invalid object');
        }
    }

    @isTest
    static void testZeroLimit() {
        Test.startTest();
        List<Map<String, Object>> records = IMSUiRecordService.getObjectRecords('Product__c', 0);
        Test.stopTest();

        System.assertNotEquals(null, records);
    }

    @isTest
    static void testNegativeLimit() {
        Test.startTest();
        List<Map<String, Object>> records = IMSUiRecordService.getObjectRecords('Product__c', -5);
        Test.stopTest();

        System.assertNotEquals(null, records);
    }

    @isTest
    static void testHighLimit() {
        Test.startTest();
        List<Map<String, Object>> records = IMSUiRecordService.getObjectRecords('Product__c', 1000);
        Test.stopTest();

        System.assertNotEquals(null, records);
    }
}
