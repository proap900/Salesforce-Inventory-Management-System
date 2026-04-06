@isTest
private class OrderLineItemTriggerHandlerTest {
  private static Warehouse__c createWarehouse() {
    Warehouse__c warehouseRecord = new Warehouse__c(
      Name = 'Order Line Warehouse',
      Is_Active__c = true,
      Capacity__c = 200,
      Location__c = 'Pune'
    );
    insert warehouseRecord;
    return warehouseRecord;
  }

  private static Product__c createProduct(String name, String sku, Decimal sellingPrice) {
    Product__c productRecord = new Product__c(
      Name = name,
      SKU__c = sku,
      Selling_Price__c = sellingPrice,
      Category__c = 'Finished',
      Unit_of_Measure__c = 'Each',
      Is_Active__c = true
    );
    insert productRecord;
    return productRecord;
  }

  private static void createInventory(Id productId, Id warehouseId, Decimal quantity) {
    insert new Inventory__c(
      Name = 'Inventory ' + String.valueOf(productId).right(6),
      Product__c = productId,
      Warehouse__c = warehouseId,
      Quantity__c = quantity,
      Reserved_Qty__c = 0
    );
  }

  private static Order__c createOrder(Id warehouseId) {
    Order__c orderRecord = new Order__c(
      Customer_Name__c = 'Trigger Customer',
      Customer_Email__c = 'trigger@example.com',
      Warehouse__c = warehouseId,
      Order_Date__c = Date.today(),
      Shipping_Address__c = '12 Market Road',
      Shipping_City__c = 'Pune',
      Shipping_State__c = 'MH',
      Shipping_Country__c = 'India',
      Shipping_Postal_Code__c = '411001',
      Shipping_Method__c = 'Ground',
      Status__c = 'Draft'
    );
    insert orderRecord;
    return orderRecord;
  }

  @isTest
  static void testBeforeInsertSetsUnitPriceAndAfterInsertReservesInventory() {
    Warehouse__c warehouse = createWarehouse();
    Product__c product = createProduct('Trigger Product A', 'TPA-12345678', 45);
    createInventory(product.Id, warehouse.Id, 25);
    Order__c orderRecord = createOrder(warehouse.Id);

    Test.startTest();
    Order_Line_Item__c lineRecord = new Order_Line_Item__c(
      Order__c = orderRecord.Id,
      Product__c = product.Id,
      Quantity__c = 3
    );
    insert lineRecord;
    Test.stopTest();

    Order_Line_Item__c savedLine = [
      SELECT Unit_Price__c, Reserved__c, Quantity__c
      FROM Order_Line_Item__c
      WHERE Id = :lineRecord.Id
    ];
    System.assertEquals(45, savedLine.Unit_Price__c, 'Unit price should be copied from the product selling price.');
    System.assertEquals(true, savedLine.Reserved__c, 'Line item should be marked reserved after insert.');

    Inventory__c inventoryRecord = [
      SELECT Reserved_Qty__c, Available_Qty__c
      FROM Inventory__c
      WHERE Product__c = :product.Id AND Warehouse__c = :warehouse.Id
      LIMIT 1
    ];
    System.assertEquals(3, inventoryRecord.Reserved_Qty__c, 'Inventory should be reserved for the inserted quantity.');
    System.assertEquals(22, inventoryRecord.Available_Qty__c, 'Available quantity should be reduced by the reserved quantity.');
  }

  @isTest
  static void testBeforeUpdateRefreshesUnitPriceWhenProductChanges() {
    Warehouse__c warehouse = createWarehouse();
    Product__c productOne = createProduct('Trigger Product B', 'TPB-12345678', 30);
    Product__c productTwo = createProduct('Trigger Product C', 'TPC-12345678', 75);
    createInventory(productOne.Id, warehouse.Id, 25);
    createInventory(productTwo.Id, warehouse.Id, 25);
    Order__c orderRecord = createOrder(warehouse.Id);

    Order_Line_Item__c lineRecord = new Order_Line_Item__c(
      Order__c = orderRecord.Id,
      Product__c = productOne.Id,
      Quantity__c = 2
    );
    insert lineRecord;

    lineRecord.Product__c = productTwo.Id;
    lineRecord.Quantity__c = 4;

    Test.startTest();
    update lineRecord;
    Test.stopTest();

    Order_Line_Item__c savedLine = [
      SELECT Product__c, Unit_Price__c, Quantity__c
      FROM Order_Line_Item__c
      WHERE Id = :lineRecord.Id
    ];
    System.assertEquals(productTwo.Id, savedLine.Product__c, 'Product should update on the line item.');
    System.assertEquals(75, savedLine.Unit_Price__c, 'Unit price should refresh from the new product.');
    System.assertEquals(4, savedLine.Quantity__c, 'Quantity update should persist.');
  }

  @isTest
  static void testBeforeUpdateLeavesUnitPriceWhenProductDoesNotChange() {
    Warehouse__c warehouse = createWarehouse();
    Product__c product = createProduct('Trigger Product F', 'TPF-12345678', 55);
    createInventory(product.Id, warehouse.Id, 25);
    Order__c orderRecord = createOrder(warehouse.Id);

    Order_Line_Item__c lineRecord = new Order_Line_Item__c(
      Order__c = orderRecord.Id,
      Product__c = product.Id,
      Quantity__c = 2
    );
    insert lineRecord;

    lineRecord.Quantity__c = 5;

    Test.startTest();
    update lineRecord;
    Test.stopTest();

    Order_Line_Item__c savedLine = [
      SELECT Product__c, Unit_Price__c, Quantity__c
      FROM Order_Line_Item__c
      WHERE Id = :lineRecord.Id
    ];
    System.assertEquals(product.Id, savedLine.Product__c, 'Product should remain unchanged.');
    System.assertEquals(55, savedLine.Unit_Price__c, 'Unit price should stay aligned to the same product.');
    System.assertEquals(5, savedLine.Quantity__c, 'Quantity update should persist.');
  }

  @isTest
  static void testAfterInsertRejectsInvalidQuantityAndInsufficientStock() {
    Warehouse__c warehouse = createWarehouse();
    Product__c product = createProduct('Trigger Product D', 'TPD-12345678', 60);
    createInventory(product.Id, warehouse.Id, 1);
    Order__c orderRecord = createOrder(warehouse.Id);

    Test.startTest();
    Boolean quantityRejected = false;
    try {
      insert new Order_Line_Item__c(
        Order__c = orderRecord.Id,
        Product__c = product.Id,
        Quantity__c = 0
      );
    } catch (DmlException e) {
      quantityRejected = e.getMessage().contains('Quantity must be greater than 0');
    }
    System.assert(quantityRejected, 'Zero quantity should be rejected.');

    Boolean stockRejected = false;
    try {
      insert new Order_Line_Item__c(
        Order__c = orderRecord.Id,
        Product__c = product.Id,
        Quantity__c = 3
      );
    } catch (DmlException e) {
      stockRejected = e.getMessage().contains('Insufficient stock for this product');
    }
    System.assert(stockRejected, 'Insufficient stock should be rejected.');
    Test.stopTest();
  }

  @isTest
  static void testAfterInsertRejectsMissingInventory() {
    Warehouse__c warehouse = createWarehouse();
    Product__c product = createProduct('Trigger Product G', 'TPG-12345678', 40);
    Order__c orderRecord = createOrder(warehouse.Id);

    Test.startTest();
    Boolean inventoryRejected = false;
    try {
      insert new Order_Line_Item__c(
        Order__c = orderRecord.Id,
        Product__c = product.Id,
        Quantity__c = 1
      );
    } catch (DmlException e) {
      inventoryRejected = e.getMessage().contains('No inventory record exists for this product in the order warehouse');
    }
    System.assert(inventoryRejected, 'Missing inventory should be rejected.');
    Test.stopTest();
  }

  @isTest
  static void testBeforeDeleteBlocksFulfilledAndCancelledOrders() {
    Warehouse__c warehouse = createWarehouse();
    Product__c product = createProduct('Trigger Product E', 'TPE-12345678', 20);
    createInventory(product.Id, warehouse.Id, 25);
    Order__c orderRecord = createOrder(warehouse.Id);

    Order_Line_Item__c lineRecord = new Order_Line_Item__c(
      Order__c = orderRecord.Id,
      Product__c = product.Id,
      Quantity__c = 1
    );
    insert lineRecord;

    orderRecord.Status__c = 'Cancelled';
    update orderRecord;

    Test.startTest();
    Boolean deleteBlocked = false;
    try {
      delete lineRecord;
    } catch (DmlException e) {
      deleteBlocked = e.getMessage().contains('cannot be deleted from fulfilled or cancelled orders');
    }
    System.assert(deleteBlocked, 'Deleting line items from cancelled orders should be blocked.');
    Test.stopTest();
  }
}
