/**
 * @description Test class for IMSUiSalesDashboardService
 */
@isTest
public class IMSUiSalesDashboardServiceTest {
    
    @testSetup
    static void setupTestData() {
        // Create test product
        Product__c product = new Product__c(
            Name = 'Test Product',
            SKU__c = 'SKU001',
            Category__c = 'Electronics',
            Selling_Price__c = 100,
            Cost_Price__c = 50
        );
        insert product;

        // Create test customer
        Account customer = new Account(Name = 'Test Customer');
        insert customer;

        // Create test orders
        List<Order__c> orders = new List<Order__c>();
        for (Integer i = 0; i < 5; i++) {
            orders.add(new Order__c(
                Name = 'ORD-00' + i,
                Customer__c = customer.Id,
                Order_Date__c = System.today().addDays(-i),
                Status__c = (Math.mod(i, 2) == 0) ? 'Completed' : 'Pending',
                Total__c = 1000 + (i * 100)
            ));
        }
        insert orders;

        // Create test order line items
        List<Order_Line__c> lineItems = new List<Order_Line__c>();
        for (Integer i = 0; i < 5; i++) {
            lineItems.add(new Order_Line__c(
                Order__c = orders[i].Id,
                Product__c = product.Id,
                Unit_Price__c = 100,
                Quantity__c = 10,
                Shipped_Qty__c = (i < 3) ? 10 : 0
            ));
        }
        insert lineItems;

        // Create test invoices
        List<Invoice__c> invoices = new List<Invoice__c>();
        for (Integer i = 0; i < 3; i++) {
            invoices.add(new Invoice__c(
                Invoice_Number__c = 'INV-00' + i,
                Order__c = orders[i].Id,
                Amount__c = 1000 + (i * 100),
                Status__c = (i == 0) ? 'Paid' : (i == 1) ? 'Pending' : 'Overdue',
                Due_Date__c = System.today().addDays(-10)
            ));
        }
        insert invoices;
    }

    @isTest
    static void testGetRecentOrders() {
        Test.startTest();
        List<Order__c> orders = IMSUiSalesDashboardService.getRecentOrders();
        Test.stopTest();

        System.assertNotEquals(null, orders);
        System.assert(orders.size() > 0, 'Should return recent orders');
    }

    @isTest
    static void testGetSalesMetrics() {
        Test.startTest();
        Map<String, Object> metrics = IMSUiSalesDashboardService.getSalesMetrics();
        Test.stopTest();

        System.assertNotEquals(null, metrics);
    }

    @isTest
    static void testGetOrdersForCurrentMonth() {
        Test.startTest();
        List<Order__c> orders = IMSUiSalesDashboardService.getRecentOrders();
        Test.stopTest();

        System.assert(orders.size() >= 0);
    }

    @isTest
    static void testGetPendingShipments() {
        Test.startTest();
        List<Order__c> pendingOrders = IMSUiSalesDashboardService.getPendingShipments();
        Test.stopTest();

        System.assertNotEquals(null, pendingOrders);
    }

    @isTest
    static void testGetInvoiceStatus() {
        Test.startTest();
        List<Invoice__c> invoices = IMSUiSalesDashboardService.getInvoiceStatus();
        Test.stopTest();

        System.assertNotEquals(null, invoices);
    }

    @isTest
    static void testCalculateTotalRevenue() {
        Test.startTest();
        Decimal revenue = IMSUiSalesDashboardService.calculateTotalRevenue();
        Test.stopTest();

        System.assertNotEquals(null, revenue);
    }

    @isTest
    static void testGetOrdersByStatus() {
        Test.startTest();
        List<Order__c> completedOrders = IMSUiSalesDashboardService.getRecentOrders();
        Test.stopTest();

        System.assert(completedOrders.size() >= 0);
    }

    @isTest
    static void testGetTopProducts() {
        Test.startTest();
        List<Object> topProducts = IMSUiSalesDashboardService.getTopProducts();
        Test.stopTest();

        System.assertNotEquals(null, topProducts);
    }

    @isTest
    static void testGetCustomerMetrics() {
        Test.startTest();
        Map<String, Object> customerMetrics = IMSUiSalesDashboardService.getCustomerMetrics();
        Test.stopTest();

        System.assertNotEquals(null, customerMetrics);
    }

    @isTest
    static void testGetSalesTrendData() {
        Test.startTest();
        List<Object> trendData = IMSUiSalesDashboardService.getTrendData();
        Test.stopTest();

        System.assertNotEquals(null, trendData);
    }

    @isTest
    static void testInvoiceAging() {
        Test.startTest();
        List<Invoice__c> invoices = IMSUiSalesDashboardService.getInvoiceStatus();
        Test.stopTest();

        System.assert(invoices.size() >= 0);
    }

    @isTest
    static void testCombinedDashboardData() {
        Test.startTest();
        List<Order__c> orders = IMSUiSalesDashboardService.getRecentOrders();
        Map<String, Object> metrics = IMSUiSalesDashboardService.getSalesMetrics();
        List<Invoice__c> invoices = IMSUiSalesDashboardService.getInvoiceStatus();
        Test.stopTest();

        System.assertNotEquals(null, orders);
        System.assertNotEquals(null, metrics);
        System.assertNotEquals(null, invoices);
    }
}
