public with sharing class StockTransactionDecisionController {
  @AuraEnabled(cacheable=true)
  public static Boolean canCurrentUserDecide() {
    return isCurrentUserManager();
  }

  @AuraEnabled(cacheable=true)
  public static List<DecisionRequestRow> getDecisionRequests() {
    List<DecisionRequestRow> rows = new List<DecisionRequestRow>();

    for (Stock_Transaction_Request__c requestRecord : [
      SELECT
        Id,
        Name,
        Approval_Status__c,
        Type__c,
        Quantity__c,
        Reference__c,
        Staff_Reason__c,
        Out_Reason__c,
        Requested_Date__c,
        Requested_By__r.Name,
        Inventory__r.Name,
        Inventory__r.Product__r.Name,
        Inventory__r.Warehouse__r.Name,
        Dest_Warehouse__r.Name
      FROM Stock_Transaction_Request__c
      WHERE Approval_Status__c = 'Submitted'
      ORDER BY Requested_Date__c DESC NULLS LAST, CreatedDate DESC
      LIMIT 500
    ]) {
      rows.add(mapRequestToRow(requestRecord));
    }

    return rows;
  }

  @AuraEnabled
  public static Id applyDecision(Id requestId, String decision, String managerRemarks) {
    validateRequestId(requestId);
    String normalizedDecision = validateAndNormalizeDecision(decision);
    String normalizedRemarks = validateAndNormalizeRemarks(managerRemarks);
    assertManagerAccess();

    Stock_Transaction_Request__c requestRecord = getSubmittedRequestForDecision(requestId);
    validateDecisionBusinessRules(requestRecord, normalizedDecision);

    requestRecord.Approval_Status__c = normalizedDecision;
    requestRecord.Manager_Remarks__c = normalizedRemarks;

    try {
      update requestRecord;
    } catch (DmlException ex) {
      throw new AuraHandledException(ex.getDmlMessage(0));
    }

    return requestRecord.Id;
  }

  private static DecisionRequestRow mapRequestToRow(Stock_Transaction_Request__c requestRecord) {
    DecisionRequestRow row = new DecisionRequestRow();
    row.id = requestRecord.Id;
    row.requestNumber = requestRecord.Name;
    row.approvalStatus = requestRecord.Approval_Status__c;
    row.type = requestRecord.Type__c;
    row.quantity = requestRecord.Quantity__c;
    row.reference = requestRecord.Reference__c;
    row.reason = getReason(requestRecord);
    row.requestedDate = requestRecord.Requested_Date__c;
    row.requestedByName = requestRecord.Requested_By__r == null
      ? null
      : requestRecord.Requested_By__r.Name;
    row.inventoryName = requestRecord.Inventory__r == null
      ? null
      : requestRecord.Inventory__r.Name;
    row.productName = requestRecord.Inventory__r == null || requestRecord.Inventory__r.Product__r == null
      ? null
      : requestRecord.Inventory__r.Product__r.Name;
    row.warehouseName = requestRecord.Inventory__r == null || requestRecord.Inventory__r.Warehouse__r == null
      ? null
      : requestRecord.Inventory__r.Warehouse__r.Name;
    row.destinationWarehouseName = requestRecord.Dest_Warehouse__r == null
      ? null
      : requestRecord.Dest_Warehouse__r.Name;
    return row;
  }

  private static String getReason(Stock_Transaction_Request__c requestRecord) {
    return String.isBlank(requestRecord.Staff_Reason__c)
      ? requestRecord.Out_Reason__c
      : requestRecord.Staff_Reason__c;
  }

  private static void validateRequestId(Id requestId) {
    if (requestId == null) {
      throw new AuraHandledException('Request Id is required.');
    }
  }

  private static String validateAndNormalizeDecision(String decision) {
    String normalizedDecision = String.isBlank(decision) ? null : decision.trim();
    if (normalizedDecision == 'Approved' || normalizedDecision == 'Rejected') {
      return normalizedDecision;
    }

    throw new AuraHandledException('Decision must be Approved or Rejected.');
  }

  private static String validateAndNormalizeRemarks(String managerRemarks) {
    if (String.isBlank(managerRemarks)) {
      throw new AuraHandledException('Manager remarks are required.');
    }

    return managerRemarks.trim();
  }

  private static void assertManagerAccess() {
    if (isCurrentUserManager()) {
      return;
    }

    throw new AuraHandledException(
      'Only Inventory Manager or System Administrator can approve or reject requests.'
    );
  }

  private static Stock_Transaction_Request__c getSubmittedRequestForDecision(Id requestId) {
    Stock_Transaction_Request__c requestRecord = [
      SELECT
        Id,
        Approval_Status__c,
        Manager_Remarks__c,
        Type__c,
        Dest_Warehouse__c,
        To_Inventory__c,
        Inventory__c,
        Inventory__r.Warehouse__c,
        Inventory__r.Product__c
      FROM Stock_Transaction_Request__c
      WHERE Id = :requestId
      LIMIT 1
      FOR UPDATE
    ];

    if (requestRecord.Approval_Status__c == 'Submitted') {
      return requestRecord;
    }

    throw new AuraHandledException(
      'Only Submitted requests can be approved or rejected from this portal.'
    );
  }

  private static void validateDecisionBusinessRules(
    Stock_Transaction_Request__c requestRecord,
    String decision
  ) {
    if (decision != 'Approved') {
      return;
    }

    if (requestRecord.Type__c != 'Transfer') {
      return;
    }

    Boolean sourceWarehouseMissing =
      requestRecord.Inventory__c == null ||
      requestRecord.Inventory__r == null ||
      requestRecord.Inventory__r.Warehouse__c == null;
    Boolean destinationWarehouseMissing = requestRecord.Dest_Warehouse__c == null;

    if (sourceWarehouseMissing || destinationWarehouseMissing) {
      throw new AuraHandledException(
        'Transfer approval needs both source and destination warehouses. Open the request and complete missing warehouse details, then approve again.'
      );
    }

    if (requestRecord.To_Inventory__c != null) {
      return;
    }

    Id resolvedDestinationInventoryId = resolveDestinationInventoryId(requestRecord);
    if (resolvedDestinationInventoryId == null) {
      throw new AuraHandledException(
        'Cannot approve this transfer because destination inventory for this product is not available in the destination warehouse. Create/select destination inventory and try again.'
      );
    }

    requestRecord.To_Inventory__c = resolvedDestinationInventoryId;
  }

  private static Id resolveDestinationInventoryId(Stock_Transaction_Request__c requestRecord) {
    if (requestRecord.Inventory__r == null || requestRecord.Inventory__r.Product__c == null) {
      return null;
    }

    List<Inventory__c> destinationInventories = [
      SELECT Id
      FROM Inventory__c
      WHERE
        Product__c = :requestRecord.Inventory__r.Product__c
        AND Warehouse__c = :requestRecord.Dest_Warehouse__c
      ORDER BY CreatedDate DESC
      LIMIT 1
    ];

    return destinationInventories.isEmpty() ? null : destinationInventories[0].Id;
  }

  private static Boolean isCurrentUserManager() {
    User runningUser = [
      SELECT Profile.Name
      FROM User
      WHERE Id = :UserInfo.getUserId()
      LIMIT 1
    ];

    if (runningUser.Profile.Name == 'System Administrator') {
      return true;
    }

    Integer managerPermCount = [
      SELECT COUNT()
      FROM PermissionSetAssignment
      WHERE AssigneeId = :UserInfo.getUserId() AND PermissionSet.Name = 'IMS_Inv_Manager'
    ];

    return managerPermCount > 0;
  }

  public class DecisionRequestRow {
    @AuraEnabled public Id id { get; set; }
    @AuraEnabled public String requestNumber { get; set; }
    @AuraEnabled public String approvalStatus { get; set; }
    @AuraEnabled public String type { get; set; }
    @AuraEnabled public Decimal quantity { get; set; }
    @AuraEnabled public String reference { get; set; }
    @AuraEnabled public String reason { get; set; }
    @AuraEnabled public Datetime requestedDate { get; set; }
    @AuraEnabled public String requestedByName { get; set; }
    @AuraEnabled public String inventoryName { get; set; }
    @AuraEnabled public String productName { get; set; }
    @AuraEnabled public String warehouseName { get; set; }
    @AuraEnabled public String destinationWarehouseName { get; set; }
  }
}
