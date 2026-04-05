@isTest
private class InvoiceBillPrintControllerTest {
  private static Warehouse__c createWarehouse() {
    Warehouse__c warehouseRecord = new Warehouse__c(
      Name = 'Print Test Warehouse',
      Is_Active__c = true,
      Capacity__c = 500,
      Location__c = 'Delhi'
    );
    insert warehouseRecord;
    return warehouseRecord;
  }

  private static Product__c createProduct() {
    Product__c productRecord = new Product__c(
      Name = 'Print Test Product',
      SKU__c = 'PRT-12345678',
      Cost_Price__c = 35,
      Selling_Price__c = 50,
      Category__c = 'Finished',
      Unit_of_Measure__c = 'Each',
      Is_Active__c = true
    );
    insert productRecord;
    return productRecord;
  }

  private static Order__c createOrder(Id warehouseId) {
    Order__c orderRecord = new Order__c(
      Customer_Name__c = 'Print Customer',
      Status__c = 'Draft',
      Warehouse__c = warehouseId,
      Shipping_Address__c = '10 Business Park',
      Shipping_City__c = 'Delhi',
      Shipping_State__c = 'DL',
      Shipping_Country__c = 'India',
      Shipping_Postal_Code__c = '110001'
    );
    insert orderRecord;
    return orderRecord;
  }

  private static void createInventory(Id warehouseId, Id productId) {
    insert new Inventory__c(
      Warehouse__c = warehouseId,
      Product__c = productId,
      Quantity__c = 50,
      Reserved_Qty__c = 0
    );
  }

  private static Id createInvoice() {
    Warehouse__c warehouseRecord = createWarehouse();
    Product__c productRecord = createProduct();
    createInventory(warehouseRecord.Id, productRecord.Id);
    Order__c orderRecord = createOrder(warehouseRecord.Id);

    insert new Order_Line_Item__c(
      Order__c = orderRecord.Id,
      Product__c = productRecord.Id,
      Quantity__c = 2
    );

    Invoice__c invoiceRecord = new Invoice__c(
      Name = 'Printable Invoice',
      Order__c = orderRecord.Id,
      Customer_Name__c = 'Printable Snapshot Customer',
      Status__c = 'Draft',
      Tax__c = 5
    );
    insert invoiceRecord;

    return invoiceRecord.Id;
  }

  @isTest
  static void testControllerLoadsInvoiceDataWhenIdProvided() {
    Id invoiceId = createInvoice();
    Test.setCurrentPage(new PageReference('/apex/InvoiceBillPrint'));
    ApexPages.currentPage().getParameters().put('id', invoiceId);

    Test.startTest();
    InvoiceBillPrintController controller = new InvoiceBillPrintController();
    Test.stopTest();

    System.assert(controller.getHasInvoiceData(), 'Invoice data should be loaded.');
    System.assertEquals(null, controller.errorMessage, 'Error should be null.');
    System.assertNotEquals('N/A', controller.getInvoiceNumberDisplay(), 'Invoice number should render.');
    System.assert(controller.getHasItems(), 'Invoice items should be available.');
    System.assert(controller.getSafeSubtotal() > 0, 'Subtotal should be positive.');
    System.assert(controller.getSafeTaxAmount() >= 0, 'Tax should be non-negative.');
    System.assert(controller.getSafeTotalAmount() > 0, 'Total should be positive.');
    System.assert(controller.getSafeTotalQuantity() > 0, 'Quantity should be positive.');
    System.assertNotEquals('N/A', controller.getCustomerNameDisplay(), 'Customer name should be available.');
    System.assertEquals('N/A', controller.getCustomerEmailDisplay(), 'Email is expected to be fallback when not provided.');
    System.assertNotEquals('N/A', controller.getShippingAddressDisplay(), 'Shipping address should be available.');
    System.assertNotEquals('N/A', controller.getOrderNumberDisplay(), 'Order number should be available.');
    System.assertNotEquals('', controller.getOrganizationNameDisplay(), 'Organization name should be available.');
    System.assertNotEquals('', controller.getOrganizationInitials(), 'Organization initials should be available.');
    System.assertNotEquals('', controller.getPaymentTermsDisplay(), 'Payment terms should be available.');
    System.assertNotEquals('', controller.getPaymentInstructions(), 'Payment instructions should be available.');
    System.assertEquals('Accounts Receivable', controller.getSignatureName(), 'Signature name should be fixed.');
    System.assertEquals('Finance Operations', controller.getSignatureTitle(), 'Signature title should be fixed.');
    System.assertNotEquals('', controller.getFooterLegalNote(), 'Footer legal note should be present.');
  }

  @isTest
  static void testControllerShowsErrorWhenIdMissing() {
    Test.setCurrentPage(new PageReference('/apex/InvoiceBillPrint'));

    Test.startTest();
    InvoiceBillPrintController controller = new InvoiceBillPrintController();
    Test.stopTest();

    System.assert(!controller.getHasInvoiceData(), 'Invoice data should not exist.');
    System.assert(!controller.getHasItems(), 'Items should be false when invoice is missing.');
    System.assert(
      controller.errorMessage != null &&
        controller.errorMessage.contains('Invoice Id is required'),
      'Expected missing id error message.'
    );
    System.assertEquals('N/A', controller.getInvoiceNumberDisplay(), 'Fallback invoice number expected.');
    System.assertEquals('N/A', controller.getCustomerNameDisplay(), 'Fallback customer name expected.');
    System.assertEquals('N/A', controller.getCustomerEmailDisplay(), 'Fallback customer email expected.');
    System.assertEquals('N/A', controller.getShippingAddressDisplay(), 'Fallback address expected.');
    System.assertEquals('N/A', controller.getOrderNumberDisplay(), 'Fallback order number expected.');
    System.assertEquals(0, controller.getSafeSubtotal(), 'Fallback subtotal expected.');
    System.assertEquals(0, controller.getSafeTaxAmount(), 'Fallback tax expected.');
    System.assertEquals(0, controller.getSafeTotalAmount(), 'Fallback total expected.');
    System.assertEquals(0, controller.getSafeTotalQuantity(), 'Fallback quantity expected.');
    System.assertNotEquals('', controller.getOrganizationNameDisplay(), 'Organization fallback should be available.');
    System.assertNotEquals('', controller.getOrganizationInitials(), 'Organization initials fallback should be available.');
    System.assertEquals('Net 15', controller.getPaymentTermsDisplay(), 'Payment terms fallback should be Net 15.');
    System.assertNotEquals('', controller.getPaymentInstructions(), 'Payment instructions fallback should exist.');
    System.assertNotEquals('', controller.getFooterLegalNote(), 'Footer legal note fallback should exist.');
  }

  @isTest
  static void testControllerHandlesInvalidIdParameter() {
    Test.setCurrentPage(new PageReference('/apex/InvoiceBillPrint'));
    ApexPages.currentPage().getParameters().put('id', 'INVALID_ID');

    Test.startTest();
    InvoiceBillPrintController controller = new InvoiceBillPrintController();
    Test.stopTest();

    System.assert(!controller.getHasInvoiceData(), 'Invoice data should be absent for invalid id.');
    System.assert(
      controller.errorMessage != null &&
        controller.errorMessage.contains('Unable to load invoice for printing'),
      'Expected generic print loading error for invalid id.'
    );
    System.assertEquals('N/A', controller.getInvoiceNumberDisplay(), 'Fallback invoice number expected for invalid id.');
    System.assertNotEquals('', controller.getOrganizationInitials(), 'Organization initials fallback should exist.');
  }
}
