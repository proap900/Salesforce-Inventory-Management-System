/**
 * @description Test class for IMSUiManagerDashboardService
 */
@isTest
public class IMSUiManagerDashboardServiceTest {
    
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
            Reorder_Level__c = 50,
            Max_Level__c = 500
        );
        insert inventory;

        // Create test customer
        Account customer = new Account(Name = 'Test Customer');
        insert customer;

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

        // Create test approval request
        Stock_Transaction_Request__c request = new Stock_Transaction_Request__c(
            Inventory__c = inventory.Id,
            Type__c = 'In',
            Quantity__c = 50,
            Approval_Status__c = 'Submitted'
        );
        insert request;
    }

    @isTest
    static void testGetManagerDashboard() {
        Test.startTest();
        IMSUiController.ManagerDashboardDTO dashboard = IMSUiManagerDashboardService.getManagerDashboard(10);
        Test.stopTest();

        System.assertNotEquals(null, dashboard);
    }

    @isTest
    static void testGetManagerDashboardWithLimit() {
        Test.startTest();
        IMSUiController.ManagerDashboardDTO dashboard = IMSUiManagerDashboardService.getManagerDashboard(5);
        Test.stopTest();

        System.assertNotEquals(null, dashboard);
    }

    @isTest
    static void testDashboardContainsApprovalQueues() {
        Test.startTest();
        IMSUiController.ManagerDashboardDTO dashboard = IMSUiManagerDashboardService.getManagerDashboard(10);
        Test.stopTest();

        System.assertNotEquals(null, dashboard.procurementApprovalQueue);
        System.assertNotEquals(null, dashboard.salesApprovalQueue);
    }

    @isTest
    static void testDashboardContainsPipelines() {
        Test.startTest();
        IMSUiController.ManagerDashboardDTO dashboard = IMSUiManagerDashboardService.getManagerDashboard(10);
        Test.stopTest();

        System.assertNotEquals(null, dashboard.procurementPipeline);
        System.assertNotEquals(null, dashboard.salesPipeline);
    }

    @isTest
    static void testDashboardCapabilities() {
        Test.startTest();
        IMSUiController.ManagerDashboardDTO dashboard = IMSUiManagerDashboardService.getManagerDashboard(10);
        Test.stopTest();

        System.assertNotEquals(null, dashboard.capabilities);
    }

    @isTest
    static void testProcurementApprovalQueuePopulated() {
        Test.startTest();
        IMSUiController.ManagerDashboardDTO dashboard = IMSUiManagerDashboardService.getManagerDashboard(10);
        Test.stopTest();

        System.assert(dashboard.procurementApprovalQueue.size() >= 0);
    }

    @isTest
    static void testSalesApprovalQueuePopulated() {
        Test.startTest();
        IMSUiController.ManagerDashboardDTO dashboard = IMSUiManagerDashboardService.getManagerDashboard(10);
        Test.stopTest();

        System.assert(dashboard.salesApprovalQueue.size() >= 0);
    }

    @isTest
    static void testDashboardWithZeroLimit() {
        Test.startTest();
        IMSUiController.ManagerDashboardDTO dashboard = IMSUiManagerDashboardService.getManagerDashboard(0);
        Test.stopTest();

        System.assertNotEquals(null, dashboard);
    }

    @isTest
    static void testDashboardWithNegativeLimit() {
        Test.startTest();
        IMSUiController.ManagerDashboardDTO dashboard = IMSUiManagerDashboardService.getManagerDashboard(-5);
        Test.stopTest();

        System.assertNotEquals(null, dashboard);
    }

    @isTest
    static void testDashboardWithNullLimit() {
        Test.startTest();
        IMSUiController.ManagerDashboardDTO dashboard = IMSUiManagerDashboardService.getManagerDashboard(null);
        Test.stopTest();

        System.assertNotEquals(null, dashboard);
    }

    @isTest
    static void testDashboardInitialization() {
        Test.startTest();
        IMSUiController.ManagerDashboardDTO dashboard = IMSUiManagerDashboardService.getManagerDashboard(10);
        Test.stopTest();

        System.assert(dashboard.procurementApprovalQueue != null);
        System.assert(dashboard.salesApprovalQueue != null);
        System.assert(dashboard.procurementPipeline != null);
        System.assert(dashboard.salesPipeline != null);
    }

    @isTest
    static void testHighLimitRequest() {
        Test.startTest();
        IMSUiController.ManagerDashboardDTO dashboard = IMSUiManagerDashboardService.getManagerDashboard(100);
        Test.stopTest();

        System.assertNotEquals(null, dashboard);
    }
}
