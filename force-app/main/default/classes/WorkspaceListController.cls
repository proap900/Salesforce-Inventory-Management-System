public with sharing class WorkspaceListController {
  private static final String ORDER_OBJECT = 'Order__c';
  private static final String PURCHASE_ORDER_OBJECT = 'Purchase_Order__c';
  private static final Integer DEFAULT_LIMIT = 60;
  private static final Integer MAX_LIMIT = 200;

  private static final List<String> ORDER_STATUSES = new List<String>{
    'Draft',
    'Confirmed',
    'Partially Fulfilled',
    'Fulfilled',
    'Cancelled'
  };
  private static final List<String> PURCHASE_ORDER_STATUSES = new List<String>{
    'Draft',
    'Submitted',
    'Approved',
    'Received',
    'Closed',
    'Cancelled'
  };

  @AuraEnabled(cacheable=true)
  public static WorkspaceListResponse getWorkspaceItems(
    String objectApiName,
    String statusFilter,
    String searchTerm,
    String scopeFilter,
    Integer limitSize
  ) {
    String normalizedObject = normalizeObjectApiName(objectApiName);
    Integer safeLimit = normalizeLimit(limitSize);
    String normalizedStatusFilter = String.isBlank(statusFilter)
      ? 'All'
      : statusFilter.trim();
    String normalizedScopeFilter = String.isBlank(scopeFilter)
      ? 'all'
      : scopeFilter.trim().toLowerCase();
    String searchNeedle = String.isBlank(searchTerm)
      ? null
      : searchTerm.trim().toLowerCase();

    WorkspaceListResponse response = new WorkspaceListResponse();
    response.objectApiName = normalizedObject;
    response.objectLabel = normalizedObject == ORDER_OBJECT
      ? 'Orders'
      : 'Purchase Orders';
    response.quickActionLabel = normalizedObject == ORDER_OBJECT
      ? 'Fulfill'
      : 'Receive';
    response.statusFilters = buildStatusFilters(normalizedObject);
    response.rows = normalizedObject == ORDER_OBJECT
      ? loadOrderRows(safeLimit, normalizedStatusFilter, normalizedScopeFilter, searchNeedle)
      : loadPurchaseOrderRows(
          safeLimit,
          normalizedStatusFilter,
          normalizedScopeFilter,
          searchNeedle
        );

    return response;
  }

  @AuraEnabled
  public static WorkspaceActionResult updateRecordStatus(
    String objectApiName,
    Id recordId,
    String newStatus
  ) {
    if (recordId == null) {
      throw new AuraHandledException('Record Id is required.');
    }
    if (String.isBlank(newStatus)) {
      throw new AuraHandledException('Status value is required.');
    }

    String normalizedObject = normalizeObjectApiName(objectApiName);
    String targetStatus = newStatus.trim();

    return normalizedObject == ORDER_OBJECT
      ? updateOrderStatus(recordId, targetStatus)
      : updatePurchaseOrderStatus(recordId, targetStatus);
  }

  @AuraEnabled
  public static WorkspaceActionResult quickCompleteRecord(
    String objectApiName,
    Id recordId
  ) {
    if (recordId == null) {
      throw new AuraHandledException('Record Id is required.');
    }

    String normalizedObject = normalizeObjectApiName(objectApiName);
    return normalizedObject == ORDER_OBJECT
      ? quickCompleteOrder(recordId)
      : quickCompletePurchaseOrder(recordId);
  }

  private static WorkspaceActionResult updateOrderStatus(
    Id orderId,
    String targetStatus
  ) {
    Order__c orderRecord = [
      SELECT Id, Status__c
      FROM Order__c
      WHERE Id = :orderId
      WITH SECURITY_ENFORCED
      LIMIT 1
      FOR UPDATE
    ];

    if (orderRecord.Status__c == targetStatus) {
      return buildActionResult(
        fetchOrderRow(orderId),
        'Order status is already ' + targetStatus + '.'
      );
    }

    Set<String> allowedStatuses = getAllowedOrderNextStatuses(orderRecord.Status__c);
    if (!allowedStatuses.contains(targetStatus)) {
      throw new AuraHandledException(
        'Status change is not allowed from ' +
          orderRecord.Status__c +
          ' to ' +
          targetStatus +
          '.'
      );
    }

    updateRecordsWithFls(
      new List<SObject>{ new Order__c(Id = orderId, Status__c = targetStatus) },
      'You do not have permission to update Order status.'
    );

    return buildActionResult(
      fetchOrderRow(orderId),
      'Order status updated to ' + targetStatus + '.'
    );
  }

  private static WorkspaceActionResult updatePurchaseOrderStatus(
    Id purchaseOrderId,
    String targetStatus
  ) {
    Purchase_Order__c poRecord = [
      SELECT Id, Status__c
      FROM Purchase_Order__c
      WHERE Id = :purchaseOrderId
      WITH SECURITY_ENFORCED
      LIMIT 1
      FOR UPDATE
    ];

    if (poRecord.Status__c == targetStatus) {
      return buildActionResult(
        fetchPurchaseOrderRow(purchaseOrderId),
        'Purchase Order status is already ' + targetStatus + '.'
      );
    }

    Set<String> allowedStatuses = getAllowedPurchaseOrderNextStatuses(
      poRecord.Status__c
    );
    if (!allowedStatuses.contains(targetStatus)) {
      throw new AuraHandledException(
        'Status change is not allowed from ' +
          poRecord.Status__c +
          ' to ' +
          targetStatus +
          '.'
      );
    }

    updateRecordsWithFls(
      new List<SObject>{
        new Purchase_Order__c(Id = purchaseOrderId, Status__c = targetStatus)
      },
      'You do not have permission to update Purchase Order status.'
    );

    return buildActionResult(
      fetchPurchaseOrderRow(purchaseOrderId),
      'Purchase Order status updated to ' + targetStatus + '.'
    );
  }

  private static WorkspaceActionResult quickCompleteOrder(Id orderId) {
    Order__c orderRecord = [
      SELECT Id, Status__c
      FROM Order__c
      WHERE Id = :orderId
      WITH SECURITY_ENFORCED
      LIMIT 1
      FOR UPDATE
    ];

    if (!canOrderQuickComplete(orderRecord.Status__c)) {
      throw new AuraHandledException(
        'Quick fulfill is available only for Confirmed or Partially Fulfilled orders.'
      );
    }

    List<Order_Line_Item__c> orderLines = [
      SELECT Id, Quantity__c, Shipped_Qty__c
      FROM Order_Line_Item__c
      WHERE Order__c = :orderId
      WITH SECURITY_ENFORCED
      FOR UPDATE
    ];

    if (orderLines.isEmpty()) {
      throw new AuraHandledException(
        'At least one Order line item is required to fulfill the order.'
      );
    }

    List<SObject> lineUpdates = new List<SObject>();
    for (Order_Line_Item__c line : orderLines) {
      Decimal orderedQty = safeDecimal(line.Quantity__c);
      Decimal shippedQty = safeDecimal(line.Shipped_Qty__c);
      if (orderedQty > shippedQty) {
        lineUpdates.add(
          new Order_Line_Item__c(Id = line.Id, Shipped_Qty__c = orderedQty)
        );
      }
    }

    if (!lineUpdates.isEmpty()) {
      updateRecordsWithFls(
        lineUpdates,
        'You do not have permission to update shipped quantities.'
      );
    }

    Set<String> allowedStatuses = getAllowedOrderNextStatuses(orderRecord.Status__c);
    if (allowedStatuses.contains('Fulfilled')) {
      updateRecordsWithFls(
        new List<SObject>{ new Order__c(Id = orderId, Status__c = 'Fulfilled') },
        'You do not have permission to update Order status.'
      );
    }

    return buildActionResult(
      fetchOrderRow(orderId),
      'Order line quantities were fully shipped.'
    );
  }

  private static WorkspaceActionResult quickCompletePurchaseOrder(Id purchaseOrderId) {
    Purchase_Order__c poRecord = [
      SELECT Id, Status__c
      FROM Purchase_Order__c
      WHERE Id = :purchaseOrderId
      WITH SECURITY_ENFORCED
      LIMIT 1
      FOR UPDATE
    ];

    if (poRecord.Status__c != 'Approved') {
      throw new AuraHandledException(
        'Quick receive is available only for Approved Purchase Orders.'
      );
    }

    List<PO_Line__c> poLines = [
      SELECT Id, Quantity__c, Received_Qty__c
      FROM PO_Line__c
      WHERE Purchase_Order__c = :purchaseOrderId
      WITH SECURITY_ENFORCED
      FOR UPDATE
    ];

    if (poLines.isEmpty()) {
      throw new AuraHandledException(
        'At least one Purchase Order line item is required to receive the order.'
      );
    }

    List<SObject> lineUpdates = new List<SObject>();
    for (PO_Line__c line : poLines) {
      Decimal orderedQty = safeDecimal(line.Quantity__c);
      Decimal receivedQty = safeDecimal(line.Received_Qty__c);
      if (orderedQty > receivedQty) {
        lineUpdates.add(
          new PO_Line__c(Id = line.Id, Received_Qty__c = orderedQty)
        );
      }
    }

    if (!lineUpdates.isEmpty()) {
      updateRecordsWithFls(
        lineUpdates,
        'You do not have permission to update received quantities.'
      );
    }

    Set<String> allowedStatuses = getAllowedPurchaseOrderNextStatuses(poRecord.Status__c);
    if (allowedStatuses.contains('Received')) {
      updateRecordsWithFls(
        new List<SObject>{
          new Purchase_Order__c(Id = purchaseOrderId, Status__c = 'Received')
        },
        'You do not have permission to update Purchase Order status.'
      );
    }

    return buildActionResult(
      fetchPurchaseOrderRow(purchaseOrderId),
      'Purchase Order line quantities were fully received.'
    );
  }

  private static List<WorkspaceRow> loadOrderRows(
    Integer rowLimit,
    String statusFilter,
    String scopeFilter,
    String searchNeedle
  ) {
    List<WorkspaceRow> rows = new List<WorkspaceRow>();
    for (Order__c orderRow : [
      SELECT
        Id,
        Name,
        CreatedDate,
        Order_Number__c,
        Customer_Name__c,
        Warehouse__r.Name,
        Order_Date__c,
        Status__c,
        Total_Ordered_Qty__c,
        Total_Shipped_Qty__c,
        Total_Amount__c,
        Line_Count__c
      FROM Order__c
      WITH SECURITY_ENFORCED
      ORDER BY LastModifiedDate DESC
      LIMIT :rowLimit
    ]) {
      WorkspaceRow row = buildOrderRow(orderRow);
      if (!matchesStatusFilter(row.status, statusFilter)) {
        continue;
      }
      if (!matchesScopeFilter(row, scopeFilter)) {
        continue;
      }
      if (!matchesSearch(row, searchNeedle)) {
        continue;
      }
      rows.add(row);
    }
    return rows;
  }

  private static List<WorkspaceRow> loadPurchaseOrderRows(
    Integer rowLimit,
    String statusFilter,
    String scopeFilter,
    String searchNeedle
  ) {
    List<WorkspaceRow> rows = new List<WorkspaceRow>();
    for (Purchase_Order__c poRow : [
      SELECT
        Id,
        Name,
        CreatedDate,
        PO_Number__c,
        Supplier__r.Name,
        Warehouse__r.Name,
        Order_Date__c,
        Expected_Date__c,
        Status__c,
        Total_Ordered_Qty__c,
        Total_Received_Qty__c,
        Total_Amount__c,
        PO_Line_Count__c
      FROM Purchase_Order__c
      WITH SECURITY_ENFORCED
      ORDER BY LastModifiedDate DESC
      LIMIT :rowLimit
    ]) {
      WorkspaceRow row = buildPurchaseOrderRow(poRow);
      if (!matchesStatusFilter(row.status, statusFilter)) {
        continue;
      }
      if (!matchesScopeFilter(row, scopeFilter)) {
        continue;
      }
      if (!matchesSearch(row, searchNeedle)) {
        continue;
      }
      rows.add(row);
    }
    return rows;
  }

  private static WorkspaceRow fetchOrderRow(Id orderId) {
    Order__c orderRow = [
      SELECT
        Id,
        Name,
        CreatedDate,
        Order_Number__c,
        Customer_Name__c,
        Warehouse__r.Name,
        Order_Date__c,
        Status__c,
        Total_Ordered_Qty__c,
        Total_Shipped_Qty__c,
        Total_Amount__c,
        Line_Count__c
      FROM Order__c
      WHERE Id = :orderId
      WITH SECURITY_ENFORCED
      LIMIT 1
    ];
    return buildOrderRow(orderRow);
  }

  private static WorkspaceRow fetchPurchaseOrderRow(Id purchaseOrderId) {
    Purchase_Order__c poRow = [
      SELECT
        Id,
        Name,
        CreatedDate,
        PO_Number__c,
        Supplier__r.Name,
        Warehouse__r.Name,
        Order_Date__c,
        Expected_Date__c,
        Status__c,
        Total_Ordered_Qty__c,
        Total_Received_Qty__c,
        Total_Amount__c,
        PO_Line_Count__c
      FROM Purchase_Order__c
      WHERE Id = :purchaseOrderId
      WITH SECURITY_ENFORCED
      LIMIT 1
    ];
    return buildPurchaseOrderRow(poRow);
  }

  private static WorkspaceRow buildOrderRow(Order__c orderRow) {
    WorkspaceRow row = new WorkspaceRow();
    row.recordId = orderRow.Id;
    row.recordName = orderRow.Name;
    row.createdDate = orderRow.CreatedDate;
    row.recordNumber = orderRow.Order_Number__c;
    row.primaryName = orderRow.Customer_Name__c;
    row.warehouseName = orderRow.Warehouse__r == null
      ? null
      : orderRow.Warehouse__r.Name;
    row.orderDate = orderRow.Order_Date__c;
    row.status = orderRow.Status__c;
    row.totalQuantity = safeDecimal(orderRow.Total_Ordered_Qty__c);
    row.completedQuantity = safeDecimal(orderRow.Total_Shipped_Qty__c);
    row.totalAmount = safeDecimal(orderRow.Total_Amount__c);
    row.lineCount = decimalToInteger(orderRow.Line_Count__c);
    row.progressPercent = toPercent(row.totalQuantity, row.completedQuantity);
    row.isEditable = isOrderEditableStatus(orderRow.Status__c);
    row.canOpenWorkspace = row.isEditable;
    row.canQuickComplete = canOrderQuickComplete(orderRow.Status__c) &&
      row.lineCount > 0 &&
      row.completedQuantity < row.totalQuantity;
    row.quickActionLabel = 'Fulfill';
    row.workspaceType = 'order';
    row.statusOptions = buildAllowedStatusOptions(ORDER_OBJECT, row.status);
    row.canChangeStatus = row.statusOptions.size() > 1;
    return row;
  }

  private static WorkspaceRow buildPurchaseOrderRow(Purchase_Order__c poRow) {
    WorkspaceRow row = new WorkspaceRow();
    row.recordId = poRow.Id;
    row.recordName = poRow.Name;
    row.createdDate = poRow.CreatedDate;
    row.recordNumber = poRow.PO_Number__c;
    row.primaryName = poRow.Supplier__r == null ? null : poRow.Supplier__r.Name;
    row.warehouseName = poRow.Warehouse__r == null
      ? null
      : poRow.Warehouse__r.Name;
    row.orderDate = poRow.Order_Date__c;
    row.expectedDate = poRow.Expected_Date__c;
    row.status = poRow.Status__c;
    row.totalQuantity = safeDecimal(poRow.Total_Ordered_Qty__c);
    row.completedQuantity = safeDecimal(poRow.Total_Received_Qty__c);
    row.totalAmount = safeDecimal(poRow.Total_Amount__c);
    row.lineCount = decimalToInteger(poRow.PO_Line_Count__c);
    row.progressPercent = toPercent(row.totalQuantity, row.completedQuantity);
    row.isEditable = isPurchaseOrderEditableStatus(poRow.Status__c);
    row.canOpenWorkspace = row.isEditable;
    row.canQuickComplete = poRow.Status__c == 'Approved' &&
      row.lineCount > 0 &&
      row.completedQuantity < row.totalQuantity;
    row.quickActionLabel = 'Receive';
    row.workspaceType = 'purchaseOrder';
    row.statusOptions = buildAllowedStatusOptions(PURCHASE_ORDER_OBJECT, row.status);
    row.canChangeStatus = row.statusOptions.size() > 1;
    return row;
  }

  private static Boolean matchesStatusFilter(String statusValue, String statusFilter) {
    if (String.isBlank(statusFilter) || statusFilter == 'All') {
      return true;
    }
    return statusValue == statusFilter;
  }

  private static Boolean matchesScopeFilter(WorkspaceRow row, String scopeFilter) {
    if (String.isBlank(scopeFilter) || scopeFilter == 'all') {
      return true;
    }
    if (scopeFilter == 'editable') {
      return row.isEditable;
    }
    if (scopeFilter == 'locked') {
      return !row.isEditable;
    }
    if (scopeFilter == 'needsaction') {
      return row.canQuickComplete;
    }
    return true;
  }

  private static Boolean matchesSearch(WorkspaceRow row, String searchNeedle) {
    if (String.isBlank(searchNeedle)) {
      return true;
    }

    String searchableText = String.join(
      new List<String>{
        safeText(row.recordName),
        safeText(row.recordNumber),
        safeText(row.primaryName),
        safeText(row.warehouseName),
        safeText(row.status)
      },
      ' '
    ).toLowerCase();

    return searchableText.contains(searchNeedle);
  }

  private static Integer normalizeLimit(Integer limitSize) {
    if (limitSize == null || limitSize <= 0) {
      return DEFAULT_LIMIT;
    }
    return Math.min(limitSize, MAX_LIMIT);
  }

  private static String normalizeObjectApiName(String objectApiName) {
    String normalizedObject = String.isBlank(objectApiName)
      ? ORDER_OBJECT
      : objectApiName.trim();

    if (normalizedObject != ORDER_OBJECT && normalizedObject != PURCHASE_ORDER_OBJECT) {
      throw new AuraHandledException(
        'Unsupported object type. Use Order__c or Purchase_Order__c.'
      );
    }

    return normalizedObject;
  }

  private static Decimal safeDecimal(Decimal value) {
    return value == null ? 0 : value;
  }

  private static Integer decimalToInteger(Decimal value) {
    return value == null ? 0 : Integer.valueOf(value.setScale(0));
  }

  private static Integer toPercent(Decimal totalQty, Decimal completedQty) {
    Decimal denominator = safeDecimal(totalQty);
    if (denominator <= 0) {
      return 0;
    }

    Decimal pct = (safeDecimal(completedQty) * 100) / denominator;
    if (pct < 0) {
      pct = 0;
    }
    if (pct > 100) {
      pct = 100;
    }

    return Integer.valueOf(pct.setScale(0));
  }

  private static String safeText(String value) {
    return value == null ? '' : value;
  }

  private static Boolean isOrderEditableStatus(String statusValue) {
    return statusValue == 'Draft' ||
      statusValue == 'Confirmed' ||
      statusValue == 'Partially Fulfilled';
  }

  private static Boolean isPurchaseOrderEditableStatus(String statusValue) {
    return statusValue == 'Draft' ||
      statusValue == 'Submitted' ||
      statusValue == 'Approved';
  }

  private static Boolean canOrderQuickComplete(String statusValue) {
    return statusValue == 'Confirmed' || statusValue == 'Partially Fulfilled';
  }

  private static Set<String> getAllowedOrderNextStatuses(String currentStatus) {
    if (currentStatus == 'Draft') {
      return new Set<String>{ 'Confirmed', 'Cancelled' };
    }
    if (currentStatus == 'Confirmed') {
      return new Set<String>{
        'Partially Fulfilled',
        'Fulfilled',
        'Cancelled'
      };
    }
    if (currentStatus == 'Partially Fulfilled') {
      return new Set<String>{ 'Fulfilled', 'Cancelled' };
    }
    return new Set<String>();
  }

  private static Set<String> getAllowedPurchaseOrderNextStatuses(String currentStatus) {
    if (currentStatus == 'Draft') {
      return new Set<String>{ 'Submitted', 'Cancelled' };
    }
    if (currentStatus == 'Submitted') {
      return new Set<String>{ 'Approved', 'Cancelled' };
    }
    if (currentStatus == 'Approved') {
      return new Set<String>{ 'Received' };
    }
    if (currentStatus == 'Received') {
      return new Set<String>{ 'Closed' };
    }
    return new Set<String>();
  }

  private static List<SelectOptionData> buildStatusFilters(String objectApiName) {
    List<SelectOptionData> options = new List<SelectOptionData>();
    options.add(new SelectOptionData('All', 'All'));

    List<String> statuses = objectApiName == ORDER_OBJECT
      ? ORDER_STATUSES
      : PURCHASE_ORDER_STATUSES;

    for (String statusValue : statuses) {
      options.add(new SelectOptionData(statusValue, statusValue));
    }

    return options;
  }

  private static List<SelectOptionData> buildAllowedStatusOptions(
    String objectApiName,
    String currentStatus
  ) {
    List<SelectOptionData> options = new List<SelectOptionData>();
    if (!String.isBlank(currentStatus)) {
      options.add(new SelectOptionData(currentStatus, currentStatus));
    }

    Set<String> allowedStatuses = objectApiName == ORDER_OBJECT
      ? getAllowedOrderNextStatuses(currentStatus)
      : getAllowedPurchaseOrderNextStatuses(currentStatus);

    List<String> statusOrder = objectApiName == ORDER_OBJECT
      ? ORDER_STATUSES
      : PURCHASE_ORDER_STATUSES;

    for (String candidateStatus : statusOrder) {
      if (allowedStatuses.contains(candidateStatus)) {
        options.add(new SelectOptionData(candidateStatus, candidateStatus));
      }
    }

    return options;
  }

  private static void updateRecordsWithFls(
    List<SObject> records,
    String noAccessMessage
  ) {
    if (records == null || records.isEmpty()) {
      return;
    }

    SObjectAccessDecision decision = Security.stripInaccessible(
      AccessType.UPDATABLE,
      records
    );

    if (hasRemovedFields(decision)) {
      throw new AuraHandledException(noAccessMessage);
    }

    update decision.getRecords();
  }

  private static Boolean hasRemovedFields(SObjectAccessDecision decision) {
    if (decision == null) {
      return false;
    }

    Map<String, Set<String>> removedFields = decision.getRemovedFields();
    if (removedFields == null || removedFields.isEmpty()) {
      return false;
    }

    for (Set<String> fieldsByType : removedFields.values()) {
      if (fieldsByType != null && !fieldsByType.isEmpty()) {
        return true;
      }
    }

    return false;
  }

  private static WorkspaceActionResult buildActionResult(
    WorkspaceRow row,
    String message
  ) {
    WorkspaceActionResult result = new WorkspaceActionResult();
    result.row = row;
    result.message = message;
    return result;
  }

  public class WorkspaceListResponse {
    @AuraEnabled
    public String objectApiName;

    @AuraEnabled
    public String objectLabel;

    @AuraEnabled
    public String quickActionLabel;

    @AuraEnabled
    public List<SelectOptionData> statusFilters;

    @AuraEnabled
    public List<WorkspaceRow> rows;
  }

  public class WorkspaceActionResult {
    @AuraEnabled
    public WorkspaceRow row;

    @AuraEnabled
    public String message;
  }

  public class WorkspaceRow {
    @AuraEnabled
    public Id recordId;

    @AuraEnabled
    public String recordName;

    @AuraEnabled
    public String recordNumber;

    @AuraEnabled
    public String primaryName;

    @AuraEnabled
    public String warehouseName;

    @AuraEnabled
    public Date orderDate;

    @AuraEnabled
    public Datetime createdDate;

    @AuraEnabled
    public Date expectedDate;

    @AuraEnabled
    public String status;

    @AuraEnabled
    public Decimal totalQuantity;

    @AuraEnabled
    public Decimal completedQuantity;

    @AuraEnabled
    public Decimal totalAmount;

    @AuraEnabled
    public Integer lineCount;

    @AuraEnabled
    public Integer progressPercent;

    @AuraEnabled
    public Boolean isEditable;

    @AuraEnabled
    public Boolean canOpenWorkspace;

    @AuraEnabled
    public Boolean canQuickComplete;

    @AuraEnabled
    public Boolean canChangeStatus;

    @AuraEnabled
    public String quickActionLabel;

    @AuraEnabled
    public String workspaceType;

    @AuraEnabled
    public List<SelectOptionData> statusOptions;
  }

  public class SelectOptionData {
    @AuraEnabled
    public String label;

    @AuraEnabled
    public String value;

    public SelectOptionData(String label, String value) {
      this.label = label;
      this.value = value;
    }
  }
}
