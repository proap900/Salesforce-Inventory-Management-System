@isTest
private class OrderTriggerHandlerTest {
  private static Order__c createOrderForInvoiceGeneration() {
    Order__c orderRecord = new Order__c(
      Customer_Name__c = 'Invoice Snapshot Customer',
      Status__c = 'Draft',
      Shipping_Address__c = '42 Invoice Street',
      Shipping_City__c = 'Pune',
      Shipping_State__c = 'MH',
      Shipping_Country__c = 'India',
      Shipping_Postal_Code__c = '411001'
    );
    insert orderRecord;
    return orderRecord;
  }

  @isTest
  static void testCannotDeleteFulfilledOrder() {
    Order__c fulfilledOrder = new Order__c(
      Customer_Name__c = 'Delete Blocked Customer',
      Status__c = 'Fulfilled'
    );
    insert fulfilledOrder;

    Test.startTest();
    try {
      delete fulfilledOrder;
      System.assert(false, 'Deleting fulfilled order should throw an error.');
    } catch (DmlException e) {
      System.assert(
        e.getMessage().contains('Cannot delete Order with status'),
        'Expected delete block error for fulfilled order.'
      );
    }
    Test.stopTest();
  }

  @isTest
  static void testCanDeleteDraftOrder() {
    Order__c draftOrder = new Order__c(
      Customer_Name__c = 'Delete Allowed Customer',
      Status__c = 'Draft'
    );
    insert draftOrder;

    Test.startTest();
    delete draftOrder;
    Test.stopTest();

    Integer remaining = [
      SELECT COUNT()
      FROM Order__c
      WHERE Id = :draftOrder.Id
    ];
    System.assertEquals(0, remaining, 'Draft order should be deletable.');
  }

  @isTest
  static void testFulfilledOrderAutoGeneratesInvoiceWithCustomerName() {
    Order__c orderRecord = createOrderForInvoiceGeneration();

    orderRecord.Status__c = 'Confirmed';
    update orderRecord;

    Test.startTest();
    orderRecord.Status__c = 'Fulfilled';
    update orderRecord;
    Test.stopTest();

    List<Invoice__c> invoices = [
      SELECT
        Id,
        Name,
        Invoice_Number__c,
        Order__c,
        Customer_Name__c,
        Status__c,
        Amount__c,
        Tax__c,
        Due_Date__c
      FROM Invoice__c
      WHERE Order__c = :orderRecord.Id
    ];

    System.assertEquals(1, invoices.size(), 'Exactly one invoice should be created.');
    System.assertEquals('Invoice Snapshot Customer', invoices[0].Customer_Name__c, 'Invoice should store customer name snapshot.');
    System.assert(
      invoices[0].Name != null && invoices[0].Name.contains('Invoice Snapshot Customer') && invoices[0].Name.contains(invoices[0].Invoice_Number__c),
      'Invoice name should contain both customer name and invoice number.'
    );
    System.assertEquals('Draft', invoices[0].Status__c, 'Generated invoice should start in Draft status.');
    System.assertEquals(0, invoices[0].Tax__c, 'Generated invoice tax defaults to zero.');
    System.assertNotEquals(null, invoices[0].Due_Date__c, 'Generated invoice should have due date.');
  }

  @isTest
  static void testInvoiceGenerationDoesNotCreateDuplicateInvoice() {
    Order__c orderRecord = createOrderForInvoiceGeneration();

    orderRecord.Status__c = 'Confirmed';
    update orderRecord;

    insert new Invoice__c(
      Order__c = orderRecord.Id,
      Customer_Name__c = 'Invoice Snapshot Customer',
      Status__c = 'Draft',
      Amount__c = 0,
      Tax__c = 0
    );

    orderRecord.Status__c = 'Fulfilled';
    update orderRecord;

    Integer firstCount = [
      SELECT COUNT()
      FROM Invoice__c
      WHERE Order__c = :orderRecord.Id
    ];

    System.assertEquals(1, firstCount, 'Flow should not create duplicate invoice when one already exists.');
  }
}
