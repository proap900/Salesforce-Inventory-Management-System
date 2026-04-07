@isTest
private class InventoryStockBoardControllerTest {
  private static String skuSuffix() {
    return String.valueOf(DateTime.now().getTime()).right(8);
  }

  private static Warehouse__c createWarehouse(String nameValue, String locationValue) {
    Warehouse__c warehouseRecord = new Warehouse__c(
      Name = nameValue,
      Is_Active__c = true,
      Capacity__c = 500,
      Location__c = locationValue
    );
    insert warehouseRecord;
    return warehouseRecord;
  }

  private static Product__c createProduct(String nameValue, String skuPrefix) {
    Product__c productRecord = new Product__c(
      Name = nameValue,
      SKU__c = skuPrefix + '-' + skuSuffix(),
      Cost_Price__c = 100,
      Selling_Price__c = 140,
      Category__c = 'Finished',
      Unit_of_Measure__c = 'Each',
      Is_Active__c = true
    );
    insert productRecord;
    return productRecord;
  }

  private static Inventory__c createInventory(
    Id productId,
    Id warehouseId,
    Integer quantityValue,
    Integer reservedQtyValue,
    Integer reorderLevelValue,
    Integer maxLevelValue
  ) {
    Inventory__c inventoryRecord = new Inventory__c(
      Product__c = productId,
      Warehouse__c = warehouseId,
      Quantity__c = quantityValue,
      Reserved_Qty__c = reservedQtyValue,
      Reorder_Level__c = reorderLevelValue,
      Max_Level__c = maxLevelValue,
      Last_Count_Date__c = Date.today()
    );
    insert inventoryRecord;
    return inventoryRecord;
  }

  @isTest
  static void testGetInventoryStockBoardReturnsInventoryRowsAndOptions() {
    Warehouse__c warehouseOne = createWarehouse('Board Warehouse 1', 'North');
    Warehouse__c warehouseTwo = createWarehouse('Board Warehouse 2', 'South');

    Product__c productOne = createProduct('Board Product 1', 'AAA');
    Product__c productTwo = createProduct('Board Product 2', 'BBB');
    Product__c productThree = createProduct('Board Product 3', 'CCC');
    Product__c productFour = createProduct('Board Product 4', 'DDD');
    Product__c productFive = createProduct('Board Product 5', 'EEE');

    createInventory(productOne.Id, warehouseOne.Id, 0, 0, 10, 50);
    createInventory(productTwo.Id, warehouseOne.Id, 5, 0, 10, 50);
    createInventory(productThree.Id, warehouseTwo.Id, 50, 0, 10, 50);
    createInventory(productFour.Id, warehouseOne.Id, 22, 0, 10, 50);

    Test.startTest();
    InventoryStockBoardController.InventoryStockBoardResponse response = InventoryStockBoardController.getInventoryStockBoard(
      null,
      null,
      'all',
      null
    );
    Test.stopTest();

    System.assertEquals(4, response.summary.totalCount, 'Only inventory-backed product rows should be counted.');
    System.assertEquals(2, response.summary.noStockCount, 'One inventory row and one missing product should be no stock.');
    System.assertEquals(1, response.summary.lowStockCount, 'One inventory row should be low stock.');
    System.assertEquals(1, response.summary.fullStockCount, 'One inventory row should be full stock.');
    System.assertEquals(1, response.summary.healthyCount, 'One inventory row should be healthy.');
    System.assertEquals(2, response.warehouseOptions.size(), 'Both warehouses should be exposed as filters.');
    System.assertEquals(5, response.productOptions.size(), 'All active products should be exposed as filters.');
    System.assertEquals(4, response.rows.size(), 'Only inventory-backed rows should be returned by default.');
    System.assertEquals(productOne.Id, response.rows[0].productId, 'Rows should stay inventory-first and ordered by product name.');
    System.assertEquals('No Stock', response.rows[0].stockBucket, 'First inventory row should be classified as no stock.');
    System.assertEquals(productFour.Id, response.rows[3].productId, 'Fourth row should be the healthy product inventory.');
    System.assertNotEquals(null, response.refreshedAt, 'Refresh timestamp should be populated.');
  }

  @isTest
  static void testGetInventoryStockBoardReturnsRowsForSelectedProductAndPlaceholderWhenMissing() {
    Warehouse__c warehouseOne = createWarehouse('Filtered Warehouse 1', 'East');
    Warehouse__c warehouseTwo = createWarehouse('Filtered Warehouse 2', 'West');

    Product__c productOne = createProduct('Filtered Product 1', 'EEE');
    Product__c productTwo = createProduct('Filtered Product 2', 'FFF');
    Product__c productThree = createProduct('Filtered Product 3', 'GGG');
    Product__c productFour = createProduct('Filtered Product 4', 'HHH');
    Product__c productFive = createProduct('Filtered Product 5', 'III');

    createInventory(productOne.Id, warehouseOne.Id, 0, 0, 10, 50);
    createInventory(productTwo.Id, warehouseOne.Id, 4, 0, 10, 50);
    createInventory(productThree.Id, warehouseTwo.Id, 50, 0, 10, 50);
    createInventory(productFour.Id, warehouseOne.Id, 22, 0, 10, 50);

    Test.startTest();
    InventoryStockBoardController.InventoryStockBoardResponse noStockResponse = InventoryStockBoardController.getInventoryStockBoard(
      null,
      String.valueOf(productOne.Id),
      'all',
      null
    );
    InventoryStockBoardController.InventoryStockBoardResponse placeholderResponse = InventoryStockBoardController.getInventoryStockBoard(
      null,
      String.valueOf(productFive.Id),
      'all',
      null
    );
    InventoryStockBoardController.InventoryStockBoardResponse warehouseFilteredResponse = InventoryStockBoardController.getInventoryStockBoard(
      String.valueOf(warehouseOne.Id),
      String.valueOf(productFive.Id),
      'all',
      null
    );
    Test.stopTest();

    System.assertEquals(1, noStockResponse.rows.size(), 'Selected product with inventory should return its inventory rows.');
    System.assertEquals(productOne.Id, noStockResponse.rows[0].productId, 'Selected product inventory should be returned.');
    System.assertEquals('No Stock', noStockResponse.rows[0].stockBucket, 'Inventory with zero quantity should be no stock.');
    System.assertEquals(false, noStockResponse.rows[0].isPlaceholder, 'Inventory row should not be a placeholder.');
    System.assertEquals(1, noStockResponse.summary.noStockCount, 'Selected product inventory should count toward no stock.');

    System.assertEquals(1, placeholderResponse.rows.size(), 'Selected product without inventory should return one placeholder row.');
    System.assertEquals(productFive.Id, placeholderResponse.rows[0].productId, 'Placeholder row should belong to the selected product.');
    System.assertEquals(null, placeholderResponse.rows[0].inventoryId, 'Placeholder row should not have an inventory record.');
    System.assertEquals('No Stock', placeholderResponse.rows[0].stockBucket, 'Placeholder row should surface as no stock.');
    System.assertEquals('No Inventory', placeholderResponse.rows[0].stockStatus, 'Placeholder row should show a no inventory status message.');
    System.assertEquals(true, placeholderResponse.rows[0].isPlaceholder, 'Placeholder row should be marked as such.');
    System.assertEquals(1, placeholderResponse.summary.noStockCount, 'Missing product should count as no stock.');

    System.assertEquals(1, warehouseFilteredResponse.rows.size(), 'Warehouse-specific selection with no inventory should still return a placeholder row.');
    System.assertEquals('No inventory available', warehouseFilteredResponse.rows[0].inventoryDisplayLabel, 'Placeholder row should display a no inventory message.');
    System.assertEquals(warehouseOne.Name, warehouseFilteredResponse.rows[0].warehouseName, 'Placeholder row should reflect the selected warehouse context when no inventory exists there.');
    System.assertEquals(1, warehouseFilteredResponse.summary.noStockCount, 'Warehouse-specific missing product should count as no stock.');
  }
}
