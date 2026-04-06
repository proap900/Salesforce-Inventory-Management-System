@isTest
private class PurchaseOrderWorkspaceControllerTest {
  private static Supplier__c createSupplier() {
    Supplier__c supplierRecord = new Supplier__c(
      Name = 'Workspace Supplier',
      Is_Active__c = true,
      Email__c = 'supplier@example.com'
    );
    insert supplierRecord;
    return supplierRecord;
  }

  private static Warehouse__c createWarehouse() {
    Warehouse__c warehouseRecord = new Warehouse__c(
      Name = 'Workspace Warehouse',
      Is_Active__c = true,
      Capacity__c = 250,
      Location__c = 'Pune'
    );
    insert warehouseRecord;
    return warehouseRecord;
  }

  private static Product__c createProduct(String name, String sku, Decimal costPrice) {
    Product__c productRecord = new Product__c(
      Name = name,
      SKU__c = sku,
      Cost_Price__c = costPrice,
      Category__c = 'Raw Material',
      Unit_of_Measure__c = 'Each',
      Is_Active__c = true
    );
    insert productRecord;
    return productRecord;
  }

  private static Purchase_Order__c createPurchaseOrder(Id supplierId, Id warehouseId, String statusValue) {
    Purchase_Order__c purchaseOrderRecord = new Purchase_Order__c(
      Supplier__c = supplierId,
      Warehouse__c = warehouseId,
      Order_Date__c = Date.today(),
      Expected_Date__c = Date.today().addDays(7),
      Status__c = statusValue
    );
    insert purchaseOrderRecord;
    return purchaseOrderRecord;
  }

  private static void approvePurchaseOrder(Purchase_Order__c purchaseOrderRecord) {
    purchaseOrderRecord.Status__c = 'Submitted';
    update purchaseOrderRecord;
    purchaseOrderRecord.Status__c = 'Approved';
    update purchaseOrderRecord;
  }

  @isTest
  static void testGetPurchaseOrderWorkspaceDataReturnsHeaderAndLines() {
    Supplier__c supplierRecord = createSupplier();
    Warehouse__c warehouseRecord = createWarehouse();
    Product__c productRecord = createProduct('Workspace Product', 'WPR-12345678', 45);
    Purchase_Order__c purchaseOrderRecord = createPurchaseOrder(supplierRecord.Id, warehouseRecord.Id, 'Draft');

    PO_Line__c lineRecord = new PO_Line__c(
      Purchase_Order__c = purchaseOrderRecord.Id,
      Product__c = productRecord.Id,
      Quantity__c = 4,
      Unit_Price__c = 40
    );
    insert lineRecord;

    Test.startTest();
    PurchaseOrderWorkspaceController.PurchaseOrderWorkspaceData data =
      PurchaseOrderWorkspaceController.getPurchaseOrderWorkspaceData(purchaseOrderRecord.Id);
    Test.stopTest();

    System.assertEquals(purchaseOrderRecord.Id, data.purchaseOrderId);
    System.assertEquals(1, data.lineItems.size());
    System.assertEquals(true, data.canEditHeader);
    System.assertEquals(false, data.canReceive);
    System.assertNotEquals(null, data.referenceData, 'Reference data should be populated.');
    System.assertEquals(1, data.referenceData.suppliers.size(), 'Supplier list should be available.');
  }

  @isTest
  static void testSavePurchaseOrderWorkspaceUpdatesHeaderAndLines() {
    Supplier__c supplierRecord = createSupplier();
    Warehouse__c warehouseRecord = createWarehouse();
    Product__c productOne = createProduct('Workspace Product A', 'WPA-12345678', 30);
    Product__c productTwo = createProduct('Workspace Product B', 'WPB-12345678', 55);
    Purchase_Order__c purchaseOrderRecord = createPurchaseOrder(supplierRecord.Id, warehouseRecord.Id, 'Draft');

    PO_Line__c existingLine = new PO_Line__c(
      Purchase_Order__c = purchaseOrderRecord.Id,
      Product__c = productOne.Id,
      Quantity__c = 2,
      Unit_Price__c = 28
    );
    insert existingLine;

    PurchaseOrderWorkspaceController.PurchaseOrderWorkspaceSaveRequest request =
      new PurchaseOrderWorkspaceController.PurchaseOrderWorkspaceSaveRequest();
    request.purchaseOrderId = purchaseOrderRecord.Id;
    request.supplierId = supplierRecord.Id;
    request.warehouseId = warehouseRecord.Id;
    request.orderDate = Date.today();
    request.expectedDate = Date.today().addDays(10);
    request.status = 'Submitted';
    request.lineItems = new List<PurchaseOrderWorkspaceController.PurchaseOrderWorkspaceLineItemRequest>();

    PurchaseOrderWorkspaceController.PurchaseOrderWorkspaceLineItemRequest keepLine =
      new PurchaseOrderWorkspaceController.PurchaseOrderWorkspaceLineItemRequest();
    keepLine.id = existingLine.Id;
    keepLine.productId = productOne.Id;
    keepLine.quantity = 3;
    keepLine.unitPrice = 29;
    request.lineItems.add(keepLine);

    PurchaseOrderWorkspaceController.PurchaseOrderWorkspaceLineItemRequest newLine =
      new PurchaseOrderWorkspaceController.PurchaseOrderWorkspaceLineItemRequest();
    newLine.productId = productTwo.Id;
    newLine.quantity = 5;
    request.lineItems.add(newLine);

    Test.startTest();
    PurchaseOrderWorkspaceController.PurchaseOrderWorkspaceSaveResponse response =
      PurchaseOrderWorkspaceController.savePurchaseOrderWorkspace(request);
    Test.stopTest();

    System.assertEquals(2, response.lineCount);
    System.assertEquals('Submitted', response.status);
    System.assertEquals(true, response.editable);

    Purchase_Order__c savedPurchaseOrder = [
      SELECT Status__c, Expected_Date__c
      FROM Purchase_Order__c
      WHERE Id = :purchaseOrderRecord.Id
    ];
    System.assertEquals('Submitted', savedPurchaseOrder.Status__c);
    System.assertEquals(Date.today().addDays(10), savedPurchaseOrder.Expected_Date__c);

    List<PO_Line__c> savedLines = [
      SELECT Id, Quantity__c, Unit_Price__c, Product__c
      FROM PO_Line__c
      WHERE Purchase_Order__c = :purchaseOrderRecord.Id
      ORDER BY CreatedDate ASC
    ];
    System.assertEquals(2, savedLines.size(), 'Line delete/add should be reflected.');
  }

  @isTest
  static void testSaveApprovedPurchaseOrderReceivesLinesAndLocksWhenComplete() {
    Supplier__c supplierRecord = createSupplier();
    Warehouse__c warehouseRecord = createWarehouse();
    Product__c productOne = createProduct('Approved Product A', 'APA-12345678', 30);
    Product__c productTwo = createProduct('Approved Product B', 'APB-12345678', 55);
    Purchase_Order__c purchaseOrderRecord = createPurchaseOrder(supplierRecord.Id, warehouseRecord.Id, 'Draft');

    PO_Line__c firstLine = new PO_Line__c(
      Purchase_Order__c = purchaseOrderRecord.Id,
      Product__c = productOne.Id,
      Quantity__c = 4,
      Unit_Price__c = 28
    );
    PO_Line__c secondLine = new PO_Line__c(
      Purchase_Order__c = purchaseOrderRecord.Id,
      Product__c = productTwo.Id,
      Quantity__c = 5,
      Unit_Price__c = 52
    );
    insert new List<PO_Line__c>{ firstLine, secondLine };

    approvePurchaseOrder(purchaseOrderRecord);

    PurchaseOrderWorkspaceController.PurchaseOrderWorkspaceSaveRequest partialRequest =
      new PurchaseOrderWorkspaceController.PurchaseOrderWorkspaceSaveRequest();
    partialRequest.purchaseOrderId = purchaseOrderRecord.Id;
    partialRequest.supplierId = supplierRecord.Id;
    partialRequest.warehouseId = warehouseRecord.Id;
    partialRequest.orderDate = Date.today();
    partialRequest.expectedDate = Date.today().addDays(7);
    partialRequest.status = 'Approved';
    partialRequest.lineItems = new List<PurchaseOrderWorkspaceController.PurchaseOrderWorkspaceLineItemRequest>();

    PurchaseOrderWorkspaceController.PurchaseOrderWorkspaceLineItemRequest partialFirstLine =
      new PurchaseOrderWorkspaceController.PurchaseOrderWorkspaceLineItemRequest();
    partialFirstLine.id = firstLine.Id;
    partialFirstLine.receivedQty = 2;
    partialRequest.lineItems.add(partialFirstLine);

    PurchaseOrderWorkspaceController.PurchaseOrderWorkspaceLineItemRequest partialSecondLine =
      new PurchaseOrderWorkspaceController.PurchaseOrderWorkspaceLineItemRequest();
    partialSecondLine.id = secondLine.Id;
    partialSecondLine.receivedQty = 3;
    partialRequest.lineItems.add(partialSecondLine);

    Test.startTest();
    PurchaseOrderWorkspaceController.PurchaseOrderWorkspaceSaveResponse partialResponse =
      PurchaseOrderWorkspaceController.savePurchaseOrderWorkspace(partialRequest);

    System.assertEquals('Approved', partialResponse.status, 'The PO should remain Approved until every line is fully received.');
    System.assertEquals(true, partialResponse.editable, 'Approved POs should remain receipt-editable.');

    Purchase_Order__c partiallyReceivedPo = [
      SELECT Status__c, Total_Received_Qty__c
      FROM Purchase_Order__c
      WHERE Id = :purchaseOrderRecord.Id
    ];
    System.assertEquals('Approved', partiallyReceivedPo.Status__c);
    System.assertEquals(5, partiallyReceivedPo.Total_Received_Qty__c);

    PurchaseOrderWorkspaceController.PurchaseOrderWorkspaceSaveRequest fullRequest =
      new PurchaseOrderWorkspaceController.PurchaseOrderWorkspaceSaveRequest();
    fullRequest.purchaseOrderId = purchaseOrderRecord.Id;
    fullRequest.supplierId = supplierRecord.Id;
    fullRequest.warehouseId = warehouseRecord.Id;
    fullRequest.orderDate = Date.today();
    fullRequest.expectedDate = Date.today().addDays(7);
    fullRequest.status = 'Approved';
    fullRequest.lineItems = new List<PurchaseOrderWorkspaceController.PurchaseOrderWorkspaceLineItemRequest>();

    PurchaseOrderWorkspaceController.PurchaseOrderWorkspaceLineItemRequest fullFirstLine =
      new PurchaseOrderWorkspaceController.PurchaseOrderWorkspaceLineItemRequest();
    fullFirstLine.id = firstLine.Id;
    fullFirstLine.receivedQty = 4;
    fullRequest.lineItems.add(fullFirstLine);

    PurchaseOrderWorkspaceController.PurchaseOrderWorkspaceLineItemRequest fullSecondLine =
      new PurchaseOrderWorkspaceController.PurchaseOrderWorkspaceLineItemRequest();
    fullSecondLine.id = secondLine.Id;
    fullSecondLine.receivedQty = 5;
    fullRequest.lineItems.add(fullSecondLine);

    PurchaseOrderWorkspaceController.PurchaseOrderWorkspaceSaveResponse fullResponse =
      PurchaseOrderWorkspaceController.savePurchaseOrderWorkspace(fullRequest);
    Test.stopTest();

    System.assertEquals('Received', fullResponse.status, 'Fully received POs should auto-transition to Received.');
    System.assertEquals(false, fullResponse.editable, 'Received POs should be locked.');

    Purchase_Order__c fullyReceivedPo = [
      SELECT Status__c, Total_Received_Qty__c
      FROM Purchase_Order__c
      WHERE Id = :purchaseOrderRecord.Id
    ];
    System.assertEquals('Received', fullyReceivedPo.Status__c);
    System.assertEquals(9, fullyReceivedPo.Total_Received_Qty__c);
  }

  @isTest
  static void testSavePurchaseOrderWorkspaceRejectsCancelledPurchaseOrder() {
    Supplier__c supplierRecord = createSupplier();
    Warehouse__c warehouseRecord = createWarehouse();
    Product__c productRecord = createProduct('Cancelled Product', 'CLP-12345678', 60);
    Purchase_Order__c purchaseOrderRecord = createPurchaseOrder(supplierRecord.Id, warehouseRecord.Id, 'Draft');
    PO_Line__c lineRecord = new PO_Line__c(
      Purchase_Order__c = purchaseOrderRecord.Id,
      Product__c = productRecord.Id,
      Quantity__c = 1,
      Unit_Price__c = 55
    );
    insert lineRecord;

    purchaseOrderRecord.Status__c = 'Cancelled';
    update purchaseOrderRecord;

    PurchaseOrderWorkspaceController.PurchaseOrderWorkspaceSaveRequest request =
      new PurchaseOrderWorkspaceController.PurchaseOrderWorkspaceSaveRequest();
    request.purchaseOrderId = purchaseOrderRecord.Id;
    request.supplierId = supplierRecord.Id;
    request.warehouseId = warehouseRecord.Id;
    request.orderDate = Date.today();
    request.expectedDate = Date.today().addDays(7);
    request.status = 'Cancelled';
    request.lineItems = new List<PurchaseOrderWorkspaceController.PurchaseOrderWorkspaceLineItemRequest>();

    PurchaseOrderWorkspaceController.PurchaseOrderWorkspaceLineItemRequest lineRequest =
      new PurchaseOrderWorkspaceController.PurchaseOrderWorkspaceLineItemRequest();
    lineRequest.id = lineRecord.Id;
    lineRequest.receivedQty = 1;
    request.lineItems.add(lineRequest);

    Test.startTest();
    try {
      PurchaseOrderWorkspaceController.savePurchaseOrderWorkspace(request);
      System.assert(false, 'Cancelled purchase orders should not be editable.');
    } catch (AuraHandledException e) {
      System.assertNotEquals(null, e.getMessage(), 'A handled exception should be raised.');
    }
    Test.stopTest();
  }
}
