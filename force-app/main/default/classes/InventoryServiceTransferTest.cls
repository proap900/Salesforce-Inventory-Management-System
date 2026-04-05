/**
 * @description Test class for stock transfer functionality in InventoryService
 * Tests both explicit destination (To_Inventory__c) and auto-matching transfers
 */
@isTest
private class InventoryServiceTransferTest {
  @testSetup
  static void setup() {
    // Create test warehouses
    Warehouse__c warehouseA = new Warehouse__c(Name = 'Warehouse A');
    Warehouse__c warehouseB = new Warehouse__c(Name = 'Warehouse B');
    insert new List<Warehouse__c>{ warehouseA, warehouseB };

    // Create test product
    Product__c product = new Product__c(
      Name = 'Test Product',
      SKU__c = 'SKU-87654321',
      Category__c = 'Finished',
      Cost_Price__c = 50,
      Selling_Price__c = 100
    );
    insert product;

    // Create inventory in Warehouse A
    Inventory__c invA = new Inventory__c(
      Product__c = product.Id,
      Warehouse__c = warehouseA.Id,
      Quantity__c = 100
    );
    insert invA;

    // Create inventory in Warehouse B
    Inventory__c invB = new Inventory__c(
      Product__c = product.Id,
      Warehouse__c = warehouseB.Id,
      Quantity__c = 50
    );
    insert invB;
  }

  @isTest
  static void testTransferWithExplicitDestinationInventory() {
    // Get test data
    Warehouse__c warehouseA = [SELECT Id FROM Warehouse__c WHERE Name = 'Warehouse A' LIMIT 1];
    Warehouse__c warehouseB = [SELECT Id FROM Warehouse__c WHERE Name = 'Warehouse B' LIMIT 1];
    Inventory__c invA = [
      SELECT Id, Quantity__c FROM Inventory__c WHERE Quantity__c = 100
      LIMIT 1
    ];
    Inventory__c invB = [
      SELECT Id, Quantity__c FROM Inventory__c WHERE Quantity__c = 50
      LIMIT 1
    ];

    // Create transfer with explicit To_Inventory__c
    Stock_Transaction__c transfer = new Stock_Transaction__c(
      Type__c = 'Transfer',
      Inventory__c = invA.Id,
      To_Inventory__c = invB.Id,
      Source_Warehouse__c = warehouseA.Id,
      Dest_Warehouse__c = warehouseB.Id,
      Quantity__c = 20
    );

    Test.startTest();
    insert transfer;
    Test.stopTest();

    // Verify source inventory decreased
    Inventory__c updatedInvA = [SELECT Quantity__c FROM Inventory__c WHERE Id = :invA.Id];
    Assert.areEqual(80, updatedInvA.Quantity__c, 'Source inventory should decrease by 20');

    // Verify destination inventory increased
    Inventory__c updatedInvB = [SELECT Quantity__c FROM Inventory__c WHERE Id = :invB.Id];
    Assert.areEqual(70, updatedInvB.Quantity__c, 'Destination inventory should increase by 20');
  }

  @isTest
  static void testTransferWithAutoMatchingDestination() {
    // Get test data
    Warehouse__c warehouseA = [SELECT Id FROM Warehouse__c WHERE Name = 'Warehouse A' LIMIT 1];
    Warehouse__c warehouseB = [SELECT Id FROM Warehouse__c WHERE Name = 'Warehouse B' LIMIT 1];
    Inventory__c invA = [
      SELECT Id, Quantity__c FROM Inventory__c WHERE Warehouse__c = :warehouseA.Id
      LIMIT 1
    ];
    Inventory__c invB = [
      SELECT Id, Quantity__c FROM Inventory__c WHERE Warehouse__c = :warehouseB.Id
      LIMIT 1
    ];

    // Create transfer without explicit To_Inventory__c (should auto-match)
    Stock_Transaction__c transfer = new Stock_Transaction__c(
      Type__c = 'Transfer',
      Inventory__c = invA.Id,
      Dest_Warehouse__c = warehouseB.Id,
      Source_Warehouse__c = warehouseA.Id,
      Quantity__c = 15
    );

    Test.startTest();
    insert transfer;
    Test.stopTest();

    // Verify source inventory decreased
    Inventory__c updatedInvA = [SELECT Quantity__c FROM Inventory__c WHERE Id = :invA.Id];
    Assert.areEqual(85, updatedInvA.Quantity__c, 'Source inventory should decrease by 15');

    // Verify destination inventory increased (auto-matched)
    Inventory__c updatedInvB = [SELECT Quantity__c FROM Inventory__c WHERE Id = :invB.Id];
    Assert.areEqual(65, updatedInvB.Quantity__c, 'Destination inventory should increase by 15 (auto-matched)');
  }

  @isTest
  static void testStockInTransaction() {
    Inventory__c inv = [SELECT Id, Quantity__c FROM Inventory__c WHERE Quantity__c = 100 LIMIT 1];

    Stock_Transaction__c stockIn = new Stock_Transaction__c(
      Type__c = 'In',
      Inventory__c = inv.Id,
      Quantity__c = 50
    );

    Test.startTest();
    insert stockIn;
    Test.stopTest();

    Inventory__c updatedInv = [SELECT Quantity__c FROM Inventory__c WHERE Id = :inv.Id];
    Assert.areEqual(150, updatedInv.Quantity__c, 'Stock In should increase quantity');
  }

  @isTest
  static void testStockOutTransaction() {
    Inventory__c inv = [SELECT Id, Quantity__c FROM Inventory__c WHERE Quantity__c = 100 LIMIT 1];

    Stock_Transaction__c stockOut = new Stock_Transaction__c(
      Type__c = 'Out',
      Inventory__c = inv.Id,
      Quantity__c = 30
    );

    Test.startTest();
    insert stockOut;
    Test.stopTest();

    Inventory__c updatedInv = [SELECT Quantity__c FROM Inventory__c WHERE Id = :inv.Id];
    Assert.areEqual(70, updatedInv.Quantity__c, 'Stock Out should decrease quantity');
  }

  @isTest
  static void testNegativeQuantityPreventedInTransfer() {
    Inventory__c inv = [
      SELECT Id, Quantity__c, Warehouse__c FROM Inventory__c WHERE Quantity__c = 100
      LIMIT 1
    ];
    Warehouse__c warehouseB = [SELECT Id FROM Warehouse__c WHERE Name = 'Warehouse B' LIMIT 1];

    // Try to transfer more than available
    Stock_Transaction__c transfer = new Stock_Transaction__c(
      Type__c = 'Transfer',
      Inventory__c = inv.Id,
      Source_Warehouse__c = inv.Warehouse__c,
      Dest_Warehouse__c = warehouseB.Id,
      Quantity__c = 150
    );

    Test.startTest();
    insert transfer;
    Test.stopTest();

    // Verify quantity doesn't go negative
    Inventory__c updatedInv = [SELECT Quantity__c FROM Inventory__c WHERE Id = :inv.Id];
    Assert.areEqual(0, updatedInv.Quantity__c, 'Quantity should not go below 0');
  }

  @isTest
  static void testMultipleTransfersInBatch() {
    Warehouse__c warehouseA = [SELECT Id FROM Warehouse__c WHERE Name = 'Warehouse A' LIMIT 1];
    Warehouse__c warehouseB = [SELECT Id FROM Warehouse__c WHERE Name = 'Warehouse B' LIMIT 1];
    Inventory__c invA = [
      SELECT Id FROM Inventory__c WHERE Warehouse__c = :warehouseA.Id
      LIMIT 1
    ];
    Inventory__c invB = [
      SELECT Id FROM Inventory__c WHERE Warehouse__c = :warehouseB.Id
      LIMIT 1
    ];

    List<Stock_Transaction__c> transfers = new List<Stock_Transaction__c>{
      new Stock_Transaction__c(
        Type__c = 'Transfer',
        Inventory__c = invA.Id,
        To_Inventory__c = invB.Id,
        Source_Warehouse__c = warehouseA.Id,
        Dest_Warehouse__c = warehouseB.Id,
        Quantity__c = 10
      ),
      new Stock_Transaction__c(
        Type__c = 'Transfer',
        Inventory__c = invA.Id,
        To_Inventory__c = invB.Id,
        Source_Warehouse__c = warehouseA.Id,
        Dest_Warehouse__c = warehouseB.Id,
        Quantity__c = 15
      )
    };

    Test.startTest();
    insert transfers;
    Test.stopTest();

    Inventory__c updatedInvA = [SELECT Quantity__c FROM Inventory__c WHERE Id = :invA.Id];
    Inventory__c updatedInvB = [SELECT Quantity__c FROM Inventory__c WHERE Id = :invB.Id];

    Assert.areEqual(75, updatedInvA.Quantity__c, 'Source should decrease by 25 total');
    Assert.areEqual(75, updatedInvB.Quantity__c, 'Destination should increase by 25 total');
  }

  @isTest
  static void testTransferFailsWithoutDestinationInventoryAndNoExplicitSelection() {
    Warehouse__c warehouseA = [SELECT Id FROM Warehouse__c WHERE Name = 'Warehouse A' LIMIT 1];
    Warehouse__c warehouseC = new Warehouse__c(Name = 'Warehouse C');
    insert warehouseC;

    Inventory__c invA = [
      SELECT Id, Product__c FROM Inventory__c WHERE Warehouse__c = :warehouseA.Id
      LIMIT 1
    ];

    // Note: No inventory created in Warehouse C for this product
    Stock_Transaction__c transfer = new Stock_Transaction__c(
      Type__c = 'Transfer',
      Inventory__c = invA.Id,
      Dest_Warehouse__c = warehouseC.Id,
      Quantity__c = 10
    );

    Test.startTest();
    try {
      insert transfer;
      Assert.fail('Transfer should fail when destination inventory does not exist');
    } catch (DmlException e) {
      Assert.isTrue(
        e.getMessage().contains('No inventory found'),
        'Error should mention missing destination inventory'
      );
    }
    Test.stopTest();
  }

  @isTest
  static void testTransferSucceedsWithExplicitDestinationWhenNoAutoMatchExists() {
    Warehouse__c warehouseA = [SELECT Id FROM Warehouse__c WHERE Name = 'Warehouse A' LIMIT 1];
    Warehouse__c warehouseC = new Warehouse__c(Name = 'Warehouse C');
    insert warehouseC;

    Inventory__c invA = [
      SELECT Id FROM Inventory__c WHERE Warehouse__c = :warehouseA.Id
      LIMIT 1
    ];

    // Create an inventory in Warehouse C (not through auto-match)
    Product__c product = [SELECT Id FROM Product__c LIMIT 1];
    Inventory__c invC = new Inventory__c(
      Product__c = product.Id,
      Warehouse__c = warehouseC.Id,
      Quantity__c = 0
    );
    insert invC;

    // Transfer with explicit destination should succeed
    Stock_Transaction__c transfer = new Stock_Transaction__c(
      Type__c = 'Transfer',
      Inventory__c = invA.Id,
      To_Inventory__c = invC.Id,
      Source_Warehouse__c = warehouseA.Id,
      Dest_Warehouse__c = warehouseC.Id,
      Quantity__c = 10
    );

    Test.startTest();
    insert transfer;
    Test.stopTest();

    Inventory__c updatedInvA = [SELECT Quantity__c FROM Inventory__c WHERE Id = :invA.Id];
    Inventory__c updatedInvC = [SELECT Quantity__c FROM Inventory__c WHERE Id = :invC.Id];

    Assert.areEqual(90, updatedInvA.Quantity__c, 'Source should decrease by 10');
    Assert.areEqual(10, updatedInvC.Quantity__c, 'Destination should increase by 10');
  }

  @isTest
  static void testTransferFailsWithoutDestinationWarehouse() {
    Inventory__c inv = [
      SELECT Id, Warehouse__c FROM Inventory__c WHERE Quantity__c = 100
      LIMIT 1
    ];

    Stock_Transaction__c transfer = new Stock_Transaction__c(
      Type__c = 'Transfer',
      Inventory__c = inv.Id,
      Source_Warehouse__c = inv.Warehouse__c,
      Quantity__c = 10
    );

    Test.startTest();
    try {
      insert transfer;
      Assert.fail('Transfer should fail without destination warehouse or inventory');
    } catch (DmlException e) {
      Assert.isTrue(
        e.getMessage().contains('Destination Warehouse or'),
        'Error should mention missing destination specification'
      );
    }
    Test.stopTest();
  }
}
