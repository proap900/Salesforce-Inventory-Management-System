@IsTest
private class InventoryServiceTest {
  @TestSetup
  static void setupData() {
    Warehouse__c sourceWh = new Warehouse__c(Name = 'Main Warehouse');
    Warehouse__c destWh = new Warehouse__c(Name = 'Secondary Warehouse');
    insert new List<Warehouse__c>{ sourceWh, destWh };

    Product__c productRecord = new Product__c(
      Name = 'Test Product',
      SKU__c = 'ABC-12345',
      Cost_Price__c = 10,
      Selling_Price__c = 20,
      Is_Active__c = true
    );
    insert productRecord;

    insert new Inventory__c(
      Name = 'INV-ABC-MAIN',
      Product__c = productRecord.Id,
      Warehouse__c = sourceWh.Id,
      Quantity__c = 100,
      Reserved_Qty__c = 10,
      Reorder_Level__c = 20,
      Max_Level__c = 500
    );
  }

  @IsTest
  static void testReserveStockAndAvailability() {
    Inventory__c inventoryRecord = [
      SELECT Id, Quantity__c, Reserved_Qty__c
      FROM Inventory__c
      LIMIT 1
    ];

    Decimal availableBefore = InventoryService.getAvailableQuantity(
      inventoryRecord
    );
    System.assertEquals(
      90,
      availableBefore,
      'Available qty should be quantity minus reserved'
    );

    Test.startTest();
    InventoryService.reserveStock(inventoryRecord.Id, 5);
    Test.stopTest();

    Inventory__c refreshed = [
      SELECT Reserved_Qty__c
      FROM Inventory__c
      WHERE Id = :inventoryRecord.Id
    ];
    System.assertEquals(
      15,
      refreshed.Reserved_Qty__c,
      'Reserved quantity should increase by requested amount'
    );
  }

  @IsTest
  static void testCreateStockTransactionsInOutTransfer() {
    Warehouse__c sourceWh = [
      SELECT Id
      FROM Warehouse__c
      WHERE Name = 'Main Warehouse'
      LIMIT 1
    ];
    Warehouse__c destWh = [
      SELECT Id
      FROM Warehouse__c
      WHERE Name = 'Secondary Warehouse'
      LIMIT 1
    ];

    Test.startTest();
    InventoryService.createStockTransaction(
      'ABC-12345',
      sourceWh.Id,
      10,
      'Out',
      'ORD-1',
      null
    );
    InventoryService.createStockTransaction(
      'ABC-12345',
      sourceWh.Id,
      5,
      'In',
      'PO-1',
      null
    );
    InventoryService.createStockTransaction(
      'ABC-12345',
      sourceWh.Id,
      8,
      'Transfer',
      'TR-1',
      destWh.Id
    );
    Test.stopTest();

    List<Inventory__c> inventories = [
      SELECT Quantity__c, Warehouse__r.Name
      FROM Inventory__c
      WHERE Product__r.SKU__c = 'ABC-12345'
    ];

    Decimal mainQty = 0;
    Decimal secondaryQty = 0;
    for (Inventory__c inv : inventories) {
      if (inv.Warehouse__r.Name == 'Main Warehouse') {
        mainQty = inv.Quantity__c;
      }
      if (inv.Warehouse__r.Name == 'Secondary Warehouse') {
        secondaryQty = inv.Quantity__c;
      }
    }

    System.assertEquals(
      87,
      mainQty,
      'Main warehouse quantity should reflect out, in, and transfer operations'
    );
    System.assertEquals(
      8,
      secondaryQty,
      'Transfer should create/increase destination inventory quantity'
    );
  }

  @IsTest
  static void testLookupHelpersAndValidationBranches() {
    Warehouse__c sourceWh = [
      SELECT Id
      FROM Warehouse__c
      WHERE Name = 'Main Warehouse'
      LIMIT 1
    ];
    Inventory__c inventoryRecord = [
      SELECT Id
      FROM Inventory__c
      WHERE Warehouse__c = :sourceWh.Id
      LIMIT 1
    ];

    System.assertEquals(
      true,
      InventoryService.hasAvailableStock(inventoryRecord.Id, 1),
      'hasAvailableStock should return true for available qty'
    );
    System.assertEquals(
      1,
      InventoryService.getInventoryBySku('ABC-12345').size(),
      'SKU lookup should return seeded inventory'
    );
    System.assertEquals(
      1,
      InventoryService.getInventoryByWarehouse(sourceWh.Id).size(),
      'Warehouse lookup should return seeded inventory'
    );

    Boolean threwMissingSku = false;
    try {
      InventoryService.reserveStockBySku('BAD-00000', sourceWh.Id, 1);
    } catch (Exception ex) {
      threwMissingSku = true;
    }
    System.assertEquals(
      true,
      threwMissingSku,
      'reserveStockBySku should throw when inventory is missing'
    );

    Boolean threwTransferValidation = false;
    try {
      InventoryService.createStockTransaction(
        'ABC-12345',
        sourceWh.Id,
        1,
        'Transfer',
        'TR-INVALID',
        sourceWh.Id
      );
    } catch (Exception ex) {
      threwTransferValidation = true;
    }
    System.assertEquals(
      true,
      threwTransferValidation,
      'Transfer with same source and destination should throw validation error'
    );
  }

  @IsTest
  static void testBatchCreationAndReserveFailures() {
    Warehouse__c sourceWh = [
      SELECT Id
      FROM Warehouse__c
      WHERE Name = 'Main Warehouse'
      LIMIT 1
    ];

    Product__c newProduct = new Product__c(
      Name = 'Batch Product',
      SKU__c = 'BAT-12345',
      Cost_Price__c = 6,
      Selling_Price__c = 9,
      Is_Active__c = true
    );
    insert newProduct;

    Test.startTest();
    List<Stock_Transaction__c> created = InventoryService.createStockTransactions(
      new List<InventoryService.StockTransactionRequest>{
        new InventoryService.StockTransactionRequest(
          'BAT-12345',
          sourceWh.Id,
          7,
          'In',
          'PO-BAT',
          null
        )
      }
    );
    Test.stopTest();

    System.assertEquals(
      1,
      created.size(),
      'Batch API should create transactions for valid requests'
    );

    Inventory__c createdInventory = [
      SELECT Id, Quantity__c
      FROM Inventory__c
      WHERE Product__c = :newProduct.Id AND Warehouse__c = :sourceWh.Id
      LIMIT 1
    ];
    System.assertEquals(
      7,
      createdInventory.Quantity__c,
      'Missing inventory should be auto-created for stock-in requests'
    );

    Boolean reserveFailed = false;
    try {
      InventoryService.reserveStock(
        new Map<Id, Decimal>{ createdInventory.Id => 999 }
      );
    } catch (Exception ex) {
      reserveFailed = true;
    }
    System.assertEquals(
      true,
      reserveFailed,
      'Reserve should fail when requested quantity exceeds available stock'
    );
  }
}
