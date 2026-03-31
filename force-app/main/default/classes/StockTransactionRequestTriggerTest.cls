/**
 * @description Test class for StockTransactionRequestTriggerHandler
 */
@isTest
public class StockTransactionRequestTriggerTest {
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
      Quantity__c = 100,
      Reorder_Level__c = 20,
      Max_Level__c = 500
    );
    insert inventory;
  }

  @isTest
  static void testStockTransactionRequestCreation() {
    Inventory__c inventory = [SELECT Id FROM Inventory__c LIMIT 1];

    Stock_Transaction_Request__c request = new Stock_Transaction_Request__c(
      Inventory__c = inventory.Id,
      Type__c = 'In',
      Quantity__c = 50,
      Description__c = 'Test transaction'
    );

    Test.startTest();
    insert request;
    Test.stopTest();

    Stock_Transaction_Request__c result = [
      SELECT Id, Status__c
      FROM Stock_Transaction_Request__c
      WHERE Id = :request.Id
    ];
    System.assertNotEquals(null, result);
  }

  @isTest
  static void testStockTransactionRequestBulk() {
    Inventory__c inventory = [SELECT Id FROM Inventory__c LIMIT 1];

    List<Stock_Transaction_Request__c> requests = new List<Stock_Transaction_Request__c>();
    for (Integer i = 0; i < 3; i++) {
      requests.add(
        new Stock_Transaction_Request__c(
          Inventory__c = inventory.Id,
          Type__c = (Math.mod(i, 2) == 0) ? 'In' : 'Out',
          Quantity__c = 10 + i,
          Description__c = 'Bulk test ' + i
        )
      );
    }

    Test.startTest();
    insert requests;
    Test.stopTest();

    List<Stock_Transaction_Request__c> result = [
      SELECT Id
      FROM Stock_Transaction_Request__c
      WHERE Inventory__c = :inventory.Id
    ];
    System.assertEquals(3, result.size());
  }
}
