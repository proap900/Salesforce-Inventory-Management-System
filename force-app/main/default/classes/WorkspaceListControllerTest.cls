@isTest
private class WorkspaceListControllerTest {
  private static Warehouse__c createWarehouse() {
    Warehouse__c warehouse = new Warehouse__c(
      Name = 'WS List Warehouse',
      Is_Active__c = true,
      Capacity__c = 500,
      Location__c = 'Pune'
    );
    insert warehouse;
    return warehouse;
  }

  private static Supplier__c createSupplier() {
    Supplier__c supplier = new Supplier__c(
      Name = 'WS List Supplier',
      Is_Active__c = true,
      Email__c = 'supplier-ws@example.com',
      Lead_Time_Days__c = 7
    );
    insert supplier;
    return supplier;
  }

  private static Product__c createProduct(String name, String sku) {
    Product__c product = new Product__c(
      Name = name,
      SKU__c = sku,
      Is_Active__c = true,
      Category__c = 'Finished',
      Unit_of_Measure__c = 'Each',
      Cost_Price__c = 50,
      Selling_Price__c = 75
    );
    insert product;
    return product;
  }

  private static void ensureInventory(Id productId, Id warehouseId, Decimal qty) {
    insert new Inventory__c(
      Name = 'WS Inventory ' + String.valueOf(productId).right(6),
      Product__c = productId,
      Warehouse__c = warehouseId,
      Quantity__c = qty,
      Reserved_Qty__c = 0
    );
  }

  private static Order__c createConfirmedOrderWithLine(
    Id warehouseId,
    Id productId,
    Decimal qty
  ) {
    Order__c orderRecord = new Order__c(
      Customer_Name__c = 'Workspace Customer',
      Customer_Email__c = 'workspace.customer@example.com',
      Warehouse__c = warehouseId,
      Order_Date__c = Date.today(),
      Shipping_Method__c = 'Ground',
      Shipping_Address__c = '12 Main Road',
      Shipping_City__c = 'Pune',
      Shipping_State__c = 'MH',
      Shipping_Country__c = 'India',
      Shipping_Postal_Code__c = '411001',
      Status__c = 'Draft'
    );
    insert orderRecord;

    insert new Order_Line_Item__c(
      Order__c = orderRecord.Id,
      Product__c = productId,
      Quantity__c = qty,
      Unit_Price__c = 75
    );

    orderRecord.Status__c = 'Confirmed';
    update orderRecord;
    return orderRecord;
  }

  private static Purchase_Order__c createApprovedPurchaseOrderWithLine(
    Id supplierId,
    Id warehouseId,
    Id productId,
    Decimal qty
  ) {
    Purchase_Order__c poRecord = new Purchase_Order__c(
      Supplier__c = supplierId,
      Warehouse__c = warehouseId,
      Order_Date__c = Date.today(),
      Expected_Date__c = Date.today().addDays(3),
      Status__c = 'Draft'
    );
    insert poRecord;

    insert new PO_Line__c(
      Purchase_Order__c = poRecord.Id,
      Product__c = productId,
      Quantity__c = qty,
      Unit_Price__c = 52
    );

    poRecord.Status__c = 'Submitted';
    update poRecord;
    poRecord.Status__c = 'Approved';
    update poRecord;

    return poRecord;
  }

  @isTest
  static void testGetWorkspaceItemsForOrders() {
    Warehouse__c warehouse = createWarehouse();
    Product__c product = createProduct('WS Product A', 'WPA-12345678');
    ensureInventory(product.Id, warehouse.Id, 100);
    Order__c orderRecord = createConfirmedOrderWithLine(warehouse.Id, product.Id, 5);

    Test.startTest();
    WorkspaceListController.WorkspaceListResponse response =
      WorkspaceListController.getWorkspaceItems('Order__c', 'All', null, 'all', 50);
    Test.stopTest();

    System.assertNotEquals(null, response, 'Response should be returned.');
    System.assertEquals('Order__c', response.objectApiName, 'Object mode should match Order.');
    System.assert(response.rows.size() > 0, 'At least one row should be returned.');

    Boolean found = false;
    for (WorkspaceListController.WorkspaceRow row : response.rows) {
      if (row.recordId == orderRecord.Id) {
        found = true;
        System.assertEquals('Confirmed', row.status, 'Order should be in Confirmed status.');
        System.assertEquals(true, row.isEditable, 'Confirmed orders should be editable.');
        System.assertEquals(true, row.canQuickComplete, 'Confirmed orders should allow quick fulfill.');
      }
    }
    System.assertEquals(true, found, 'Created Order should exist in response.');
  }

  @isTest
  static void testUpdateStatusAndQuickCompleteForOrder() {
    Warehouse__c warehouse = createWarehouse();
    Product__c product = createProduct('WS Product B', 'WPB-12345678');
    ensureInventory(product.Id, warehouse.Id, 100);
    Order__c orderRecord = createConfirmedOrderWithLine(warehouse.Id, product.Id, 4);

    Test.startTest();
    WorkspaceListController.WorkspaceActionResult statusResult =
      WorkspaceListController.updateRecordStatus('Order__c', orderRecord.Id, 'Partially Fulfilled');
    WorkspaceListController.WorkspaceActionResult quickResult =
      WorkspaceListController.quickCompleteRecord('Order__c', orderRecord.Id);
    Test.stopTest();

    System.assertEquals('Partially Fulfilled', statusResult.row.status, 'Status should update through controller.');

    Order__c refreshedOrder = [SELECT Status__c FROM Order__c WHERE Id = :orderRecord.Id LIMIT 1];
    Order_Line_Item__c refreshedLine = [
      SELECT Quantity__c, Shipped_Qty__c
      FROM Order_Line_Item__c
      WHERE Order__c = :orderRecord.Id
      LIMIT 1
    ];

    System.assertEquals('Fulfilled', refreshedOrder.Status__c, 'Quick complete should set order status to Fulfilled.');
    System.assertEquals(refreshedLine.Quantity__c, refreshedLine.Shipped_Qty__c, 'Shipped qty should match ordered qty after quick complete.');
    System.assertEquals('Fulfilled', quickResult.row.status, 'Returned row should show fulfilled status.');
  }

  @isTest
  static void testQuickCompleteForPurchaseOrder() {
    Warehouse__c warehouse = createWarehouse();
    Supplier__c supplier = createSupplier();
    Product__c product = createProduct('WS Product C', 'WPC-12345678');
    ensureInventory(product.Id, warehouse.Id, 20);

    Purchase_Order__c poRecord = createApprovedPurchaseOrderWithLine(
      supplier.Id,
      warehouse.Id,
      product.Id,
      6
    );

    Test.startTest();
    WorkspaceListController.WorkspaceActionResult quickResult =
      WorkspaceListController.quickCompleteRecord('Purchase_Order__c', poRecord.Id);
    WorkspaceListController.WorkspaceActionResult statusResult =
      WorkspaceListController.updateRecordStatus('Purchase_Order__c', poRecord.Id, 'Closed');
    Test.stopTest();

    PO_Line__c refreshedLine = [
      SELECT Quantity__c, Received_Qty__c
      FROM PO_Line__c
      WHERE Purchase_Order__c = :poRecord.Id
      LIMIT 1
    ];
    Purchase_Order__c refreshedPo = [
      SELECT Status__c
      FROM Purchase_Order__c
      WHERE Id = :poRecord.Id
      LIMIT 1
    ];

    System.assertEquals(
      refreshedLine.Quantity__c,
      refreshedLine.Received_Qty__c,
      'Received qty should match ordered qty after quick receive.'
    );
    System.assertEquals('Closed', refreshedPo.Status__c, 'Status should be closable after quick receive.');
    System.assertEquals('Received', quickResult.row.status, 'Quick action should move Approved PO to Received.');
    System.assertEquals('Closed', statusResult.row.status, 'Inline status update should move Received PO to Closed.');
  }

  @isTest
  static void testInvalidStatusChangeThrows() {
    Warehouse__c warehouse = createWarehouse();
    Product__c product = createProduct('WS Product D', 'WPD-12345678');
    ensureInventory(product.Id, warehouse.Id, 100);
    Order__c orderRecord = createConfirmedOrderWithLine(warehouse.Id, product.Id, 2);

    Boolean threwError = false;

    Test.startTest();
    try {
      WorkspaceListController.updateRecordStatus('Order__c', orderRecord.Id, 'Draft');
    } catch (AuraHandledException e) {
      threwError = true;
      System.assertNotEquals(null, e.getMessage(), 'Expected an exception message for blocked transition.');
    }
    Test.stopTest();

    System.assertEquals(true, threwError, 'Invalid transition should throw AuraHandledException.');
  }

  @isTest
  static void testUnsupportedObjectThrows() {
    Boolean threwError = false;

    Test.startTest();
    try {
      WorkspaceListController.getWorkspaceItems('Account', 'All', null, 'all', 10);
    } catch (AuraHandledException e) {
      threwError = true;
      System.assertNotEquals(null, e.getMessage(), 'Expected an exception message for unsupported object.');
    }
    Test.stopTest();

    System.assertEquals(true, threwError, 'Unsupported object should throw AuraHandledException.');
  }
}
