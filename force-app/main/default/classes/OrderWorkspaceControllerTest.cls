@isTest
private class OrderWorkspaceControllerTest {
  private static Warehouse__c createWarehouse() {
    Warehouse__c warehouseRecord = new Warehouse__c(
      Name = 'Order Workspace Warehouse',
      Is_Active__c = true,
      Capacity__c = 250,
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

  private static Order__c createOrder(Id warehouseId, String statusValue) {
    Order__c orderRecord = new Order__c(
      Customer_Name__c = 'Workspace Customer',
      Customer_Email__c = 'customer@example.com',
      Warehouse__c = warehouseId,
      Order_Date__c = Date.today(),
      Shipping_Address__c = '12 Market Road',
      Shipping_City__c = 'Pune',
      Shipping_State__c = 'MH',
      Shipping_Country__c = 'India',
      Shipping_Postal_Code__c = '411001',
      Shipping_Method__c = 'Ground',
      Status__c = statusValue
    );
    insert orderRecord;
    return orderRecord;
  }

  private static void confirmOrder(Order__c orderRecord) {
    orderRecord.Status__c = 'Confirmed';
    update orderRecord;
  }

  @isTest
  static void testGetOrderWorkspaceDataReturnsHeaderAndLines() {
    Warehouse__c warehouse = createWarehouse();
    Product__c product = createProduct('Workspace Product', 'WSP-12345678', 50);
    createInventory(product.Id, warehouse.Id, 100);
    Order__c orderRecord = createOrder(warehouse.Id, 'Draft');

    Order_Line_Item__c lineRecord = new Order_Line_Item__c(
      Order__c = orderRecord.Id,
      Product__c = product.Id,
      Quantity__c = 4,
      Unit_Price__c = 50
    );
    insert lineRecord;

    Test.startTest();
    OrderWorkspaceController.OrderWorkspaceData data = OrderWorkspaceController.getOrderWorkspaceData(orderRecord.Id);
    Test.stopTest();

    System.assertEquals(orderRecord.Id, data.orderId);
    System.assertEquals(1, data.lineItems.size());
    System.assertEquals(true, data.canEditHeader);
    System.assertEquals(false, data.canFulfill);
    System.assertNotEquals(null, data.referenceData, 'Reference data should be available.');
  }

  @isTest
  static void testSaveOrderWorkspaceUpdatesHeaderAndLines() {
    Warehouse__c warehouse = createWarehouse();
    Product__c productOne = createProduct('Workspace Product A', 'WPA-12345678', 40);
    Product__c productTwo = createProduct('Workspace Product B', 'WPB-12345678', 65);
    createInventory(productOne.Id, warehouse.Id, 100);
    createInventory(productTwo.Id, warehouse.Id, 100);
    Order__c orderRecord = createOrder(warehouse.Id, 'Draft');

    Order_Line_Item__c existingLine = new Order_Line_Item__c(
      Order__c = orderRecord.Id,
      Product__c = productOne.Id,
      Quantity__c = 2,
      Unit_Price__c = 40
    );
    insert existingLine;

    OrderWorkspaceController.OrderWorkspaceSaveRequest request = new OrderWorkspaceController.OrderWorkspaceSaveRequest();
    request.orderId = orderRecord.Id;
    request.customerName = 'Workspace Customer Updated';
    request.customerEmail = 'updated@example.com';
    request.warehouseId = warehouse.Id;
    request.orderDate = Date.today();
    request.shippingAddress = '12 Market Road';
    request.shippingCity = 'Pune';
    request.shippingState = 'MH';
    request.shippingCountry = 'India';
    request.shippingPostalCode = '411001';
    request.shippingMethod = 'Express';
    request.status = 'Confirmed';
    request.lineItems = new List<OrderWorkspaceController.OrderWorkspaceLineItemRequest>();

    OrderWorkspaceController.OrderWorkspaceLineItemRequest keepLine = new OrderWorkspaceController.OrderWorkspaceLineItemRequest();
    keepLine.id = existingLine.Id;
    keepLine.productId = productOne.Id;
    keepLine.quantity = 3;
    keepLine.unitPrice = 40;
    request.lineItems.add(keepLine);

    OrderWorkspaceController.OrderWorkspaceLineItemRequest newLine = new OrderWorkspaceController.OrderWorkspaceLineItemRequest();
    newLine.productId = productTwo.Id;
    newLine.quantity = 5;
    newLine.unitPrice = 65;
    request.lineItems.add(newLine);

    Test.startTest();
    OrderWorkspaceController.OrderWorkspaceSaveResponse response = OrderWorkspaceController.saveOrderWorkspace(request);
    Test.stopTest();

    System.assertEquals(2, response.lineCount);
    System.assertEquals('Confirmed', response.status);
    System.assertEquals(true, response.editable);

    Order__c savedOrder = [
      SELECT Status__c, Customer_Name__c, Shipping_Method__c
      FROM Order__c
      WHERE Id = :orderRecord.Id
    ];
    System.assertEquals('Confirmed', savedOrder.Status__c);
    System.assertEquals('Workspace Customer Updated', savedOrder.Customer_Name__c);
    System.assertEquals('Express', savedOrder.Shipping_Method__c);

    List<Order_Line_Item__c> savedLines = [
      SELECT Id, Quantity__c, Unit_Price__c, Product__c
      FROM Order_Line_Item__c
      WHERE Order__c = :orderRecord.Id
      ORDER BY CreatedDate ASC
    ];
    System.assertEquals(2, savedLines.size(), 'Line delete/add should be reflected.');
  }

  @isTest
  static void testSaveConfirmedOrderShipsLinesAndLocksWhenComplete() {
    Warehouse__c warehouse = createWarehouse();
    Product__c productOne = createProduct('Fulfillment Product A', 'FPA-12345678', 35);
    Product__c productTwo = createProduct('Fulfillment Product B', 'FPB-12345678', 55);
    createInventory(productOne.Id, warehouse.Id, 100);
    createInventory(productTwo.Id, warehouse.Id, 100);
    Order__c orderRecord = createOrder(warehouse.Id, 'Draft');

    Order_Line_Item__c firstLine = new Order_Line_Item__c(
      Order__c = orderRecord.Id,
      Product__c = productOne.Id,
      Quantity__c = 4,
      Unit_Price__c = 35
    );
    Order_Line_Item__c secondLine = new Order_Line_Item__c(
      Order__c = orderRecord.Id,
      Product__c = productTwo.Id,
      Quantity__c = 5,
      Unit_Price__c = 55
    );
    insert new List<Order_Line_Item__c>{ firstLine, secondLine };

    confirmOrder(orderRecord);

    OrderWorkspaceController.OrderWorkspaceSaveRequest partialRequest = new OrderWorkspaceController.OrderWorkspaceSaveRequest();
    partialRequest.orderId = orderRecord.Id;
    partialRequest.customerName = 'Workspace Customer';
    partialRequest.customerEmail = 'customer@example.com';
    partialRequest.warehouseId = warehouse.Id;
    partialRequest.orderDate = Date.today();
    partialRequest.shippingAddress = '12 Market Road';
    partialRequest.shippingCity = 'Pune';
    partialRequest.shippingState = 'MH';
    partialRequest.shippingCountry = 'India';
    partialRequest.shippingPostalCode = '411001';
    partialRequest.shippingMethod = 'Ground';
    partialRequest.status = 'Confirmed';
    partialRequest.lineItems = new List<OrderWorkspaceController.OrderWorkspaceLineItemRequest>();

    OrderWorkspaceController.OrderWorkspaceLineItemRequest partialFirstLine = new OrderWorkspaceController.OrderWorkspaceLineItemRequest();
    partialFirstLine.id = firstLine.Id;
    partialFirstLine.shippedQty = 2;
    partialRequest.lineItems.add(partialFirstLine);

    OrderWorkspaceController.OrderWorkspaceLineItemRequest partialSecondLine = new OrderWorkspaceController.OrderWorkspaceLineItemRequest();
    partialSecondLine.id = secondLine.Id;
    partialSecondLine.shippedQty = 3;
    partialRequest.lineItems.add(partialSecondLine);

    Test.startTest();
    OrderWorkspaceController.OrderWorkspaceSaveResponse partialResponse = OrderWorkspaceController.saveOrderWorkspace(partialRequest);

    System.assertEquals('Partially Fulfilled', partialResponse.status, 'The order should move to Partially Fulfilled when some lines are shipped.');
    System.assertEquals(true, partialResponse.editable, 'Partially fulfilled orders should remain fulfillment-editable.');

    Order__c partiallyShippedOrder = [
      SELECT Status__c, Total_Shipped_Qty__c
      FROM Order__c
      WHERE Id = :orderRecord.Id
    ];
    System.assertEquals('Partially Fulfilled', partiallyShippedOrder.Status__c);
    System.assertEquals(5, partiallyShippedOrder.Total_Shipped_Qty__c);

    OrderWorkspaceController.OrderWorkspaceData partialWorkspace = OrderWorkspaceController.getOrderWorkspaceData(orderRecord.Id);
    System.assertEquals(true, partialWorkspace.canFulfill, 'Partially fulfilled orders should remain editable for fulfillment.');

    OrderWorkspaceController.OrderWorkspaceSaveRequest fullRequest = new OrderWorkspaceController.OrderWorkspaceSaveRequest();
    fullRequest.orderId = orderRecord.Id;
    fullRequest.customerName = 'Workspace Customer';
    fullRequest.customerEmail = 'customer@example.com';
    fullRequest.warehouseId = warehouse.Id;
    fullRequest.orderDate = Date.today();
    fullRequest.shippingAddress = '12 Market Road';
    fullRequest.shippingCity = 'Pune';
    fullRequest.shippingState = 'MH';
    fullRequest.shippingCountry = 'India';
    fullRequest.shippingPostalCode = '411001';
    fullRequest.shippingMethod = 'Ground';
    fullRequest.status = 'Confirmed';
    fullRequest.lineItems = new List<OrderWorkspaceController.OrderWorkspaceLineItemRequest>();

    OrderWorkspaceController.OrderWorkspaceLineItemRequest fullFirstLine = new OrderWorkspaceController.OrderWorkspaceLineItemRequest();
    fullFirstLine.id = firstLine.Id;
    fullFirstLine.shippedQty = 4;
    fullRequest.lineItems.add(fullFirstLine);

    OrderWorkspaceController.OrderWorkspaceLineItemRequest fullSecondLine = new OrderWorkspaceController.OrderWorkspaceLineItemRequest();
    fullSecondLine.id = secondLine.Id;
    fullSecondLine.shippedQty = 5;
    fullRequest.lineItems.add(fullSecondLine);

    OrderWorkspaceController.OrderWorkspaceSaveResponse fullResponse = OrderWorkspaceController.saveOrderWorkspace(fullRequest);
    Test.stopTest();

    System.assertEquals('Fulfilled', fullResponse.status, 'Fully shipped orders should auto-transition to Fulfilled.');
    System.assertEquals(false, fullResponse.editable, 'Fulfilled orders should be locked.');

    Order__c fulfilledOrder = [
      SELECT Status__c, Total_Shipped_Qty__c
      FROM Order__c
      WHERE Id = :orderRecord.Id
    ];
    System.assertEquals('Fulfilled', fulfilledOrder.Status__c);
    System.assertEquals(9, fulfilledOrder.Total_Shipped_Qty__c);
  }

  @isTest
  static void testSaveOrderWorkspaceRejectsCancelledOrder() {
    Warehouse__c warehouse = createWarehouse();
    Product__c product = createProduct('Cancelled Product', 'CAN-12345678', 60);
    createInventory(product.Id, warehouse.Id, 100);
    Order__c orderRecord = createOrder(warehouse.Id, 'Draft');

    Order_Line_Item__c lineRecord = new Order_Line_Item__c(
      Order__c = orderRecord.Id,
      Product__c = product.Id,
      Quantity__c = 1,
      Unit_Price__c = 60
    );
    insert lineRecord;

    orderRecord.Status__c = 'Cancelled';
    update orderRecord;

    OrderWorkspaceController.OrderWorkspaceSaveRequest request = new OrderWorkspaceController.OrderWorkspaceSaveRequest();
    request.orderId = orderRecord.Id;
    request.customerName = 'Workspace Customer';
    request.customerEmail = 'customer@example.com';
    request.warehouseId = warehouse.Id;
    request.orderDate = Date.today();
    request.shippingAddress = '12 Market Road';
    request.shippingCity = 'Pune';
    request.shippingState = 'MH';
    request.shippingCountry = 'India';
    request.shippingPostalCode = '411001';
    request.shippingMethod = 'Ground';
    request.status = 'Cancelled';
    request.lineItems = new List<OrderWorkspaceController.OrderWorkspaceLineItemRequest>();

    OrderWorkspaceController.OrderWorkspaceLineItemRequest lineRequest = new OrderWorkspaceController.OrderWorkspaceLineItemRequest();
    lineRequest.id = lineRecord.Id;
    lineRequest.shippedQty = 1;
    request.lineItems.add(lineRequest);

    Test.startTest();
    try {
      OrderWorkspaceController.saveOrderWorkspace(request);
      System.assert(false, 'Cancelled orders should not be editable.');
    } catch (AuraHandledException e) {
      System.assertNotEquals(null, e.getMessage(), 'A handled exception should be raised.');
    }
    Test.stopTest();
  }
}