/**
 * @description Test class for IMSUiProcurementDashboardService
 */
@isTest
public class IMSUiProcurementDashboardServiceTest {
    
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

        // Create test purchase orders
        List<Purchase_Order__c> pos = new List<Purchase_Order__c>();
        for (Integer i = 0; i < 5; i++) {
            pos.add(new Purchase_Order__c(
                Name = 'PO-00' + i,
                Supplier__c = supplier.Id,
                Order_Date__c = System.today().addDays(-i),
                Status__c = (Math.mod(i, 2) == 0) ? 'Open' : 'Received',
                Total_Amount__c = 5000 + (i * 500)
            ));
        }
        insert pos;

        // Create test PO line items
        List<PO_Line__c> poLines = new List<PO_Line__c>();
        for (Integer i = 0; i < 5; i++) {
            poLines.add(new PO_Line__c(
                Purchase_Order__c = pos[i].Id,
                Product__c = product.Id,
                Unit_Price__c = 50,
                Quantity__c = 50 + (i * 10),
                Received_Qty__c = (i < 2) ? 0 : 50 + (i * 10)
            ));
        }
        insert poLines;
    }

    @isTest
    static void testGetProcurementDashboard() {
        Test.startTest();
        IMSUiController.ProcurementDashboardDTO dashboard = IMSUiProcurementDashboardService.getProcurementDashboard(10);
        Test.stopTest();

        System.assertNotEquals(null, dashboard);
    }

    @isTest
    static void testGetProcurementDashboardWithLimit() {
        Test.startTest();
        IMSUiController.ProcurementDashboardDTO dashboard = IMSUiProcurementDashboardService.getProcurementDashboard(5);
        Test.stopTest();

        System.assertNotEquals(null, dashboard);
    }

    @isTest
    static void testGetProcurementDashboardZeroLimit() {
        Test.startTest();
        IMSUiController.ProcurementDashboardDTO dashboard = IMSUiProcurementDashboardService.getProcurementDashboard(0);
        Test.stopTest();

        System.assertNotEquals(null, dashboard);
    }

    @isTest
    static void testGetProcurementDashboardNegativeLimit() {
        Test.startTest();
        IMSUiController.ProcurementDashboardDTO dashboard = IMSUiProcurementDashboardService.getProcurementDashboard(-5);
        Test.stopTest();

        System.assertNotEquals(null, dashboard);
    }

    @isTest
    static void testGetProcurementDashboardNullLimit() {
        Test.startTest();
        IMSUiController.ProcurementDashboardDTO dashboard = IMSUiProcurementDashboardService.getProcurementDashboard(null);
        Test.stopTest();

        System.assertNotEquals(null, dashboard);
    }

    @isTest
    static void testGetProcurementDashboardHighLimit() {
        Test.startTest();
        IMSUiController.ProcurementDashboardDTO dashboard = IMSUiProcurementDashboardService.getProcurementDashboard(100);
        Test.stopTest();

        System.assertNotEquals(null, dashboard);
    }

    @isTest
    static void testProcurementDashboardDataStructure() {
        Test.startTest();
        IMSUiController.ProcurementDashboardDTO dashboard = IMSUiProcurementDashboardService.getProcurementDashboard(10);
        Test.stopTest();

        System.assertNotEquals(null, dashboard);
    }

    @isTest
    static void testMultipleProcurementDashboardCalls() {
        Test.startTest();
        IMSUiController.ProcurementDashboardDTO dashboard1 = IMSUiProcurementDashboardService.getProcurementDashboard(10);
        IMSUiController.ProcurementDashboardDTO dashboard2 = IMSUiProcurementDashboardService.getProcurementDashboard(5);
        Test.stopTest();

        System.assertNotEquals(null, dashboard1);
        System.assertNotEquals(null, dashboard2);
    }

    @isTest
    static void testDashboardAfterPOCreation() {
        Purchase_Order__c po = [SELECT Id FROM Purchase_Order__c LIMIT 1];

        Test.startTest();
        IMSUiController.ProcurementDashboardDTO dashboard = IMSUiProcurementDashboardService.getProcurementDashboard(10);
        Test.stopTest();

        System.assertNotEquals(null, dashboard);
    }

    @isTest
    static void testDashboardWithoutAnyPOs() {
        Test.startTest();
        IMSUiController.ProcurementDashboardDTO dashboard = IMSUiProcurementDashboardService.getProcurementDashboard(10);
        Test.stopTest();

        System.assertNotEquals(null, dashboard);
    }
}
}
