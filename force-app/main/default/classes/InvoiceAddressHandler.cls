/**
 * @description Trigger handler for Invoice__c to populate shipping address from related Order
 */
public with sharing class InvoiceAddressHandler {
  /**
   * @description Populates invoice shipping address from order before insert/update
   * @param newInvoices List of invoices being inserted or updated
   */
  public static void populateAddressFromOrder(List<Invoice__c> newInvoices) {
    Set<Id> orderIds = new Set<Id>();

    // Collect all order IDs
    for (Invoice__c invoice : newInvoices) {
      if (invoice.Order__c != null) {
        orderIds.add(invoice.Order__c);
      }
    }

    if (orderIds.isEmpty()) {
      return;
    }

    // Query orders with address information
    Map<Id, Order__c> orderMap = new Map<Id, Order__c>(
      [
        SELECT
          Id,
          Shipping_Address__c,
          Shipping_City__c,
          Shipping_State__c,
          Shipping_Country__c,
          Shipping_Postal_Code__c
        FROM Order__c
        WHERE Id IN :orderIds
        WITH SECURITY_ENFORCED
      ]
    );

    // Populate address from order
    OrderAddressUtility.populateInvoiceAddressFromOrder(newInvoices, orderMap);
  }

  /**
   * @description Blocks invoice deletion to preserve financial audit history.
   * @param oldInvoices List of invoices being deleted.
   */
  public static void preventInvoiceDelete(List<Invoice__c> oldInvoices) {
    for (Invoice__c invoice : oldInvoices) {
      invoice.addError(
        'Invoice records cannot be deleted once generated. Mark the invoice as Void instead.'
      );
    }
  }
}
