@isTest
private class OrderComposerControllerTest {
  private static Warehouse__c createWarehouse() {
    Warehouse__c warehouseRecord = new Warehouse__c(
      Name = 'Order Composer Warehouse',
      Is_Active__c = true,
      Capacity__c = 500,
      Location__c = 'Mumbai'
    );
    insert warehouseRecord;
    return warehouseRecord;
  }

  private static Product__c createProduct(String name, String sku, Decimal sellingPrice) {
    Decimal costPrice = sellingPrice > 10 ? sellingPrice - 10 : 1;
    Product__c productRecord = new Product__c(
      Name = name,
      SKU__c = sku,
      Cost_Price__c = costPrice,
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

  @isTest
  static void testGetOrderComposerDataReturnsReferenceData() {
    Warehouse__c warehouse = createWarehouse();
    Product__c product = createProduct('Composer Product A', 'CPA-12345678', 125);
    createInventory(product.Id, warehouse.Id, 50);

    Test.startTest();
    OrderComposerController.OrderComposerData data = OrderComposerController.getOrderComposerData();
    Test.stopTest();

    System.assertNotEquals(null, data, 'Composer data should be returned.');
    System.assertEquals('Draft', data.defaultStatus, 'Draft should be default order status.');
    System.assertEquals(3, data.shippingMethods.size(), 'Shipping methods should be available.');
    System.assertEquals(1, data.warehouses.size(), 'Active warehouse should be returned.');
    System.assertEquals(1, data.products.size(), 'Active product should be returned.');
    System.assertEquals(1, data.inventoryLevels.size(), 'Inventory levels should be returned for active product/warehouse combinations.');
  }

  @isTest
  static void testCreateOrderCreatesParentAndLines() {
    Warehouse__c warehouse = createWarehouse();
    Product__c productOne = createProduct('Composer Product B', 'CPB-12345678', 80);
    Product__c productTwo = createProduct('Composer Product C', 'CPC-12345678', 45);
    createInventory(productOne.Id, warehouse.Id, 100);
    createInventory(productTwo.Id, warehouse.Id, 100);

    OrderComposerController.OrderSaveRequest request = new OrderComposerController.OrderSaveRequest();
    request.customerName = 'Order Composer Customer';
    request.customerEmail = 'customer@example.com';
    request.warehouseId = warehouse.Id;
    request.orderDate = Date.today();
    request.shippingMethod = 'Ground';
    request.status = 'Draft';
    request.lineItems = new List<OrderComposerController.OrderLineRequest>();

    OrderComposerController.OrderLineRequest firstLine = new OrderComposerController.OrderLineRequest();
    firstLine.productId = productOne.Id;
    firstLine.quantity = 2;
    request.lineItems.add(firstLine);

    OrderComposerController.OrderLineRequest secondLine = new OrderComposerController.OrderLineRequest();
    secondLine.productId = productTwo.Id;
    secondLine.quantity = 3;
    request.lineItems.add(secondLine);

    Test.startTest();
    OrderComposerController.OrderSaveResponse response = OrderComposerController.createOrder(request);
    Test.stopTest();

    System.assertNotEquals(null, response.orderId, 'Order id should be returned.');
    System.assertEquals(2, response.lineCount, 'Two line items should be saved.');
    System.assertEquals(5, response.totalQuantity, 'Total quantity should sum the line quantities.');
    System.assertEquals(295, response.totalAmount, 'Total amount should reflect selling-price totals.');

    Order__c savedOrder = [
      SELECT Id, Name, Order_Number__c, Status__c, Customer_Name__c, Customer_Email__c, Total_Ordered_Qty__c, Total_Amount__c
      FROM Order__c
      WHERE Id = :response.orderId
    ];
    System.assertEquals('Order Composer Customer', savedOrder.Customer_Name__c, 'Customer name should persist.');
    System.assertEquals('Draft', savedOrder.Status__c, 'Order should remain Draft.');

    List<Order_Line_Item__c> savedLines = [
      SELECT Id, Order__c, Product__c, Quantity__c, Unit_Price__c, Line_Total__c
      FROM Order_Line_Item__c
      WHERE Order__c = :savedOrder.Id
      ORDER BY CreatedDate ASC
    ];
    System.assertEquals(2, savedLines.size(), 'Two order lines should be inserted.');
    System.assertEquals(160, savedLines[0].Line_Total__c, 'First line total should match selling price.');
    System.assertEquals(135, savedLines[1].Line_Total__c, 'Second line total should match selling price.');
  }

  @isTest
  static void testCreateOrderRejectsWhenInventoryMissing() {
    Warehouse__c warehouse = createWarehouse();
    Product__c product = createProduct('Composer Product D', 'CPD-12345678', 55);

    OrderComposerController.OrderSaveRequest request = new OrderComposerController.OrderSaveRequest();
    request.customerName = 'Inventory Missing Customer';
    request.customerEmail = 'inventory.missing@example.com';
    request.warehouseId = warehouse.Id;
    request.orderDate = Date.today();
    request.shippingMethod = 'Ground';
    request.status = 'Draft';
    request.lineItems = new List<OrderComposerController.OrderLineRequest>();

    OrderComposerController.OrderLineRequest line = new OrderComposerController.OrderLineRequest();
    line.productId = product.Id;
    line.quantity = 2;
    request.lineItems.add(line);

    Test.startTest();
    Boolean rejected = false;
    try {
      OrderComposerController.createOrder(request);
    } catch (AuraHandledException e) {
      rejected = true;
      System.assertNotEquals(
        null,
        e.getMessage(),
        'Expected missing inventory validation to raise a handled exception.'
      );
    }
    Test.stopTest();

    System.assertEquals(true, rejected, 'Order create should fail when inventory is missing.');
  }

  @isTest
  static void testCreateOrderRejectsWhenInsufficientStock() {
    Warehouse__c warehouse = createWarehouse();
    Product__c product = createProduct('Composer Product E', 'CPE-12345678', 70);
    createInventory(product.Id, warehouse.Id, 1);

    OrderComposerController.OrderSaveRequest request = new OrderComposerController.OrderSaveRequest();
    request.customerName = 'Insufficient Stock Customer';
    request.customerEmail = 'insufficient.stock@example.com';
    request.warehouseId = warehouse.Id;
    request.orderDate = Date.today();
    request.shippingMethod = 'Ground';
    request.status = 'Draft';
    request.lineItems = new List<OrderComposerController.OrderLineRequest>();

    OrderComposerController.OrderLineRequest line = new OrderComposerController.OrderLineRequest();
    line.productId = product.Id;
    line.quantity = 3;
    request.lineItems.add(line);

    Test.startTest();
    Boolean rejected = false;
    try {
      OrderComposerController.createOrder(request);
    } catch (AuraHandledException e) {
      rejected = true;
      System.assertNotEquals(
        null,
        e.getMessage(),
        'Expected insufficient stock validation to raise a handled exception.'
      );
    }
    Test.stopTest();

    System.assertEquals(true, rejected, 'Order create should fail when stock is insufficient.');
  }
}