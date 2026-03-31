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
    for (Integer i = 0; i < 3; i++) {
      orders.add(
        new Order__c(
          Name = 'ORD-00' + i,
          Customer_Name__c = 'Test Customer',
          Order_Date__c = System.today().addDays(-i),
          Status__c = (Math.mod(i, 2) == 0) ? 'Completed' : 'Pending',
          Total_Amount__c = 1000 + (i * 100)
        )
      );
    }
    insert orders;
  }

  @isTest
  static void testGetSalesOfficerDashboard() {
    Test.startTest();
    IMSUiController.SalesOfficerDashboardDTO dashboard = IMSUiSalesDashboardService.getSalesOfficerDashboard(10);
    Test.stopTest();

    System.assertNotEquals(null, dashboard);
  }

  @isTest
  static void testGetSalesOfficerDashboardWithLimit() {
    Test.startTest();
    IMSUiController.SalesOfficerDashboardDTO dashboard = IMSUiSalesDashboardService.getSalesOfficerDashboard(5);
    Test.stopTest();

    System.assertNotEquals(null, dashboard);
  }

  @isTest
  static void testGetSalesOfficerDashboardZeroLimit() {
    Test.startTest();
    IMSUiController.SalesOfficerDashboardDTO dashboard = IMSUiSalesDashboardService.getSalesOfficerDashboard(0);
    Test.stopTest();

    System.assertNotEquals(null, dashboard);
  }
}
