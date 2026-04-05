/**
 * @description Trigger to handle Invoice__c address population from Order
 */
trigger InvoiceAddressTrigger on Invoice__c (before insert, before update, before delete) {
  if (Trigger.isBefore && (Trigger.isInsert || Trigger.isUpdate)) {
    InvoiceAddressHandler.populateAddressFromOrder(Trigger.new);
  }

  if (Trigger.isBefore && Trigger.isDelete) {
    InvoiceAddressHandler.preventInvoiceDelete(Trigger.old);
  }
}
