/**
 * @description Service class for handling procurement operations (Purchase Orders)
 */
public with sharing class IMSProcurementService {
  /**
   * @description Fetches all PO line items for a given purchase order
   */
  @AuraEnabled(cacheable=true)
  public static List<PO_Line__c> getPOLineItems(Id purchaseOrderId) {
    return [
      SELECT
        Id,
        Name,
        Purchase_Order__c,
        Product__c,
        Product__r.Name,
        Quantity__c,
        Received_Qty__c,
        Is_Fully_Received__c,
        Unit_Price__c,
        Line_Total__c
      FROM PO_Line__c
      WHERE Purchase_Order__c = :purchaseOrderId
      ORDER BY CreatedDate ASC
    ];
  }
}
