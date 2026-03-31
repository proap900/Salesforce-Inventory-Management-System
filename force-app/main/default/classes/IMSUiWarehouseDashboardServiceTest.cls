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

    // Create test inventory
    Inventory__c inventory = new Inventory__c(
      Product__c = product.Id,
      Warehouse__c = warehouse.Id,
      Quantity__c = 5,
      Reorder_Level__c = 20,
      Max_Level__c = 500
    );
    insert inventory;
  }

  @isTest
  static void testGetWarehouseStaffDashboard() {
    Test.startTest();
    IMSUiController.WarehouseStaffDashboardDTO dashboard = IMSUiWarehouseDashboardService.getWarehouseStaffDashboard(10);
    Test.stopTest();

    System.assertNotEquals(null, dashboard);
  }

  @isTest
  static void testGetWarehouseStaffDashboardWithLimit() {
    Test.startTest();
    IMSUiController.WarehouseStaffDashboardDTO dashboard = IMSUiWarehouseDashboardService.getWarehouseStaffDashboard(5);
    Test.stopTest();

    System.assertNotEquals(null, dashboard);
  }
}
