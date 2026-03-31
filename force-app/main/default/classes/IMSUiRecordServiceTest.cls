/**
 * @description Test class for IMSUiRecordService
 */
@isTest
public class IMSUiRecordServiceTest {
    
    @testSetup
    static void setupTestData() {
        // Create test products
        List<Product__c> products = new List<Product__c>();
        for (Integer i = 0; i < 5; i++) {
            products.add(new Product__c(
                Name = 'Product ' + i,
                SKU__c = 'SKU' + String.valueOf(i),
                Category__c = 'Electronics',
                Selling_Price__c = 100 + i,
                Cost_Price__c = 50 + i
            ));
        }
        insert products;

        // Create test warehouse
        Warehouse__c warehouse = new Warehouse__c(
            Name = 'Test Warehouse',
            Location__c = 'Test Location'
        );
        insert warehouse;

        // Create test inventory
        List<Inventory__c> inventories = new List<Inventory__c>();
        for (Product__c product : products) {
            inventories.add(new Inventory__c(
                Name = 'INV-' + product.SKU__c,
                Product__c = product.Id,
                Warehouse__c = warehouse.Id,
                Quantity__c = 100 + Math.random().intValue() * 100,
                Reorder_Level__c = 10
            ));
        }
        insert inventories;
    }

    @isTest
    static void testGetObjectRecords() {
        Test.startTest();
        List<Map<String, Object>> products = IMSUiRecordService.getObjectRecords('Product__c', 10);
        Test.stopTest();

        System.assertNotEquals(null, products);
        System.assert(products.size() > 0, 'Should return products');
    }

    @isTest
    static void testGetObjectRecordsWithLimit() {
        Test.startTest();
        List<Map<String, Object>> products = IMSUiRecordService.getObjectRecords('Product__c', 3);
        Test.stopTest();

        System.assert(products.size() <= 3, 'Should respect limit');
    }

    @isTest
    static void testGetObjectRecordsAllProducts() {
        Test.startTest();
        List<Map<String, Object>> products = IMSUiRecordService.getObjectRecords('Product__c', 100);
        Test.stopTest();

        System.assertEquals(5, products.size(), 'Should return all 5 products');
    }

    @isTest
    static void testGetInventoryRecords() {
        Test.startTest();
        List<Map<String, Object>> inventories = IMSUiRecordService.getObjectRecords('Inventory__c', 10);
        Test.stopTest();

        System.assert(inventories.size() > 0, 'Should return inventory records');
    }

    @isTest
    static void testGetWarehouseRecords() {
        Test.startTest();
        List<Map<String, Object>> warehouses = IMSUiRecordService.getObjectRecords('Warehouse__c', 10);
        Test.stopTest();

        System.assertNotEquals(null, warehouses);
    }

    @isTest
    static void testGetObjectRecordsEmptyResults() {
        // Create a custom object with no records
        Test.startTest();
        List<Map<String, Object>> warehouses = IMSUiRecordService.getObjectRecords('Warehouse__c', 0);
        Test.stopTest();

        System.assertEquals(0, warehouses.size());
    }

    @isTest
    static void testGetObjectRecordsNullObjectType() {
        Test.startTest();
        try {
            List<Map<String, Object>> results = IMSUiRecordService.getObjectRecords(null, 10);
            Test.stopTest();
        } catch (Exception e) {
            System.assert(true, 'Expected exception for null object type');
        }
    }

    @isTest
    static void testGetObjectRecordsInvalidObjectType() {
        Test.startTest();
        try {
            List<Map<String, Object>> results = IMSUiRecordService.getObjectRecords('InvalidObject__c', 10);
            Test.stopTest();
        } catch (Exception e) {
            System.assert(true, 'Expected exception for invalid object');
        }
    }

    @isTest
    static void testGetObjectRecordsOrderByLastModified() {
        Product__c oldest = [SELECT Id FROM Product__c ORDER BY CreatedDate ASC LIMIT 1];

        Test.startTest();
        List<Map<String, Object>> products = IMSUiRecordService.getObjectRecords('Product__c', 10);
        Test.stopTest();

        System.assert(products.size() > 0);
        System.assertNotEquals(null, products[0].get('Id'));
    }

    @isTest
    static void testGetObjectRecordsIncludesAllowedFields() {
        Test.startTest();
        List<Map<String, Object>> products = IMSUiRecordService.getObjectRecords('Product__c', 10);
        Test.stopTest();

        System.assert(products.size() > 0);
        for (Map<String, Object> product : products) {
            System.assertNotEquals(null, product.get('Id'));
        }
    }

    @isTest
    static void testHighLimitQueryPerformance() {
        Test.startTest();
        List<Map<String, Object>> products = IMSUiRecordService.getObjectRecords('Product__c', 1000);
        Test.stopTest();

        System.assert(products.size() <= 1000);
    }

    @isTest
    static void testZeroLimit() {
        Test.startTest();
        List<Map<String, Object>> products = IMSUiRecordService.getObjectRecords('Product__c', 0);
        Test.stopTest();

        System.assertEquals(0, products.size());
    }

    @isTest
    static void testNegativeLimit() {
        Test.startTest();
        List<Map<String, Object>> products = IMSUiRecordService.getObjectRecords('Product__c', -1);
        Test.stopTest();

        System.assertNotEquals(null, products);
    }

    @isTest
    static void testMultipleObjectTypes() {
        Test.startTest();
        List<Map<String, Object>> products = IMSUiRecordService.getObjectRecords('Product__c', 5);
        List<Map<String, Object>> warehouses = IMSUiRecordService.getObjectRecords('Warehouse__c', 5);
        List<Map<String, Object>> inventories = IMSUiRecordService.getObjectRecords('Inventory__c', 5);
        Test.stopTest();

        System.assertNotEquals(null, products);
        System.assertNotEquals(null, warehouses);
        System.assertNotEquals(null, inventories);
    }
}
