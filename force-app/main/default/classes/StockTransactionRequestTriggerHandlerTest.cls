/**
 * @description Test class for StockTransactionRequestTriggerHandler
 */
@isTest
public class StockTransactionRequestTriggerHandlerTest {
    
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
    }

    @isTest
    static void testCreateStockTransactionRequest() {
        Inventory__c inventory = [SELECT Id FROM Inventory__c LIMIT 1];

        Stock_Transaction_Request__c request = new Stock_Transaction_Request__c(
            Inventory__c = inventory.Id,
            Type__c = 'In',
            Quantity__c = 50,
            Reason__c = 'Stock Replenishment'
        );

        Test.startTest();
        insert request;
        Test.stopTest();

        Stock_Transaction_Request__c insertedRequest = [
            SELECT Id, Status__c, RequestedBy__c 
            FROM Stock_Transaction_Request__c 
            WHERE Id = :request.Id
        ];
        
        System.assertEquals('Pending', insertedRequest.Status__c, 'Status should be Pending');
        System.assertEquals(UserInfo.getUserId(), insertedRequest.RequestedBy__c, 'RequestedBy should be current user');
    }

    @isTest
    static void testApprovalWorkflowInitiation() {
        Inventory__c inventory = [SELECT Id FROM Inventory__c LIMIT 1];

        Stock_Transaction_Request__c request = new Stock_Transaction_Request__c(
            Inventory__c = inventory.Id,
            Type__c = 'Out',
            Quantity__c = 30,
            Reason__c = 'Stock Adjustment'
        );

        Test.startTest();
        insert request;
        Test.stopTest();

        Stock_Transaction_Request__c insertedRequest = [SELECT Status__c FROM Stock_Transaction_Request__c WHERE Id = :request.Id];
        System.assertEquals('Pending', insertedRequest.Status__c);
    }

    @isTest
    static void testRequestTimestamps() {
        Inventory__c inventory = [SELECT Id FROM Inventory__c LIMIT 1];

        Stock_Transaction_Request__c request = new Stock_Transaction_Request__c(
            Inventory__c = inventory.Id,
            Type__c = 'In',
            Quantity__c = 50,
            Reason__c = 'Test'
        );

        Test.startTest();
        insert request;
        Test.stopTest();

        Stock_Transaction_Request__c result = [
            SELECT Requested_Date__c
            FROM Stock_Transaction_Request__c 
            WHERE Id = :request.Id
        ];
        
        System.assertNotEquals(null, result.Requested_Date__c, 'Requested Date should be populated');
    }

    @isTest
    static void testUpdateRequestStatus() {
        Inventory__c inventory = [SELECT Id FROM Inventory__c LIMIT 1];

        Stock_Transaction_Request__c request = new Stock_Transaction_Request__c(
            Inventory__c = inventory.Id,
            Type__c = 'In',
            Quantity__c = 50,
            Reason__c = 'Test'
        );
        insert request;

        request.Status__c = 'Approved';
        
        Test.startTest();
        update request;
        Test.stopTest();

        Stock_Transaction_Request__c updatedRequest = [
            SELECT Status__c, Approved_Date__c
            FROM Stock_Transaction_Request__c 
            WHERE Id = :request.Id
        ];
        
        System.assertEquals('Approved', updatedRequest.Status__c);
    }

    @isTest
    static void testTransferTypeRequest() {
        Warehouse__c warehouse2 = new Warehouse__c(Name = 'Warehouse 2');
        insert warehouse2;
        
        Inventory__c inventory = [SELECT Id, Product__c FROM Inventory__c LIMIT 1];

        Stock_Transaction_Request__c request = new Stock_Transaction_Request__c(
            Inventory__c = inventory.Id,
            Type__c = 'Transfer',
            Quantity__c = 25,
            Reason__c = 'Transfer between warehouses'
        );

        Test.startTest();
        insert request;
        Test.stopTest();

        Stock_Transaction_Request__c insertedRequest = [SELECT Status__c FROM Stock_Transaction_Request__c WHERE Id = :request.Id];
        System.assertEquals('Pending', insertedRequest.Status__c);
    }

    @isTest
    static void testMultipleRequests() {
        Inventory__c inventory = [SELECT Id FROM Inventory__c LIMIT 1];

        List<Stock_Transaction_Request__c> requests = new List<Stock_Transaction_Request__c>();
        for (Integer i = 0; i < 5; i++) {
            requests.add(new Stock_Transaction_Request__c(
                Inventory__c = inventory.Id,
                Type__c = 'In',
                Quantity__c = 10 + i,
                Reason__c = 'Batch Request ' + i
            ));
        }

        Test.startTest();
        insert requests;
        Test.stopTest();

        List<Stock_Transaction_Request__c> insertedRequests = [
            SELECT Status__c FROM Stock_Transaction_Request__c WHERE Id IN :requests
        ];
        
        System.assertEquals(5, insertedRequests.size());
        for (Stock_Transaction_Request__c req : insertedRequests) {
            System.assertEquals('Pending', req.Status__c);
        }
    }

    @isTest
    static void testNullInventory() {
        Stock_Transaction_Request__c request = new Stock_Transaction_Request__c(
            Type__c = 'In',
            Quantity__c = 50,
            Reason__c = 'Test'
        );

        Test.startTest();
        insert request;
        Test.stopTest();

        Stock_Transaction_Request__c insertedRequest = [SELECT Status__c FROM Stock_Transaction_Request__c WHERE Id = :request.Id];
        System.assertEquals('Pending', insertedRequest.Status__c);
    }

    @isTest
    static void testRejectionWorkflow() {
        Inventory__c inventory = [SELECT Id FROM Inventory__c LIMIT 1];

        Stock_Transaction_Request__c request = new Stock_Transaction_Request__c(
            Inventory__c = inventory.Id,
            Type__c = 'Out',
            Quantity__c = 50,
            Reason__c = 'Test Rejection'
        );
        insert request;

        request.Status__c = 'Rejected';
        
        Test.startTest();
        update request;
        Test.stopTest();

        Stock_Transaction_Request__c result = [SELECT Status__c FROM Stock_Transaction_Request__c WHERE Id = :request.Id];
        System.assertEquals('Rejected', result.Status__c);
    }
}
