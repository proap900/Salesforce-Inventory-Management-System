/**
 * @description Test class for InventoryService
 */
@isTest
public class InventoryServiceTest {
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
      SKU__c = 'SKU-12345678',
      Category__c = 'Finished',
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
      Max_Level__c = 500,
      Reserved_Qty__c = 10
    );
    insert inventory;
  }

  @isTest
  static void testReserveStock() {
    Inventory__c inventory = [SELECT Id FROM Inventory__c LIMIT 1];

    Test.startTest();
    Map<Id, Decimal> reservMap = new Map<Id, Decimal>();
    reservMap.put(inventory.Id, 10);
    InventoryService.reserveStock(reservMap);
    Test.stopTest();

    inventory = [
      SELECT Reserved_Qty__c, Quantity__c
      FROM Inventory__c
      WHERE Id = :inventory.Id
    ];
    System.assertEquals(
      20,
      inventory.Reserved_Qty__c,
      'Reservation should increment existing reserved quantity (10 + 10).'
    );
    System.assert(
      inventory.Reserved_Qty__c <= inventory.Quantity__c,
      'Reserved quantity must never exceed total quantity.'
    );
  }

  @isTest
  static void testReserveStockNull() {
    Test.startTest();
    InventoryService.reserveStock(null);
    Test.stopTest();
  }

  @isTest
  static void testApplyStockTransactions() {
    Inventory__c inventory = [
      SELECT Id, Quantity__c
      FROM Inventory__c
      LIMIT 1
    ];

    Test.startTest();
    List<Stock_Transaction__c> transactions = new List<Stock_Transaction__c>{
      new Stock_Transaction__c(
        Inventory__c = inventory.Id,
        Type__c = 'In',
        Quantity__c = 50
      )
    };
    InventoryService.applyStockTransactions(transactions);
    Test.stopTest();

    inventory = [SELECT Quantity__c FROM Inventory__c WHERE Id = :inventory.Id];
    System.assertEquals(
      150,
      inventory.Quantity__c,
      'Stock In should increase quantity by transaction amount.'
    );
  }
}
