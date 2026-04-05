@isTest
private class OrderTriggerHandlerTest {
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
}
