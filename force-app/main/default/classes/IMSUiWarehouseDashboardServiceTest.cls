/**
 * @description Test class for IMSUiWarehouseDashboardService
 */
@isTest
public class IMSUiWarehouseDashboardServiceTest {
    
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

        // Create test inventory with low stock
        Inventory__c inventory = new Inventory__c(
            Name = 'INV-001',
            Product__c = product.Id,
            Warehouse__c = warehouse.Id,
            Quantity__c = 5,
            Reorder_Level__c = 20,
            Max_Level__c = 500
        );
        insert inventory;

        // Create test stock transaction requests
        List<Stock_Transaction_Request__c> requests = new List<Stock_Transaction_Request__c>();
        for (Integer i = 0; i < 3; i++) {
            requests.add(new Stock_Transaction_Request__c(
                Inventory__c = inventory.Id,
                Type__c = (i == 0) ? 'In' : (i == 1) ? 'Out' : 'Transfer',
                Quantity__c = 10 + i,
                Reason__c = 'Test Reason ' + i,
                Status__c = (i == 0) ? 'Pending' : 'Approved'
            ));
        }
        insert requests;
    }

    @isTest
    static void testGetPendingStockRequests() {
        Test.startTest();
        List<Stock_Transaction_Request__c> pendingRequests = IMSUiWarehouseDashboardService.getPendingStockRequests();
        Test.stopTest();

        System.assertNotEquals(null, pendingRequests);
        System.assert(pendingRequests.size() > 0, 'Should have pending requests');
    }

    @isTest
    static void testGetLowStockItems() {
        Test.startTest();
        List<Inventory__c> lowStockItems = IMSUiWarehouseDashboardService.getLowStockItems();
        Test.stopTest();

        System.assertNotEquals(null, lowStockItems);
        System.assert(lowStockItems.size() > 0, 'Should have low stock items');
    }

    @isTest
    static void testGetStockAlerts() {
        Test.startTest();
        List<Object> alerts = IMSUiWarehouseDashboardService.getStockAlerts();
        Test.stopTest();

        System.assertNotEquals(null, alerts);
    }

    @isTest
    static void testGetWarehouseMetrics() {
        Test.startTest();
        Map<String, Object> metrics = IMSUiWarehouseDashboardService.getWarehouseMetrics();
        Test.stopTest();

        System.assertNotEquals(null, metrics);
    }

    @isTest
    static void testGetInventoryCounts() {
        Test.startTest();
        List<Inventory__c> inventoryItems = IMSUiWarehouseDashboardService.getInventoryItems();
        Test.stopTest();

        System.assertNotEquals(null, inventoryItems);
    }

    @isTest
    static void testPendingRequestsDetails() {
        Test.startTest();
        List<Stock_Transaction_Request__c> requests = IMSUiWarehouseDashboardService.getPendingStockRequests();
        Test.stopTest();

        for (Stock_Transaction_Request__c req : requests) {
            System.assertEquals('Pending', req.Status__c);
        }
    }

    @isTest
    static void testWarehouseStockLevels() {
        Test.startTest();
        List<Inventory__c> items = IMSUiWarehouseDashboardService.getLowStockItems();
        Test.stopTest();

        for (Inventory__c item : items) {
            System.assert(item.Quantity__c <= item.Reorder_Level__c, 'Item should meet low stock criteria');
        }
    }

    @isTest
    static void testDashboardDataIntegration() {
        Test.startTest();
        List<Stock_Transaction_Request__c> pendingRequests = IMSUiWarehouseDashboardService.getPendingStockRequests();
        List<Inventory__c> lowStockItems = IMSUiWarehouseDashboardService.getLowStockItems();
        Test.stopTest();

        System.assertNotEquals(null, pendingRequests);
        System.assertNotEquals(null, lowStockItems);
    }

    @isTest
    static void testGetRecentTransactions() {
        Test.startTest();
        List<Stock_Transaction__c> recentTransactions = IMSUiWarehouseDashboardService.getRecentTransactions();
        Test.stopTest();

        System.assertNotEquals(null, recentTransactions);
    }

    @isTest
    static void testCriticalAlerts() {
        Test.startTest();
        List<Object> alerts = IMSUiWarehouseDashboardService.getStockAlerts();
        Test.stopTest();

        System.assert(alerts.size() >= 0);
    }

    @isTest
    static void testInventoryItemsRetrieval() {
        Test.startTest();
        List<Inventory__c> items = IMSUiWarehouseDashboardService.getInventoryItems();
        Test.stopTest();

        System.assertNotEquals(null, items);
        System.assert(items.size() > 0);
    }
}
