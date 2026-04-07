public with sharing class SalesDashboardController {
  private static final List<String> ORDER_STATUS_ORDER = new List<String>{
    'Draft',
    'Confirmed',
    'Partially Fulfilled',
    'Fulfilled',
    'Cancelled'
  };

  private static final List<String> FULFILLMENT_STATUS_ORDER = new List<String>{
    'Pending',
    'Partially Fulfilled',
    'Fulfilled'
  };

  private static final List<String> INVOICE_STATUS_ORDER = new List<String>{
    'Draft',
    'Sent',
    'Paid',
    'Void'
  };

  private static final Integer RECENT_LIMIT = 5;
  private static final Integer TOP_CUSTOMER_LIMIT = 5;

  @AuraEnabled(cacheable=true)
  public static SalesDashboardData getDashboardData(String periodKey, String warehouseId) {
    DashboardContext context = resolveContext(periodKey);
    Id selectedWarehouseId = String.isBlank(warehouseId) ? null : Id.valueOf(warehouseId);

    Date startDate = context.startDate;
    Date endDate = context.endDate;
    DateTime startDateTime = startDate == null
      ? null
      : DateTime.newInstance(startDate, Time.newInstance(0, 0, 0, 0));
    DateTime endDateTime = endDate == null
      ? null
      : DateTime.newInstance(endDate.addDays(1), Time.newInstance(0, 0, 0, 0));

    SalesDashboardData dashboardData = new SalesDashboardData();
    dashboardData.periodKey = context.periodKey;
    dashboardData.periodLabel = context.periodLabel;
    dashboardData.currencyCode = String.isBlank(UserInfo.getDefaultCurrency())
      ? 'USD'
      : UserInfo.getDefaultCurrency();
    dashboardData.summary = buildSummary(startDate, endDate, startDateTime, endDateTime, selectedWarehouseId);
    dashboardData.orderStatusBuckets = buildOrderStatusBuckets(startDate, endDate, selectedWarehouseId, dashboardData.summary.orderCount);
    dashboardData.fulfillmentStatusBuckets = buildFulfillmentStatusBuckets(startDate, endDate, selectedWarehouseId, dashboardData.summary.orderCount);
    dashboardData.invoiceStatusBuckets = buildInvoiceStatusBuckets(startDateTime, endDateTime, selectedWarehouseId, dashboardData.summary.invoiceCount);
    dashboardData.priorityItems = buildPriorityItems(selectedWarehouseId);
    dashboardData.topCustomers = buildTopCustomers(startDate, endDate, selectedWarehouseId);
    dashboardData.recentOrders = buildRecentOrders(startDate, endDate, selectedWarehouseId);
    dashboardData.recentInvoices = buildRecentInvoices(startDateTime, endDateTime, selectedWarehouseId);
    dashboardData.warehouseOptions = buildWarehouseOptions();
    dashboardData.refreshedAt = System.now();
    return dashboardData;
  }

  private static SalesSummary buildSummary(
    Date startDate,
    Date endDate,
    DateTime startDateTime,
    DateTime endDateTime,
    Id selectedWarehouseId
  ) {
    String orderScopeClause = buildOrderScopeClause(startDate, endDate, selectedWarehouseId);
    String invoiceCreatedScopeClause = buildInvoiceCreatedScopeClause(startDateTime, endDateTime, selectedWarehouseId);
    String invoicePaidScopeClause = buildInvoicePaidScopeClause(startDate, endDate, selectedWarehouseId);

    AggregateResult orderTotals = Database.query(
      'SELECT COUNT(Id) recordCount, '
      + 'SUM(Total_Amount__c) totalOrderValue, '
      + 'SUM(Total_Ordered_Qty__c) totalOrderedQty, '
      + 'SUM(Total_Shipped_Qty__c) totalShippedQty '
      + 'FROM Order__c'
      + orderScopeClause
    );

    AggregateResult invoiceTotals = Database.query(
      'SELECT COUNT(Id) recordCount, '
      + 'SUM(Total__c) totalInvoiceValue, '
      + 'SUM(Amount__c) subtotalValue, '
      + 'SUM(Tax__c) taxValue '
      + 'FROM Invoice__c'
      + invoiceCreatedScopeClause
    );

    AggregateResult collectedTotals = Database.query(
      'SELECT COUNT(Id) recordCount, SUM(Total__c) totalCollectedValue '
      + 'FROM Invoice__c'
      + invoicePaidScopeClause
    );

    Integer generatedInvoiceCount = queryCount(
      'SELECT Id FROM Order__c'
      + orderScopeClause
      + ' AND Invoice_Generated__c = true'
    );

    Integer awaitingInvoiceCount = queryCount(
      'SELECT Id FROM Order__c'
      + buildOrderBacklogClause(selectedWarehouseId)
      + ' AND Status__c IN (\'Confirmed\', \'Partially Fulfilled\', \'Fulfilled\')'
      + ' AND Invoice_Generated__c = false'
    );

    Map<String, BucketStats> fulfillmentStats = collectFulfillmentBucketStats(startDate, endDate, selectedWarehouseId);
    Integer partialFulfillmentCount = fulfillmentStats.containsKey('Partially Fulfilled')
      ? fulfillmentStats.get('Partially Fulfilled').recordCount
      : 0;

    Integer overdueInvoiceCount = queryCount(
      'SELECT Id FROM Invoice__c'
      + buildInvoiceBacklogClause(selectedWarehouseId)
      + ' AND Status__c NOT IN (\'Paid\', \'Void\')'
      + ' AND Due_Date__c < TODAY'
    );

    Date dueSoonEndDate = Date.today().addDays(7);
    Integer dueSoonInvoiceCount = queryCount(
      'SELECT Id FROM Invoice__c'
      + buildInvoiceBacklogClause(selectedWarehouseId)
      + ' AND Status__c NOT IN (\'Paid\', \'Void\')'
      + ' AND Due_Date__c >= TODAY'
      + ' AND Due_Date__c <= ' + soqlDateLiteral(dueSoonEndDate)
    );

    SalesSummary summary = new SalesSummary();
    summary.orderCount = toInteger(orderTotals.get('recordCount'));
    summary.orderValue = toDecimal(orderTotals.get('totalOrderValue'));
    summary.orderedQty = toDecimal(orderTotals.get('totalOrderedQty'));
    summary.shippedQty = toDecimal(orderTotals.get('totalShippedQty'));
    summary.averageOrderValue = summary.orderCount > 0 ? summary.orderValue / summary.orderCount : 0;
    summary.fulfillmentRate = summary.orderedQty > 0 ? (summary.shippedQty / summary.orderedQty) * 100 : 0;
    summary.invoiceCount = toInteger(invoiceTotals.get('recordCount'));
    summary.invoicedValue = toDecimal(invoiceTotals.get('totalInvoiceValue'));
    summary.invoiceSubtotal = toDecimal(invoiceTotals.get('subtotalValue'));
    summary.invoiceTax = toDecimal(invoiceTotals.get('taxValue'));
    summary.collectedCount = toInteger(collectedTotals.get('recordCount'));
    summary.collectedValue = toDecimal(collectedTotals.get('totalCollectedValue'));
    summary.collectionRate = summary.invoicedValue > 0 ? (summary.collectedValue / summary.invoicedValue) * 100 : 0;
    summary.generatedInvoiceCount = generatedInvoiceCount;
    summary.invoiceCoverageRate = summary.orderCount > 0
      ? (Decimal.valueOf(generatedInvoiceCount) / summary.orderCount) * 100
      : 0;
    summary.awaitingInvoiceCount = awaitingInvoiceCount;
    summary.partialFulfillmentCount = partialFulfillmentCount;
    summary.overdueInvoiceCount = overdueInvoiceCount;
    summary.dueSoonInvoiceCount = dueSoonInvoiceCount;
    return summary;
  }

  private static List<StatusBucket> buildOrderStatusBuckets(
    Date startDate,
    Date endDate,
    Id selectedWarehouseId,
    Integer totalRecords
  ) {
    return buildBuckets(
      ORDER_STATUS_ORDER,
      collectBucketStats(
        'SELECT Status__c bucketValue, COUNT(Id) recordCount, SUM(Total_Amount__c) totalValue '
        + 'FROM Order__c'
        + buildOrderScopeClause(startDate, endDate, selectedWarehouseId)
        + ' GROUP BY Status__c'
      ),
      totalRecords
    );
  }

  private static List<StatusBucket> buildFulfillmentStatusBuckets(
    Date startDate,
    Date endDate,
    Id selectedWarehouseId,
    Integer totalRecords
  ) {
    return buildBuckets(
      FULFILLMENT_STATUS_ORDER,
      collectFulfillmentBucketStats(startDate, endDate, selectedWarehouseId),
      totalRecords
    );
  }

  private static List<StatusBucket> buildInvoiceStatusBuckets(
    DateTime startDateTime,
    DateTime endDateTime,
    Id selectedWarehouseId,
    Integer totalRecords
  ) {
    return buildBuckets(
      INVOICE_STATUS_ORDER,
      collectBucketStats(
        'SELECT Status__c bucketValue, COUNT(Id) recordCount, SUM(Total__c) totalValue '
        + 'FROM Invoice__c'
        + buildInvoiceCreatedScopeClause(startDateTime, endDateTime, selectedWarehouseId)
        + ' GROUP BY Status__c'
      ),
      totalRecords
    );
  }

  private static List<PriorityItem> buildPriorityItems(Id selectedWarehouseId) {
    List<PriorityItem> items = new List<PriorityItem>();

    Integer awaitingInvoiceCount = queryCount(
      'SELECT Id FROM Order__c'
      + buildOrderBacklogClause(selectedWarehouseId)
      + ' AND Status__c IN (\'Confirmed\', \'Partially Fulfilled\', \'Fulfilled\')'
      + ' AND Invoice_Generated__c = false'
    );
    if (awaitingInvoiceCount > 0) {
      items.add(createPriorityItem(
        'warning',
        'Invoices pending creation',
        awaitingInvoiceCount,
        'Confirmed and fulfilled orders should be invoiced without delay.'
      ));
    }

    Integer partialFulfillmentCount = queryCount(
      'SELECT Id FROM Order__c'
      + buildOrderBacklogClause(selectedWarehouseId)
      + ' AND Fulfillment_Status__c = \'Partially Fulfilled\''
    );
    if (partialFulfillmentCount > 0) {
      items.add(createPriorityItem(
        'info',
        'Partially fulfilled orders',
        partialFulfillmentCount,
        'These orders need shipment completion or a customer follow-up.'
      ));
    }

    Integer overdueInvoiceCount = queryCount(
      'SELECT Id FROM Invoice__c'
      + buildInvoiceBacklogClause(selectedWarehouseId)
      + ' AND Status__c NOT IN (\'Paid\', \'Void\')'
      + ' AND Due_Date__c < TODAY'
    );
    if (overdueInvoiceCount > 0) {
      items.add(createPriorityItem(
        'critical',
        'Overdue invoices',
        overdueInvoiceCount,
        'Collection follow-up is required for invoices past their due date.'
      ));
    }

    Date dueSoonEndDate = Date.today().addDays(7);
    Integer dueSoonInvoiceCount = queryCount(
      'SELECT Id FROM Invoice__c'
      + buildInvoiceBacklogClause(selectedWarehouseId)
      + ' AND Status__c NOT IN (\'Paid\', \'Void\')'
      + ' AND Due_Date__c >= TODAY'
      + ' AND Due_Date__c <= ' + soqlDateLiteral(dueSoonEndDate)
    );
    if (dueSoonInvoiceCount > 0) {
      items.add(createPriorityItem(
        'neutral',
        'Invoices due soon',
        dueSoonInvoiceCount,
        'Review invoices due within the next seven days.'
      ));
    }

    return items;
  }

  private static List<CustomerItem> buildTopCustomers(Date startDate, Date endDate, Id selectedWarehouseId) {
    List<CustomerItem> items = new List<CustomerItem>();

    for (AggregateResult row : Database.query(
      'SELECT Customer_Name__c bucketValue, COUNT(Id) recordCount, SUM(Total_Amount__c) totalValue '
      + 'FROM Order__c'
      + buildOrderScopeClause(startDate, endDate, selectedWarehouseId)
      + ' AND Customer_Name__c != null'
      + ' GROUP BY Customer_Name__c'
      + ' ORDER BY SUM(Total_Amount__c) DESC'
      + ' LIMIT ' + String.valueOf(TOP_CUSTOMER_LIMIT)
    )) {
      CustomerItem item = new CustomerItem();
      item.customerName = String.valueOf(row.get('bucketValue'));
      item.orderCount = toInteger(row.get('recordCount'));
      item.totalValue = toDecimal(row.get('totalValue'));
      item.averageOrderValue = item.orderCount > 0 ? item.totalValue / item.orderCount : 0;
      items.add(item);
    }

    return items;
  }

  private static List<RecentSalesItem> buildRecentOrders(Date startDate, Date endDate, Id selectedWarehouseId) {
    List<RecentSalesItem> items = new List<RecentSalesItem>();
    String queryString =
      'SELECT Id, Name, Order_Number__c, Customer_Name__c, Warehouse__r.Name, Status__c, Fulfillment_Status__c, Total_Amount__c, Order_Date__c, Invoice_Generated__c '
      + 'FROM Order__c'
      + buildOrderScopeClause(startDate, endDate, selectedWarehouseId)
      + ' ORDER BY Order_Date__c DESC NULLS LAST, CreatedDate DESC'
      + ' LIMIT ' + String.valueOf(RECENT_LIMIT);

    for (Order__c orderRecord : Database.query(queryString)) {
      items.add(buildOrderActivityItem(orderRecord));
    }

    return items;
  }

  private static List<RecentSalesItem> buildRecentInvoices(
    DateTime startDateTime,
    DateTime endDateTime,
    Id selectedWarehouseId
  ) {
    List<RecentSalesItem> items = new List<RecentSalesItem>();
    String queryString =
      'SELECT Id, Name, Invoice_Number__c, Customer_Name__c, Status__c, Total__c, Due_Date__c, Paid_Date__c, CreatedDate, Order__r.Order_Number__c, Order__r.Order_Date__c, Order__r.Warehouse__r.Name '
      + 'FROM Invoice__c'
      + buildInvoiceCreatedScopeClause(startDateTime, endDateTime, selectedWarehouseId)
      + ' ORDER BY CreatedDate DESC'
      + ' LIMIT ' + String.valueOf(RECENT_LIMIT);

    for (Invoice__c invoiceRecord : Database.query(queryString)) {
      items.add(buildInvoiceActivityItem(invoiceRecord));
    }

    return items;
  }

  private static RecentSalesItem buildOrderActivityItem(Order__c orderRecord) {
    RecentSalesItem item = new RecentSalesItem();
    item.recordId = orderRecord.Id;
    item.recordUrl = '/' + String.valueOf(orderRecord.Id);
    item.recordType = 'Order';
    item.recordNumber = orderRecord.Order_Number__c;
    item.recordName = orderRecord.Name;
    item.primaryText = String.isBlank(orderRecord.Customer_Name__c) ? 'Unknown customer' : orderRecord.Customer_Name__c;
    item.secondaryText = orderRecord.Warehouse__r == null ? 'Warehouse unavailable' : orderRecord.Warehouse__r.Name;
    item.status = orderRecord.Status__c;
    item.detailText = String.isBlank(orderRecord.Fulfillment_Status__c)
      ? 'Fulfillment status unavailable'
      : orderRecord.Fulfillment_Status__c;
    item.amount = orderRecord.Total_Amount__c;
    item.amountLabel = 'Order value';
    item.dateValue = orderRecord.Order_Date__c;
    item.dateLabel = 'Order date';
    item.flagLabel = orderRecord.Invoice_Generated__c ? 'Invoiced' : 'Invoice pending';
    item.tone = toneForOrderStatus(orderRecord.Status__c);
    return item;
  }

  private static RecentSalesItem buildInvoiceActivityItem(Invoice__c invoiceRecord) {
    RecentSalesItem item = new RecentSalesItem();
    item.recordId = invoiceRecord.Id;
    item.recordUrl = '/' + String.valueOf(invoiceRecord.Id);
    item.recordType = 'Invoice';
    item.recordNumber = invoiceRecord.Invoice_Number__c;
    item.recordName = invoiceRecord.Name;
    item.primaryText = String.isBlank(invoiceRecord.Customer_Name__c) ? 'Unknown customer' : invoiceRecord.Customer_Name__c;
    item.secondaryText = invoiceRecord.Order__r == null || String.isBlank(invoiceRecord.Order__r.Order_Number__c)
      ? 'Order unavailable'
      : invoiceRecord.Order__r.Order_Number__c;
    item.status = invoiceRecord.Status__c;
    item.detailText = invoiceRecord.Paid_Date__c == null
      ? 'Due ' + formatDate(invoiceRecord.Due_Date__c)
      : 'Paid ' + formatDate(invoiceRecord.Paid_Date__c);
    item.amount = invoiceRecord.Total__c;
    item.amountLabel = 'Invoice total';
    item.dateValue = invoiceRecord.CreatedDate.date();
    item.dateLabel = 'Created';
    item.flagLabel = invoiceRecord.Status__c == 'Paid' ? 'Collected' : 'Open';
    item.tone = toneForInvoiceStatus(invoiceRecord.Status__c);
    return item;
  }

  private static List<StatusBucket> buildBuckets(
    List<String> statusOrder,
    Map<String, BucketStats> statsByStatus,
    Integer totalRecords
  ) {
    List<StatusBucket> buckets = new List<StatusBucket>();
    for (String statusValue : statusOrder) {
      BucketStats stats = statsByStatus.containsKey(statusValue)
        ? statsByStatus.get(statusValue)
        : new BucketStats();

      StatusBucket bucket = new StatusBucket();
      bucket.label = statusValue;
      bucket.recordCount = stats.recordCount;
      bucket.totalValue = stats.totalValue;
      bucket.percent = totalRecords > 0 ? (Decimal.valueOf(stats.recordCount) / totalRecords) * 100 : 0;
      bucket.tone = toneForBucket(statusValue);
      buckets.add(bucket);
    }

    return buckets;
  }

  private static Map<String, BucketStats> collectBucketStats(String queryString) {
    Map<String, BucketStats> statsByStatus = new Map<String, BucketStats>();
    for (AggregateResult row : Database.query(queryString)) {
      Object bucketValueObject = row.get('bucketValue');
      if (bucketValueObject == null) {
        continue;
      }

      String bucketValue = String.valueOf(bucketValueObject);
      BucketStats stats = new BucketStats();
      stats.recordCount = toInteger(row.get('recordCount'));
      stats.totalValue = toDecimal(row.get('totalValue'));
      statsByStatus.put(bucketValue, stats);
    }

    return statsByStatus;
  }

  private static Map<String, BucketStats> collectFulfillmentBucketStats(
    Date startDate,
    Date endDate,
    Id selectedWarehouseId
  ) {
    Map<String, BucketStats> statsByStatus = new Map<String, BucketStats>();
    String queryString =
      'SELECT Total_Amount__c, Total_Ordered_Qty__c, Total_Shipped_Qty__c '
      + 'FROM Order__c'
      + buildOrderScopeClause(startDate, endDate, selectedWarehouseId);

    for (Order__c orderRecord : Database.query(queryString)) {
      String fulfillmentStatus = resolveFulfillmentStatus(orderRecord.Total_Ordered_Qty__c, orderRecord.Total_Shipped_Qty__c);
      if (String.isBlank(fulfillmentStatus)) {
        continue;
      }

      BucketStats stats = statsByStatus.containsKey(fulfillmentStatus)
        ? statsByStatus.get(fulfillmentStatus)
        : new BucketStats();
      stats.recordCount++;
      stats.totalValue += orderRecord.Total_Amount__c == null ? 0 : orderRecord.Total_Amount__c;
      statsByStatus.put(fulfillmentStatus, stats);
    }

    return statsByStatus;
  }

  private static String resolveFulfillmentStatus(Decimal orderedQty, Decimal shippedQty) {
    Decimal normalizedOrderedQty = orderedQty == null ? 0 : orderedQty;
    Decimal normalizedShippedQty = shippedQty == null ? 0 : shippedQty;

    if (normalizedOrderedQty <= 0) {
      return 'Pending';
    }

    if (normalizedShippedQty >= normalizedOrderedQty) {
      return 'Fulfilled';
    }

    if (normalizedShippedQty > 0) {
      return 'Partially Fulfilled';
    }

    return 'Pending';
  }

  private static List<FilterOption> buildWarehouseOptions() {
    List<FilterOption> options = new List<FilterOption>();
    options.add(new FilterOption('All warehouses', ''));
    for (Warehouse__c warehouseRecord : [
      SELECT Id, Name
      FROM Warehouse__c
      WHERE Is_Active__c = true
      ORDER BY Name ASC
    ]) {
      options.add(new FilterOption(warehouseRecord.Name, String.valueOf(warehouseRecord.Id)));
    }
    return options;
  }

  private static String buildOrderScopeClause(Date startDate, Date endDate, Id selectedWarehouseId) {
    List<String> predicates = new List<String>();
    if (startDate != null) {
      predicates.add('Order_Date__c >= ' + soqlDateLiteral(startDate));
    }
    if (endDate != null) {
      predicates.add('Order_Date__c <= ' + soqlDateLiteral(endDate));
    }
    if (selectedWarehouseId != null) {
      predicates.add('Warehouse__c = ' + soqlIdLiteral(selectedWarehouseId));
    }

    if (predicates.isEmpty()) {
      return ' WHERE Id != null';
    }

    return ' WHERE ' + String.join(predicates, ' AND ');
  }

  private static String buildOrderBacklogClause(Id selectedWarehouseId) {
    if (selectedWarehouseId == null) {
      return ' WHERE Id != null';
    }

    return ' WHERE Warehouse__c = ' + soqlIdLiteral(selectedWarehouseId);
  }

  private static String buildInvoiceCreatedScopeClause(
    DateTime startDateTime,
    DateTime endDateTime,
    Id selectedWarehouseId
  ) {
    List<String> predicates = new List<String>();
    if (startDateTime != null) {
      predicates.add('CreatedDate >= ' + soqlDateTimeLiteral(startDateTime));
    }
    if (endDateTime != null) {
      predicates.add('CreatedDate < ' + soqlDateTimeLiteral(endDateTime));
    }
    if (selectedWarehouseId != null) {
      predicates.add('Order__r.Warehouse__c = ' + soqlIdLiteral(selectedWarehouseId));
    }

    if (predicates.isEmpty()) {
      return ' WHERE Id != null';
    }

    return ' WHERE ' + String.join(predicates, ' AND ');
  }

  private static String buildInvoicePaidScopeClause(
    Date startDate,
    Date endDate,
    Id selectedWarehouseId
  ) {
    List<String> predicates = new List<String>();
    if (startDate != null) {
      predicates.add('Paid_Date__c >= ' + soqlDateLiteral(startDate));
    }
    if (endDate != null) {
      predicates.add('Paid_Date__c <= ' + soqlDateLiteral(endDate));
    }
    predicates.add('Status__c = \'Paid\'');
    if (selectedWarehouseId != null) {
      predicates.add('Order__r.Warehouse__c = ' + soqlIdLiteral(selectedWarehouseId));
    }

    return ' WHERE ' + String.join(predicates, ' AND ');
  }

  private static String buildInvoiceBacklogClause(Id selectedWarehouseId) {
    if (selectedWarehouseId == null) {
      return ' WHERE Id != null';
    }

    return ' WHERE Order__r.Warehouse__c = ' + soqlIdLiteral(selectedWarehouseId);
  }

  private static DashboardContext resolveContext(String periodKey) {
    String normalizedKey = String.isBlank(periodKey) ? 'thismonth' : periodKey.trim().toLowerCase();

    DashboardContext context = new DashboardContext();
    context.periodKey = normalizedKey;

    if (normalizedKey == 'last30') {
      context.startDate = Date.today().addDays(-29);
      context.endDate = Date.today();
      context.periodLabel = 'Last 30 Days';
      return context;
    }

    if (normalizedKey == 'quartertodate') {
      context.startDate = startOfQuarter(Date.today());
      context.endDate = Date.today();
      context.periodLabel = 'Quarter to Date';
      return context;
    }

    if (normalizedKey == 'yeartodate') {
      context.startDate = Date.newInstance(Date.today().year(), 1, 1);
      context.endDate = Date.today();
      context.periodLabel = 'Year to Date';
      return context;
    }

    if (normalizedKey == 'alltime') {
      context.startDate = null;
      context.endDate = null;
      context.periodLabel = 'All Time';
      return context;
    }

    context.startDate = Date.today().toStartOfMonth();
    context.endDate = Date.today();
    context.periodLabel = 'This Month';
    context.periodKey = 'thismonth';
    return context;
  }

  private static String soqlDateLiteral(Date dateValue) {
    return String.valueOf(dateValue);
  }

  private static String soqlDateTimeLiteral(DateTime dateTimeValue) {
    return dateTimeValue.formatGmt('yyyy-MM-dd\'T\'HH:mm:ss\'Z\'');
  }

  private static String soqlIdLiteral(Id idValue) {
    return '\'' + String.valueOf(idValue) + '\'';
  }

  private static Date startOfQuarter(Date todayValue) {
    Integer quarterStartMonth = (((todayValue.month() - 1) / 3) * 3) + 1;
    return Date.newInstance(todayValue.year(), quarterStartMonth, 1);
  }

  private static Integer queryCount(String queryString) {
    return Database.query(queryString).size();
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

  private static String formatDate(Date dateValue) {
    if (dateValue == null) {
      return 'N/A';
    }

    return dateValue.format();
  }

  private static PriorityItem createPriorityItem(String severity, String title, Integer countValue, String message) {
    PriorityItem item = new PriorityItem();
    item.severity = severity;
    item.title = title;
    item.count = countValue;
    item.message = message;
    return item;
  }

  private static String toneForBucket(String statusValue) {
    if (statusValue == 'Fulfilled' || statusValue == 'Paid') {
      return 'success';
    }

    if (statusValue == 'Partially Fulfilled' || statusValue == 'Sent') {
      return 'warning';
    }

    if (statusValue == 'Cancelled' || statusValue == 'Void') {
      return 'critical';
    }

    return 'neutral';
  }

  private static String toneForOrderStatus(String statusValue) {
    if (statusValue == 'Fulfilled') {
      return 'success';
    }

    if (statusValue == 'Partially Fulfilled') {
      return 'warning';
    }

    if (statusValue == 'Cancelled') {
      return 'critical';
    }

    if (statusValue == 'Confirmed') {
      return 'accent';
    }

    return 'neutral';
  }

  private static String toneForInvoiceStatus(String statusValue) {
    if (statusValue == 'Paid') {
      return 'success';
    }

    if (statusValue == 'Sent') {
      return 'warning';
    }

    if (statusValue == 'Void') {
      return 'critical';
    }

    return 'neutral';
  }

  public class SalesDashboardData {
    @AuraEnabled public String periodKey { get; set; }
    @AuraEnabled public String periodLabel { get; set; }
    @AuraEnabled public String currencyCode { get; set; }
    @AuraEnabled public SalesSummary summary { get; set; }
    @AuraEnabled public List<StatusBucket> orderStatusBuckets { get; set; }
    @AuraEnabled public List<StatusBucket> fulfillmentStatusBuckets { get; set; }
    @AuraEnabled public List<StatusBucket> invoiceStatusBuckets { get; set; }
    @AuraEnabled public List<PriorityItem> priorityItems { get; set; }
    @AuraEnabled public List<CustomerItem> topCustomers { get; set; }
    @AuraEnabled public List<RecentSalesItem> recentOrders { get; set; }
    @AuraEnabled public List<RecentSalesItem> recentInvoices { get; set; }
    @AuraEnabled public List<FilterOption> warehouseOptions { get; set; }
    @AuraEnabled public Datetime refreshedAt { get; set; }
  }

  public class SalesSummary {
    @AuraEnabled public Integer orderCount { get; set; }
    @AuraEnabled public Decimal orderValue { get; set; }
    @AuraEnabled public Decimal averageOrderValue { get; set; }
    @AuraEnabled public Decimal orderedQty { get; set; }
    @AuraEnabled public Decimal shippedQty { get; set; }
    @AuraEnabled public Decimal fulfillmentRate { get; set; }
    @AuraEnabled public Integer invoiceCount { get; set; }
    @AuraEnabled public Decimal invoicedValue { get; set; }
    @AuraEnabled public Decimal invoiceSubtotal { get; set; }
    @AuraEnabled public Decimal invoiceTax { get; set; }
    @AuraEnabled public Integer collectedCount { get; set; }
    @AuraEnabled public Decimal collectedValue { get; set; }
    @AuraEnabled public Decimal collectionRate { get; set; }
    @AuraEnabled public Integer generatedInvoiceCount { get; set; }
    @AuraEnabled public Decimal invoiceCoverageRate { get; set; }
    @AuraEnabled public Integer awaitingInvoiceCount { get; set; }
    @AuraEnabled public Integer partialFulfillmentCount { get; set; }
    @AuraEnabled public Integer overdueInvoiceCount { get; set; }
    @AuraEnabled public Integer dueSoonInvoiceCount { get; set; }
  }

  public class StatusBucket {
    @AuraEnabled public String label { get; set; }
    @AuraEnabled public Integer recordCount { get; set; }
    @AuraEnabled public Decimal totalValue { get; set; }
    @AuraEnabled public Decimal percent { get; set; }
    @AuraEnabled public String tone { get; set; }
  }

  public class CustomerItem {
    @AuraEnabled public String customerName { get; set; }
    @AuraEnabled public Integer orderCount { get; set; }
    @AuraEnabled public Decimal totalValue { get; set; }
    @AuraEnabled public Decimal averageOrderValue { get; set; }
  }

  public class RecentSalesItem {
    @AuraEnabled public Id recordId { get; set; }
    @AuraEnabled public String recordUrl { get; set; }
    @AuraEnabled public String recordType { get; set; }
    @AuraEnabled public String recordNumber { get; set; }
    @AuraEnabled public String recordName { get; set; }
    @AuraEnabled public String primaryText { get; set; }
    @AuraEnabled public String secondaryText { get; set; }
    @AuraEnabled public String status { get; set; }
    @AuraEnabled public String detailText { get; set; }
    @AuraEnabled public String amountLabel { get; set; }
    @AuraEnabled public Decimal amount { get; set; }
    @AuraEnabled public String dateLabel { get; set; }
    @AuraEnabled public Date dateValue { get; set; }
    @AuraEnabled public String flagLabel { get; set; }
    @AuraEnabled public String tone { get; set; }
  }

  public class PriorityItem {
    @AuraEnabled public String severity { get; set; }
    @AuraEnabled public String title { get; set; }
    @AuraEnabled public Integer count { get; set; }
    @AuraEnabled public String message { get; set; }
  }

  public class FilterOption {
    @AuraEnabled public String label { get; set; }
    @AuraEnabled public String value { get; set; }

    public FilterOption(String optionLabel, String optionValue) {
      label = optionLabel;
      value = optionValue;
    }
  }

  private class BucketStats {
    public Integer recordCount { get; set; }
    public Decimal totalValue { get; set; }

    private BucketStats() {
      recordCount = 0;
      totalValue = 0;
    }
  }

  private class DashboardContext {
    public String periodKey { get; set; }
    public String periodLabel { get; set; }
    public Date startDate { get; set; }
    public Date endDate { get; set; }
  }
}
