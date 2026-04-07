/**
 * @description Enforces request approval policy and creates stock transactions on approval.
 */
public with sharing class StockTransactionRequestTriggerHandler {
  private static Boolean isRunningAfterUpdate = false;
  private static Boolean currentUserManagerCache;

  public static void handleBeforeInsert(
    List<Stock_Transaction_Request__c> newRequests
  ) {
    Id currentUserId = UserInfo.getUserId();
    for (Stock_Transaction_Request__c requestRecord : newRequests) {
      if (requestRecord.Requested_By__c == null) {
        requestRecord.Requested_By__c = currentUserId;
      }
    }
  }

  public static void handleBeforeUpdate(
    List<Stock_Transaction_Request__c> newRequests,
    Map<Id, Stock_Transaction_Request__c> oldMap
  ) {
    Boolean isManagerUser = isCurrentUserManager();

    for (Stock_Transaction_Request__c requestRecord : newRequests) {
      Stock_Transaction_Request__c oldRecord = oldMap.get(requestRecord.Id);
      if (oldRecord == null) {
        continue;
      }

      Boolean statusChanged =
        requestRecord.Approval_Status__c != oldRecord.Approval_Status__c;
      Boolean movingToDecision =
        requestRecord.Approval_Status__c == 'Approved' ||
        requestRecord.Approval_Status__c == 'Rejected';

      if (statusChanged && movingToDecision && !isManagerUser) {
        requestRecord.addError(
          'Only Inventory Manager or System Administrator can approve or reject requests.'
        );
        continue;
      }

      if (statusChanged && movingToDecision && isManagerUser) {
        requestRecord.Approved_By__c = UserInfo.getUserId();
        requestRecord.Approved_Date__c = System.now();
      }
    }
  }

  public static void handleAfterUpdate(
    List<Stock_Transaction_Request__c> newRequests,
    Map<Id, Stock_Transaction_Request__c> oldMap
  ) {
    if (isRunningAfterUpdate) {
      return;
    }

    List<Stock_Transaction_Request__c> approvedRequests = new List<Stock_Transaction_Request__c>();
    for (Stock_Transaction_Request__c requestRecord : newRequests) {
      Stock_Transaction_Request__c oldRecord = oldMap.get(requestRecord.Id);
      if (oldRecord == null) {
        continue;
      }

      Boolean newlyApproved =
        oldRecord.Approval_Status__c != 'Approved' &&
        requestRecord.Approval_Status__c == 'Approved';

      if (newlyApproved && requestRecord.Stock_Transaction__c == null) {
        approvedRequests.add(requestRecord);
      }
    }

    if (approvedRequests.isEmpty()) {
      return;
    }

    Set<Id> approvedRequestIds = new Set<Id>();
    for (Stock_Transaction_Request__c requestRecord : approvedRequests) {
      approvedRequestIds.add(requestRecord.Id);
    }

    List<Stock_Transaction_Request__c> fullApprovedRequests = [
      SELECT
        Id,
        Type__c,
        Inventory__c,
        Dest_Warehouse__c,
        To_Inventory__c,
        Quantity__c,
        Reference__c,
        Staff_Reason__c,
        Manager_Remarks__c,
        Approved_By__c
      FROM Stock_Transaction_Request__c
      WHERE Id IN :approvedRequestIds
      ORDER BY CreatedDate ASC
    ];

    Set<Id> sourceInventoryIds = new Set<Id>();
    for (Stock_Transaction_Request__c requestRecord : fullApprovedRequests) {
      if (requestRecord.Inventory__c != null) {
        sourceInventoryIds.add(requestRecord.Inventory__c);
      }
    }

    Map<Id, Inventory__c> sourceInventoryById = sourceInventoryIds.isEmpty()
      ? new Map<Id, Inventory__c>()
      : new Map<Id, Inventory__c>([
        SELECT Id, Warehouse__c
        FROM Inventory__c
        WHERE Id IN :sourceInventoryIds
      ]);

    List<Stock_Transaction__c> transactionsToCreate = new List<Stock_Transaction__c>();
    for (Stock_Transaction_Request__c requestRecord : fullApprovedRequests) {
      String referenceNote =
        'Ref: ' +
        (String.isBlank(requestRecord.Reference__c)
          ? 'N/A'
          : requestRecord.Reference__c);
      String staffReasonNote =
        'Staff Reason: ' +
        (String.isBlank(requestRecord.Staff_Reason__c)
          ? 'N/A'
          : requestRecord.Staff_Reason__c);
      String managerRemarkNote =
        'Manager Remark: ' +
        (String.isBlank(requestRecord.Manager_Remarks__c)
          ? 'N/A'
          : requestRecord.Manager_Remarks__c);

      Stock_Transaction__c newTxn = new Stock_Transaction__c(
        Name = 'TXN-' +
          requestRecord.Type__c +
          '-' +
          String.valueOf(System.now().getTime()),
        Inventory__c = requestRecord.Inventory__c,
        Quantity__c = requestRecord.Quantity__c,
        Type__c = requestRecord.Type__c,
        Performed_By__c = requestRecord.Approved_By__c,
        Notes__c = referenceNote +
          '\n' +
          staffReasonNote +
          '\n' +
          managerRemarkNote
      );

      // For Transfer type transactions, populate destination fields
      if (requestRecord.Type__c == 'Transfer') {
          Inventory__c sourceInventory = sourceInventoryById.get(requestRecord.Inventory__c);
          newTxn.Source_Warehouse__c = sourceInventory == null
            ? null
            : sourceInventory.Warehouse__c;
        newTxn.Dest_Warehouse__c = requestRecord.Dest_Warehouse__c;
        newTxn.To_Inventory__c = requestRecord.To_Inventory__c;
        newTxn.Transaction_Date__c = System.now();
      } else if (requestRecord.Type__c == 'In' || requestRecord.Type__c == 'Out') {
        newTxn.Transaction_Date__c = System.now();
      }

      transactionsToCreate.add(newTxn);
    }

    insert transactionsToCreate;

    List<Stock_Transaction_Request__c> requestUpdates = new List<Stock_Transaction_Request__c>();
      for (Integer i = 0; i < fullApprovedRequests.size(); i++) {
      requestUpdates.add(
        new Stock_Transaction_Request__c(
            Id = fullApprovedRequests[i].Id,
          Stock_Transaction__c = transactionsToCreate[i].Id
        )
      );
    }

    isRunningAfterUpdate = true;
    try {
      update requestUpdates;
    } finally {
      isRunningAfterUpdate = false;
    }
  }

  private static Boolean isCurrentUserManager() {
    if (currentUserManagerCache != null) {
      return currentUserManagerCache;
    }

    User runningUser = [
      SELECT Profile.Name
      FROM User
      WHERE Id = :UserInfo.getUserId()
      LIMIT 1
    ];

    if (runningUser.Profile.Name == 'System Administrator') {
      currentUserManagerCache = true;
      return currentUserManagerCache;
    }

    Integer managerPermCount = [
      SELECT COUNT()
      FROM PermissionSetAssignment
      WHERE
        AssigneeId = :UserInfo.getUserId()
        AND PermissionSet.Name = 'IMS_Inv_Manager'
    ];

    currentUserManagerCache = managerPermCount > 0;
    return currentUserManagerCache;
  }
}
