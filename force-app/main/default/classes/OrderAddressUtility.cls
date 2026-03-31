/**
 * @description Utility class for managing order and invoice address information
 */
public with sharing class OrderAddressUtility {
  /**
   * @description Populates invoice shipping address from order
   * @param invoices List of invoices to update
   * @param orderMap Map of order records by ID
   */
  public static void populateInvoiceAddressFromOrder(
    List<Invoice__c> invoices,
    Map<Id, Order__c> orderMap
  ) {
    for (Invoice__c invoice : invoices) {
      if (invoice.Order__c != null && orderMap.containsKey(invoice.Order__c)) {
        Order__c order = orderMap.get(invoice.Order__c);
        invoice.Shipping_Address__c = order.Shipping_Address__c;
        invoice.Shipping_City__c = order.Shipping_City__c;
        invoice.Shipping_State__c = order.Shipping_State__c;
        invoice.Shipping_Country__c = order.Shipping_Country__c;
        invoice.Shipping_Postal_Code__c = order.Shipping_Postal_Code__c;
      }
    }
  }

  /**
   * @description Validates that order has complete shipping address
   * @param order Order record to validate
   * @return true if address is complete
   */
  public static Boolean isAddressComplete(Order__c order) {
    return (
      String.isNotBlank(order.Shipping_Address__c) &&
      String.isNotBlank(order.Shipping_City__c) &&
      String.isNotBlank(order.Shipping_State__c) &&
      String.isNotBlank(order.Shipping_Country__c) &&
      String.isNotBlank(order.Shipping_Postal_Code__c)
    );
  }

  /**
   * @description Formats shipping address for display on invoices/documents
   * @param order Order record with address information
   * @return Formatted address string
   */
  public static String formatShippingAddress(Order__c order) {
    List<String> addressParts = new List<String>();

    if (String.isNotBlank(order.Shipping_Address__c)) {
      addressParts.add(order.Shipping_Address__c);
    }
    if (String.isNotBlank(order.Shipping_City__c)) {
      addressParts.add(order.Shipping_City__c);
    }
    if (String.isNotBlank(order.Shipping_State__c)) {
      addressParts.add(order.Shipping_State__c);
    }
    if (String.isNotBlank(order.Shipping_Postal_Code__c)) {
      addressParts.add(order.Shipping_Postal_Code__c);
    }
    if (String.isNotBlank(order.Shipping_Country__c)) {
      addressParts.add(order.Shipping_Country__c);
    }

    return String.join(addressParts, ', ');
  }

  /**
   * @description Copies order address to invoice
   * @param invoice Invoice to update
   * @param order Order with address information
   */
  public static void copyAddressFromOrderToInvoice(
    Invoice__c invoice,
    Order__c order
  ) {
    invoice.Shipping_Address__c = order.Shipping_Address__c;
    invoice.Shipping_City__c = order.Shipping_City__c;
    invoice.Shipping_State__c = order.Shipping_State__c;
    invoice.Shipping_Country__c = order.Shipping_Country__c;
    invoice.Shipping_Postal_Code__c = order.Shipping_Postal_Code__c;
  }

  /**
   * @description Validates and updates orders with missing address data
   * @param orders Orders to audit
   * @return List of order IDs with missing address data
   */
  public static List<Id> getOrdersWithIncompleteAddress(List<Order__c> orders) {
    List<Id> incompleteOrderIds = new List<Id>();

    for (Order__c order : orders) {
      if (!isAddressComplete(order)) {
        incompleteOrderIds.add(order.Id);
      }
    }

    return incompleteOrderIds;
  }
}
