@isTest
private class InvoiceBusinessRulesTest {
  private static Order__c createOrder(String customerName) {
    Order__c orderRecord = new Order__c(Customer_Name__c = customerName, Status__c = 'Draft');
    insert orderRecord;
    return orderRecord;
  }

  private static Invoice__c createSentInvoice(Id orderId) {
    Invoice__c invoice = new Invoice__c(
      Order__c = orderId,
      Status__c = 'Sent',
      Due_Date__c = Date.today().addDays(15)
    );
    insert invoice;
    return invoice;
  }

  @isTest
  static void testCannotDeleteGeneratedInvoice() {
    Order__c orderRecord = createOrder('Delete Protection Customer');
    Invoice__c invoice = new Invoice__c(Order__c = orderRecord.Id, Status__c = 'Draft');
    insert invoice;

    Test.startTest();
    try {
      delete invoice;
      System.assert(false, 'Invoice delete should be blocked for audit compliance.');
    } catch (DmlException e) {
      System.assert(
        e.getMessage().contains('Invoice records cannot be deleted once generated'),
        'Expected delete-protection error for invoice records.'
      );
    }
    Test.stopTest();
  }

  @isTest
  static void testCannotEditInvoiceAfterPaid() {
    Order__c orderRecord = createOrder('Paid Lock Customer');
    Invoice__c invoice = createSentInvoice(orderRecord.Id);

    invoice.Status__c = 'Paid';
    invoice.Paid_Date__c = Date.today();
    update invoice;

    Invoice__c paidInvoice = [SELECT Id, Amount__c FROM Invoice__c WHERE Id = :invoice.Id LIMIT 1];
    paidInvoice.Amount__c = 100;

    Test.startTest();
    try {
      update paidInvoice;
      System.assert(false, 'Paid invoice updates should be blocked.');
    } catch (DmlException e) {
      System.assert(
        e.getMessage().contains('This Invoice cannot be edited because it has been Paid or Voided'),
        'Expected paid/void lock validation error.'
      );
    }
    Test.stopTest();
  }

  @isTest
  static void testPaidDateRequiredWhenStatusPaid() {
    Order__c orderRecord = createOrder('Paid Date Required Customer');
    Invoice__c invoice = createSentInvoice(orderRecord.Id);

    invoice.Status__c = 'Paid';
    invoice.Paid_Date__c = null;

    Test.startTest();
    try {
      update invoice;
      System.assert(false, 'Paid invoice should require Paid Date.');
    } catch (DmlException e) {
      System.assert(
        e.getMessage().contains('Paid Date is required when Invoice Status is Paid'),
        'Expected paid date required validation error.'
      );
    }
    Test.stopTest();
  }

  @isTest
  static void testPaidDateOnlyAllowedForPaidStatus() {
    Order__c orderRecord = createOrder('Paid Date Restriction Customer');
    Invoice__c invoice = new Invoice__c(Order__c = orderRecord.Id, Status__c = 'Draft');
    insert invoice;

    invoice.Paid_Date__c = Date.today();

    Test.startTest();
    try {
      update invoice;
      System.assert(false, 'Paid Date should not be allowed unless status is Paid.');
    } catch (DmlException e) {
      System.assert(
        e.getMessage().contains('Paid Date can be entered only when Invoice Status is Paid'),
        'Expected paid date/status consistency validation error.'
      );
    }
    Test.stopTest();
  }

  @isTest
  static void testDueDateRequiredWhenStatusSent() {
    Order__c orderRecord = createOrder('Due Date Requirement Customer');
    Invoice__c invoice = new Invoice__c(Order__c = orderRecord.Id, Status__c = 'Draft');
    insert invoice;

    invoice.Status__c = 'Sent';
    invoice.Due_Date__c = null;

    Test.startTest();
    try {
      update invoice;
      System.assert(false, 'Sent invoice should require Due Date.');
    } catch (DmlException e) {
      System.assert(
        e.getMessage().contains('Due Date is required when Invoice Status is Sent or Paid'),
        'Expected due date required validation error.'
      );
    }
    Test.stopTest();
  }
}