public with sharing class OrderTriggerHandler {
  public static void handleBeforeDelete(List<Order__c> oldOrders) {
    if (oldOrders == null || oldOrders.isEmpty()) {
      return;
    }

    for (Order__c order : oldOrders) {
      if (
        order.Status__c == 'Fulfilled' ||
        order.Status__c == 'Cancelled' ||
        order.Status__c == 'Partially Fulfilled'
      ) {
        order.addError(
          'Cannot delete Order with status: ' +
            order.Status__c +
            '. Only Draft or Confirmed orders can be deleted.'
        );
      }
    }
  }
}
