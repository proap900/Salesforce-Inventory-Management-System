@isTest
private class InvoiceBillControllerTest {
  private static Warehouse__c createWarehouse() {
    Warehouse__c warehouseRecord = new Warehouse__c(
      Name = 'Test Warehouse',
      Is_Active__c = true,
      Capacity__c = 1000,
      Location__c = 'Pune'
    );
    insert warehouseRecord;
    return warehouseRecord;
  }

  private static Product__c createProduct() {
    Product__c productRecord = new Product__c(
      Name = 'Invoice Test Product',
      SKU__c = 'INV-12345678',
      Cost_Price__c = 25,
      Selling_Price__c = 40,
      Category__c = 'Finished',
      Unit_of_Measure__c = 'Each',
      Is_Active__c = true
    );
    insert productRecord;
    return productRecord;
  }

  private static Order__c createOrder(Id warehouseId) {
    Order__c orderRecord = new Order__c(
      Customer_Name__c = 'Invoice Customer',
      Customer_Email__c = 'customer@example.com',
      Status__c = 'Draft',
      Warehouse__c = warehouseId,
      Shipping_Address__c = '123 Market Street',
      Shipping_City__c = 'Mumbai',
      Shipping_State__c = 'MH',
      Shipping_Country__c = 'India',
      Shipping_Postal_Code__c = '400001'
    );
    insert orderRecord;
    return orderRecord;
  }

  private static void createInventory(Id warehouseId, Id productId) {
    Inventory__c inventoryRecord = new Inventory__c(
      Warehouse__c = warehouseId,
      Product__c = productId,
      Quantity__c = 100,
      Reserved_Qty__c = 0
    );
    insert inventoryRecord;
  }

  private static Order_Line_Item__c createOrderLine(Id orderId, Id productId) {
    Order_Line_Item__c lineItem = new Order_Line_Item__c(
      Order__c = orderId,
      Product__c = productId,
      Quantity__c = 3
    );
    insert lineItem;
    return lineItem;
  }

  @isTest
  static void testGetInvoiceBillDataReturnsInvoiceDetailsAndLineItems() {
    Warehouse__c warehouseRecord = createWarehouse();
    Product__c productRecord = createProduct();
    createInventory(warehouseRecord.Id, productRecord.Id);
    Order__c orderRecord = createOrder(warehouseRecord.Id);
    createOrderLine(orderRecord.Id, productRecord.Id);

    Invoice__c invoiceRecord = new Invoice__c(
      Name = 'Invoice Test',
      Order__c = orderRecord.Id,
      Customer_Name__c = 'Snapshot Name On Invoice',
      Status__c = 'Draft',
      Amount__c = 120,
      Tax__c = 12,
      Due_Date__c = Date.today().addDays(10)
    );
    insert invoiceRecord;

    Test.startTest();
    InvoiceBillController.InvoiceBillData result =
      InvoiceBillController.getInvoiceBillData(invoiceRecord.Id);
    Test.stopTest();

    System.assertNotEquals(null, result, 'Result should be returned.');
    System.assertEquals(
      invoiceRecord.Id,
      result.invoiceId,
      'Invoice id should match selected invoice.'
    );
    System.assertEquals(1, result.lineCount, 'One line item should be returned.');
    System.assertEquals(3, result.totalQuantity, 'Total quantity should match line item.');
    System.assertEquals(120, result.subtotal, 'Subtotal should be sum of line totals.');
    System.assertEquals(12, result.taxAmount, 'Tax should come from invoice.');
    System.assertEquals(132, result.totalAmount, 'Total should come from invoice formula.');
    System.assertEquals(
      'Snapshot Name On Invoice',
      result.customerName,
      'Customer name should come from invoice snapshot field.'
    );
    System.assertEquals(
      'INV-12345678',
      result.items[0].productSku,
      'SKU should be available for invoice line rendering.'
    );
  }

  @isTest
  static void testGetInvoiceBillDataForInvoiceWithoutOrder() {
    Invoice__c invoiceRecord = new Invoice__c(
      Name = 'Standalone Invoice',
      Status__c = 'Draft',
      Amount__c = 0,
      Tax__c = 0
    );
    insert invoiceRecord;

    Test.startTest();
    InvoiceBillController.InvoiceBillData result =
      InvoiceBillController.getInvoiceBillData(invoiceRecord.Id);
    Test.stopTest();

    System.assertEquals(0, result.lineCount, 'No line items expected without an order.');
    System.assertEquals(0, result.totalAmount, 'Total amount should be zero.');
  }

  @isTest
  static void testGetInvoiceBillDataRequiresInvoiceId() {
    Boolean exceptionThrown = false;

    Test.startTest();
    try {
      InvoiceBillController.getInvoiceBillData(null);
      System.assert(false, 'Expected AuraHandledException for null invoice id.');
    } catch (AuraHandledException e) {
      exceptionThrown = true;
    }
    Test.stopTest();

    System.assert(
      exceptionThrown,
      'Expected AuraHandledException for null invoice id.'
    );
  }
}
