public with sharing class ManagerDashboardController {
  @AuraEnabled(cacheable=true)
  public static DashboardData getDashboardData() {
    DashboardData dashboardData = new DashboardData();
    dashboardData.summary = buildSummary();
    dashboardData.lowStockItems = buildLowStockItems();
    dashboardData.pendingRequests = buildPendingRequests();
    dashboardData.recentTransactions = buildRecentTransactions();
    dashboardData.alerts = buildAlerts(dashboardData.summary);
    dashboardData.refreshedAt = System.now();
    return dashboardData;
  }

  private static SummaryData buildSummary() {
    AggregateResult inventoryTotals = [
      SELECT
        COUNT(Id) inventoryCount,
        SUM(Quantity__c) totalOnHandQty,
        SUM(Reserved_Qty__c) totalReservedQty,
        SUM(Available_Qty__c) totalAvailableQty,
        SUM(Max_Level__c) totalMaxLevel
      FROM Inventory__c
    ];

    SummaryData summary = new SummaryData();
    summary.inventoryCount = toInteger(inventoryTotals.get('inventoryCount'));
    summary.warehouseCount = [SELECT COUNT() FROM Warehouse__c WHERE Is_Active__c = true];
    summary.totalOnHandQty = toDecimal(inventoryTotals.get('totalOnHandQty'));
    summary.totalReservedQty = toDecimal(inventoryTotals.get('totalReservedQty'));
    summary.totalAvailableQty = toDecimal(inventoryTotals.get('totalAvailableQty'));
    summary.totalMaxLevel = toDecimal(inventoryTotals.get('totalMaxLevel'));

    summary.lowStockCount = [
      SELECT COUNT()
      FROM Inventory__c
      WHERE Stock_Status__c = 'Low'
    ];
    summary.overStockCount = [
      SELECT COUNT()
      FROM Inventory__c
      WHERE Stock_Status__c = 'Over'
    ];

    summary.pendingRequestCount = [
      SELECT COUNT()
      FROM Stock_Transaction_Request__c
      WHERE Approval_Status__c = 'Submitted'
    ];
    summary.transferBacklogCount = [
      SELECT COUNT()
      FROM Stock_Transaction_Request__c
      WHERE Approval_Status__c = 'Submitted'
        AND Type__c = 'Transfer'
        AND To_Inventory__c = null
    ];

    Datetime staleCutoff = System.now().addDays(-2);
    summary.staleRequestCount = [
      SELECT COUNT()
      FROM Stock_Transaction_Request__c
      WHERE Approval_Status__c = 'Submitted'
        AND Requested_Date__c < :staleCutoff
    ];

    summary.approvedTodayCount = [
      SELECT COUNT()
      FROM Stock_Transaction_Request__c
      WHERE Approval_Status__c = 'Approved'
        AND Approved_Date__c = TODAY
    ];
    summary.rejectedTodayCount = [
      SELECT COUNT()
      FROM Stock_Transaction_Request__c
      WHERE Approval_Status__c = 'Rejected'
        AND Approved_Date__c = TODAY
    ];
    summary.decisionTodayCount = summary.approvedTodayCount + summary.rejectedTodayCount;

    if (summary.totalMaxLevel > 0) {
      summary.utilizationPercent = (summary.totalOnHandQty / summary.totalMaxLevel) * 100;
    } else {
      summary.utilizationPercent = 0;
    }

    return summary;
  }

  private static List<LowStockItem> buildLowStockItems() {
    List<LowStockItem> items = new List<LowStockItem>();

    for (Inventory__c inventoryRecord : [
      SELECT
        Id,
        Name,
        Quantity__c,
        Available_Qty__c,
        Reorder_Level__c,
        Max_Level__c,
        Stock_Status__c,
        Product__r.Name,
        Warehouse__r.Name
      FROM Inventory__c
      WHERE Stock_Status__c = 'Low'
      ORDER BY Available_Qty__c ASC NULLS LAST, Quantity__c ASC
      LIMIT 8
    ]) {
      LowStockItem item = new LowStockItem();
      item.recordId = inventoryRecord.Id;
      item.inventoryName = inventoryRecord.Name;
      item.productName = inventoryRecord.Product__r == null ? null : inventoryRecord.Product__r.Name;
      item.warehouseName = inventoryRecord.Warehouse__r == null ? null : inventoryRecord.Warehouse__r.Name;
      item.quantity = inventoryRecord.Quantity__c;
      item.availableQty = inventoryRecord.Available_Qty__c;
      item.reorderLevel = inventoryRecord.Reorder_Level__c;
      item.maxLevel = inventoryRecord.Max_Level__c;
      item.stockStatus = inventoryRecord.Stock_Status__c;
      items.add(item);
    }

    return items;
  }

  private static List<PendingRequestItem> buildPendingRequests() {
    List<PendingRequestItem> items = new List<PendingRequestItem>();

    for (Stock_Transaction_Request__c requestRecord : [
      SELECT
        Id,
        Name,
        Type__c,
        Quantity__c,
        Approval_Status__c,
        Requested_Date__c,
        Requested_By__r.Name,
        Inventory__r.Name,
        Dest_Warehouse__r.Name,
        Reference__c
      FROM Stock_Transaction_Request__c
      WHERE Approval_Status__c = 'Submitted'
      ORDER BY Requested_Date__c DESC NULLS LAST, CreatedDate DESC
      LIMIT 8
    ]) {
      PendingRequestItem item = new PendingRequestItem();
      item.recordId = requestRecord.Id;
      item.requestNumber = requestRecord.Name;
      item.type = requestRecord.Type__c;
      item.quantity = requestRecord.Quantity__c;
      item.approvalStatus = requestRecord.Approval_Status__c;
      item.requestedDate = requestRecord.Requested_Date__c;
      item.requestedByName = requestRecord.Requested_By__r == null ? null : requestRecord.Requested_By__r.Name;
      item.inventoryName = requestRecord.Inventory__r == null ? null : requestRecord.Inventory__r.Name;
      item.destinationWarehouseName = requestRecord.Dest_Warehouse__r == null ? null : requestRecord.Dest_Warehouse__r.Name;
      item.reference = requestRecord.Reference__c;
      item.waitingHours = calculateWaitingHours(requestRecord.Requested_Date__c);
      items.add(item);
    }

    return items;
  }

  private static List<ActivityItem> buildRecentTransactions() {
    List<ActivityItem> items = new List<ActivityItem>();

    for (Stock_Transaction__c transactionRecord : [
      SELECT
        Id,
        Name,
        Type__c,
        Quantity__c,
        Transaction_Date__c,
        Performed_By__r.Name,
        Inventory__r.Name,
        Notes__c
      FROM Stock_Transaction__c
      ORDER BY Transaction_Date__c DESC NULLS LAST, CreatedDate DESC
      LIMIT 8
    ]) {
      ActivityItem item = new ActivityItem();
      item.recordId = transactionRecord.Id;
      item.transactionNumber = transactionRecord.Name;
      item.type = transactionRecord.Type__c;
      item.quantity = transactionRecord.Quantity__c;
      item.transactionDate = transactionRecord.Transaction_Date__c;
      item.performedByName = transactionRecord.Performed_By__r == null ? null : transactionRecord.Performed_By__r.Name;
      item.inventoryName = transactionRecord.Inventory__r == null ? null : transactionRecord.Inventory__r.Name;
      item.notes = transactionRecord.Notes__c;
      items.add(item);
    }

    return items;
  }

  private static List<AlertItem> buildAlerts(SummaryData summary) {
    List<AlertItem> alerts = new List<AlertItem>();

    if (summary.lowStockCount > 0) {
      alerts.add(createAlert(
        'warning',
        'Low stock watchlist',
        summary.lowStockCount + ' inventory record(s) are at or below reorder level.'
      ));
    }

    if (summary.overStockCount > 0) {
      alerts.add(createAlert(
        'info',
        'Overstock review',
        summary.overStockCount + ' inventory record(s) are above max level.'
      ));
    }

    if (summary.transferBacklogCount > 0) {
      alerts.add(createAlert(
        'critical',
        'Transfer setup gap',
        summary.transferBacklogCount + ' submitted transfer request(s) still need destination inventory.'
      ));
    }

    if (summary.staleRequestCount > 0) {
      alerts.add(createAlert(
        'warning',
        'Aging requests',
        summary.staleRequestCount + ' submitted request(s) have been waiting longer than 48 hours.'
      ));
    }

    return alerts;
  }

  private static AlertItem createAlert(String severity, String title, String message) {
    AlertItem item = new AlertItem();
    item.severity = severity;
    item.title = title;
    item.message = message;
    return item;
  }

  private static Integer calculateWaitingHours(Datetime requestedDate) {
    if (requestedDate == null) {
      return 0;
    }

    Long elapsedMillis = System.now().getTime() - requestedDate.getTime();
    if (elapsedMillis <= 0) {
      return 0;
    }

    return Integer.valueOf(elapsedMillis / 3600000);
  }

  private static Integer toInteger(Object value) {
    if (value == null) {
      return 0;
    }

    return Integer.valueOf(String.valueOf(value));
  }

  private static Decimal toDecimal(Object value) {
    if (value == null) {
      return 0;
    }

    return Decimal.valueOf(String.valueOf(value));
  }

  public class DashboardData {
    @AuraEnabled public SummaryData summary { get; set; }
    @AuraEnabled public List<AlertItem> alerts { get; set; }
    @AuraEnabled public List<LowStockItem> lowStockItems { get; set; }
    @AuraEnabled public List<PendingRequestItem> pendingRequests { get; set; }
    @AuraEnabled public List<ActivityItem> recentTransactions { get; set; }
    @AuraEnabled public Datetime refreshedAt { get; set; }
  }

  public class SummaryData {
    @AuraEnabled public Integer inventoryCount { get; set; }
    @AuraEnabled public Integer warehouseCount { get; set; }
    @AuraEnabled public Decimal totalOnHandQty { get; set; }
    @AuraEnabled public Decimal totalReservedQty { get; set; }
    @AuraEnabled public Decimal totalAvailableQty { get; set; }
    @AuraEnabled public Decimal totalMaxLevel { get; set; }
    @AuraEnabled public Integer lowStockCount { get; set; }
    @AuraEnabled public Integer overStockCount { get; set; }
    @AuraEnabled public Integer pendingRequestCount { get; set; }
    @AuraEnabled public Integer transferBacklogCount { get; set; }
    @AuraEnabled public Integer staleRequestCount { get; set; }
    @AuraEnabled public Integer approvedTodayCount { get; set; }
    @AuraEnabled public Integer rejectedTodayCount { get; set; }
    @AuraEnabled public Integer decisionTodayCount { get; set; }
    @AuraEnabled public Decimal utilizationPercent { get; set; }
  }

  public class AlertItem {
    @AuraEnabled public String severity { get; set; }
    @AuraEnabled public String title { get; set; }
    @AuraEnabled public String message { get; set; }
  }

  public class LowStockItem {
    @AuraEnabled public Id recordId { get; set; }
    @AuraEnabled public String inventoryName { get; set; }
    @AuraEnabled public String productName { get; set; }
    @AuraEnabled public String warehouseName { get; set; }
    @AuraEnabled public Decimal quantity { get; set; }
    @AuraEnabled public Decimal availableQty { get; set; }
    @AuraEnabled public Decimal reorderLevel { get; set; }
    @AuraEnabled public Decimal maxLevel { get; set; }
    @AuraEnabled public String stockStatus { get; set; }
  }

  public class PendingRequestItem {
    @AuraEnabled public Id recordId { get; set; }
    @AuraEnabled public String requestNumber { get; set; }
    @AuraEnabled public String type { get; set; }
    @AuraEnabled public Decimal quantity { get; set; }
    @AuraEnabled public String approvalStatus { get; set; }
    @AuraEnabled public Datetime requestedDate { get; set; }
    @AuraEnabled public String requestedByName { get; set; }
    @AuraEnabled public String inventoryName { get; set; }
    @AuraEnabled public String destinationWarehouseName { get; set; }
    @AuraEnabled public String reference { get; set; }
    @AuraEnabled public Integer waitingHours { get; set; }
  }

  public class ActivityItem {
    @AuraEnabled public Id recordId { get; set; }
    @AuraEnabled public String transactionNumber { get; set; }
    @AuraEnabled public String type { get; set; }
    @AuraEnabled public Decimal quantity { get; set; }
    @AuraEnabled public Datetime transactionDate { get; set; }
    @AuraEnabled public String performedByName { get; set; }
    @AuraEnabled public String inventoryName { get; set; }
    @AuraEnabled public String notes { get; set; }
  }
}
