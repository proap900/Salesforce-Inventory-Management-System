@isTest
private class PurchaseOrderComposerControllerTest {
  private static Supplier__c createSupplier() {
    Supplier__c supplierRecord = new Supplier__c(
      Name = 'PO Composer Supplier',
      Is_Active__c = true,
      Rating__c = 'Approved',
      Lead_Time_Days__c = 8,
      Email__c = 'supplier@example.com'
    );
    insert supplierRecord;
    return supplierRecord;
  }

  private static Warehouse__c createWarehouse() {
    Warehouse__c warehouseRecord = new Warehouse__c(
      Name = 'PO Composer Warehouse',
      Is_Active__c = true,
      Capacity__c = 500,
      Location__c = 'Mumbai'
    );
    insert warehouseRecord;
    return warehouseRecord;
  }

  private static Product__c createProduct(String name, String sku, Decimal costPrice) {
    Product__c productRecord = new Product__c(
      Name = name,
      SKU__c = sku,
      Cost_Price__c = costPrice,
      Selling_Price__c = costPrice + 20,
      Category__c = 'Raw Material',
      Unit_of_Measure__c = 'Each',
      Is_Active__c = true
    );
    insert productRecord;
    return productRecord;
  }

  @isTest
  static void testGetPurchaseOrderComposerDataReturnsReferenceData() {
    createSupplier();
    createWarehouse();
    createProduct('PO Product A', 'POA-12345678', 50);

    Test.startTest();
    PurchaseOrderComposerController.PurchaseOrderComposerData data =
      PurchaseOrderComposerController.getPurchaseOrderComposerData();
    Test.stopTest();

    System.assert(data != null, 'Reference data should be returned.');
    System.assertEquals(1, data.suppliers.size(), 'One active supplier expected.');
    System.assertEquals(1, data.warehouses.size(), 'One active warehouse expected.');
    System.assertEquals(1, data.products.size(), 'One active product expected.');
    System.assertNotEquals(null, data.defaultOrderDate, 'Default order date should be present.');
    System.assertNotEquals(null, data.defaultExpectedDate, 'Default expected date should be present.');
    System.assertEquals('Draft', data.defaultStatus, 'Draft should be default status.');
  }

  @isTest
  static void testCreatePurchaseOrderCreatesParentAndLines() {
    Supplier__c supplierRecord = createSupplier();
    Warehouse__c warehouseRecord = createWarehouse();
    Product__c productOne = createProduct('PO Product B', 'POB-12345678', 75);
    Product__c productTwo = createProduct('PO Product C', 'POC-12345678', 60);

    PurchaseOrderComposerController.PurchaseOrderSaveRequest request =
      new PurchaseOrderComposerController.PurchaseOrderSaveRequest();
    request.supplierId = supplierRecord.Id;
    request.warehouseId = warehouseRecord.Id;
    request.orderDate = Date.today();
    request.expectedDate = Date.today().addDays(7);
    request.status = 'Draft';
    request.lineItems = new List<PurchaseOrderComposerController.PurchaseOrderLineRequest>();

    PurchaseOrderComposerController.PurchaseOrderLineRequest firstLine =
      new PurchaseOrderComposerController.PurchaseOrderLineRequest();
    firstLine.productId = productOne.Id;
    firstLine.quantity = 2;
    firstLine.unitPrice = 70;
    request.lineItems.add(firstLine);

    PurchaseOrderComposerController.PurchaseOrderLineRequest secondLine =
      new PurchaseOrderComposerController.PurchaseOrderLineRequest();
    secondLine.productId = productTwo.Id;
    secondLine.quantity = 3;
    request.lineItems.add(secondLine);

    Test.startTest();
    PurchaseOrderComposerController.PurchaseOrderSaveResponse response =
      PurchaseOrderComposerController.createPurchaseOrder(request);
    Test.stopTest();

    System.assertNotEquals(null, response.purchaseOrderId, 'Purchase order id should be returned.');
    System.assertEquals(2, response.lineCount, 'Two line items should be saved.');
    System.assertEquals(5, response.totalQuantity, 'Total quantity should sum line quantities.');
    System.assertEquals(320, response.totalAmount, 'Total amount should reflect line totals.');

    Purchase_Order__c savedPurchaseOrder = [
      SELECT Id, Name, PO_Number__c, Total_Amount__c, Total_Ordered_Qty__c, Status__c
      FROM Purchase_Order__c
      WHERE Id = :response.purchaseOrderId
    ];
    System.assert(String.isNotBlank(savedPurchaseOrder.Name), 'PO name should be auto-generated.');
    System.assert(String.isNotBlank(savedPurchaseOrder.PO_Number__c), 'PO number should be generated.');
    System.assertEquals('Draft', savedPurchaseOrder.Status__c, 'PO should remain Draft.');

    List<PO_Line__c> savedLines = [
      SELECT Id, Purchase_Order__c, Product__c, Quantity__c, Unit_Price__c, Line_Total__c
      FROM PO_Line__c
      WHERE Purchase_Order__c = :savedPurchaseOrder.Id
      ORDER BY CreatedDate ASC
    ];
    System.assertEquals(2, savedLines.size(), 'Two PO lines should be inserted.');
    System.assertEquals(140, savedLines[0].Line_Total__c, 'First line total should be quantity times unit price.');
    System.assertEquals(180, savedLines[1].Line_Total__c, 'Second line total should default from cost price.');
  }

  @isTest
  static void testCreatePurchaseOrderRequiresLineItems() {
    Supplier__c supplierRecord = createSupplier();
    Warehouse__c warehouseRecord = createWarehouse();

    PurchaseOrderComposerController.PurchaseOrderSaveRequest request =
      new PurchaseOrderComposerController.PurchaseOrderSaveRequest();
    request.supplierId = supplierRecord.Id;
    request.warehouseId = warehouseRecord.Id;
    request.orderDate = Date.today();
    request.expectedDate = Date.today().addDays(7);
    request.status = 'Draft';
    request.lineItems = new List<PurchaseOrderComposerController.PurchaseOrderLineRequest>();

    Test.startTest();
    Boolean rejected = false;
    try {
      PurchaseOrderComposerController.createPurchaseOrder(request);
    } catch (AuraHandledException e) {
      rejected = true;
      System.assertNotEquals(null, e.getMessage(), 'The controller should raise a handled exception.');
    }
    System.assert(rejected, 'An empty PO should not be saved.');
    Test.stopTest();
  }

  @isTest
  static void testCreateProductOptionCreatesActiveProduct() {
    PurchaseOrderComposerController.NewProductRequest request =
      new PurchaseOrderComposerController.NewProductRequest();
    request.name = 'PO New Product';
    request.sku = 'PNP-12345678';
    request.costPrice = 42;
    request.sellingPrice = 65;
    request.category = 'Raw Material';
    request.unitOfMeasure = 'Each';
    request.description = 'Created from purchase order composer test';

    Test.startTest();
    PurchaseOrderComposerController.PurchaseOrderProductOption response =
      PurchaseOrderComposerController.createProductOption(request);
    Test.stopTest();

    System.assertNotEquals(null, response, 'Created product response should be returned.');
    System.assertNotEquals(null, response.id, 'Created product id should be returned.');
    System.assertEquals('PO New Product', response.label, 'Response should include product name.');
    System.assertEquals('PNP-12345678', response.sku, 'Response should include normalized SKU.');
    System.assertEquals(42, response.costPrice, 'Response should include cost price.');
    System.assertEquals(65, response.sellingPrice, 'Response should include selling price.');

    Product__c createdProduct = [
      SELECT Name, SKU__c, Cost_Price__c, Selling_Price__c, Is_Active__c
      FROM Product__c
      WHERE Id = :response.id
      LIMIT 1
    ];
    System.assertEquals(true, createdProduct.Is_Active__c, 'Products created from composer should be active.');
  }

  @isTest
  static void testCreateProductOptionRejectsInvalidSku() {
    PurchaseOrderComposerController.NewProductRequest request =
      new PurchaseOrderComposerController.NewProductRequest();
    request.name = 'Bad SKU Product';
    request.sku = 'invalid-sku';
    request.costPrice = 30;
    request.sellingPrice = 40;
    request.category = 'Raw Material';
    request.unitOfMeasure = 'Each';

    Test.startTest();
    Boolean rejected = false;
    try {
      PurchaseOrderComposerController.createProductOption(request);
    } catch (AuraHandledException e) {
      rejected = true;
      System.assertNotEquals(null, e.getMessage(), 'A validation message should be returned for invalid SKU input.');
    }
    Test.stopTest();

    System.assertEquals(true, rejected, 'Invalid SKU should raise a handled exception.');
  }

  @isTest
  static void testGetProductOptionByIdReturnsProduct() {
    Product__c productRecord = createProduct('Lookup Product', 'LKP-12345678', 28);

    Test.startTest();
    PurchaseOrderComposerController.PurchaseOrderProductOption response =
      PurchaseOrderComposerController.getProductOptionById(productRecord.Id);
    Test.stopTest();

    System.assertNotEquals(null, response, 'A product option response should be returned.');
    System.assertEquals(productRecord.Id, response.id, 'Product ids should match.');
    System.assertEquals('Lookup Product', response.label, 'Product label should be returned.');
    System.assertEquals('LKP-12345678', response.sku, 'Product SKU should be returned.');
  }
}
