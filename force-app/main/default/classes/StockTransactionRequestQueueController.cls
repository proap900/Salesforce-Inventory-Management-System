public with sharing class StockTransactionRequestQueueController {
  @AuraEnabled(cacheable=true)
  public static List<QueueRequestRow> getQueuedRequests() {
    List<QueueRequestRow> rows = new List<QueueRequestRow>();

    for (Stock_Transaction_Request__c requestRecord : [
      SELECT
        Id,
        Name,
        Approval_Status__c,
        Type__c,
        Quantity__c,
        Reference__c,
        Source_Type__c,
        Out_Reason__c,
        Staff_Reason__c,
        Manager_Remarks__c,
        Requested_Date__c,
        Requested_By__r.Name,
        Inventory__r.Name,
        Inventory__r.Product__r.Name,
        Inventory__r.Warehouse__r.Name,
        Dest_Warehouse__r.Name
      FROM Stock_Transaction_Request__c
      ORDER BY Requested_Date__c DESC NULLS LAST, CreatedDate DESC
      LIMIT 1000
    ]) {
      QueueRequestRow row = new QueueRequestRow();
      row.id = requestRecord.Id;
      row.requestNumber = requestRecord.Name;
      row.approvalStatus = requestRecord.Approval_Status__c;
      row.type = requestRecord.Type__c;
      row.quantity = requestRecord.Quantity__c;
      row.reference = requestRecord.Reference__c;
      row.sourceType = requestRecord.Source_Type__c;
      row.outReason = requestRecord.Out_Reason__c;
      row.reason = String.isBlank(requestRecord.Staff_Reason__c)
        ? requestRecord.Out_Reason__c
        : requestRecord.Staff_Reason__c;
      row.managerRemarks = requestRecord.Manager_Remarks__c;
      row.requestedDate = requestRecord.Requested_Date__c;
      row.requestedByName = requestRecord.Requested_By__r == null
        ? null
        : requestRecord.Requested_By__r.Name;
      row.inventoryName = requestRecord.Inventory__r == null
        ? null
        : requestRecord.Inventory__r.Name;
      row.productName = requestRecord.Inventory__r == null ||
        requestRecord.Inventory__r.Product__r == null
        ? null
        : requestRecord.Inventory__r.Product__r.Name;
      row.warehouseName = requestRecord.Inventory__r == null ||
        requestRecord.Inventory__r.Warehouse__r == null
        ? null
        : requestRecord.Inventory__r.Warehouse__r.Name;
      row.destinationWarehouseName = requestRecord.Dest_Warehouse__r == null
        ? null
        : requestRecord.Dest_Warehouse__r.Name;
      rows.add(row);
    }

    return rows;
  }

  public class QueueRequestRow {
    @AuraEnabled public Id id { get; set; }
    @AuraEnabled public String requestNumber { get; set; }
    @AuraEnabled public String approvalStatus { get; set; }
    @AuraEnabled public String type { get; set; }
    @AuraEnabled public Decimal quantity { get; set; }
    @AuraEnabled public String reference { get; set; }
    @AuraEnabled public String sourceType { get; set; }
    @AuraEnabled public String outReason { get; set; }
    @AuraEnabled public String reason { get; set; }
    @AuraEnabled public String managerRemarks { get; set; }
    @AuraEnabled public Datetime requestedDate { get; set; }
    @AuraEnabled public String requestedByName { get; set; }
    @AuraEnabled public String inventoryName { get; set; }
    @AuraEnabled public String productName { get; set; }
    @AuraEnabled public String warehouseName { get; set; }
    @AuraEnabled public String destinationWarehouseName { get; set; }
  }
}
