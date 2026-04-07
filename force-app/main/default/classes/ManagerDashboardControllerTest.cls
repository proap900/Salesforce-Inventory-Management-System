@isTest
private class ManagerDashboardControllerTest {
  private static String skuSuffix() {
    return String.valueOf(DateTime.now().getTime()).right(8);
  }

  private static Warehouse__c createWarehouse(String nameValue) {
    Warehouse__c warehouseRecord = new Warehouse__c(
      Name = nameValue,
      Is_Active__c = true,
      Capacity__c = 500,
      Location__c = 'Pune'
    );
    insert warehouseRecord;
    return warehouseRecord;
  }

  private static Product__c createProduct(String nameValue, String skuPrefix) {
    Product__c productRecord = new Product__c(
      Name = nameValue,
      SKU__c = skuPrefix + '-' + skuSuffix(),
      Cost_Price__c = 100,
      Selling_Price__c = 140,
      Category__c = 'Finished',
      Unit_of_Measure__c = 'Each',
      Is_Active__c = true
    );
    insert productRecord;
    return productRecord;
  }

  private static Inventory__c createInventory(
    Id productId,
    Id warehouseId,
    Integer quantityValue,
    Integer reservedQtyValue,
    Integer reorderLevelValue,
    Integer maxLevelValue
  ) {
    Inventory__c inventoryRecord = new Inventory__c(
      Product__c = productId,
      Warehouse__c = warehouseId,
      Quantity__c = quantityValue,
      Reserved_Qty__c = reservedQtyValue,
      Reorder_Level__c = reorderLevelValue,
      Max_Level__c = maxLevelValue,
      Last_Count_Date__c = Date.today()
    );
    insert inventoryRecord;
    return inventoryRecord;
  }

  private static Stock_Transaction_Request__c createRequest(
    Id inventoryId,
    String typeValue,
    String approvalStatusValue,
    String referenceValue,
    Integer quantityValue,
    Integer daysAgoValue,
    String outReasonValue,
    Id destinationWarehouseId,
    String managerRemarksValue
  ) {
    Stock_Transaction_Request__c requestRecord = new Stock_Transaction_Request__c(
      Inventory__c = inventoryId,
      Type__c = typeValue,
      Approval_Status__c = approvalStatusValue,
      Reference__c = referenceValue,
      Quantity__c = quantityValue,
      Requested_Date__c = System.now().addDays(-daysAgoValue)
    );

    if (outReasonValue != null) {
      requestRecord.Out_Reason__c = outReasonValue;
    }

    if (destinationWarehouseId != null) {
      requestRecord.Dest_Warehouse__c = destinationWarehouseId;
    }

    if (approvalStatusValue == 'Approved' || approvalStatusValue == 'Rejected') {
      requestRecord.Approved_By__c = UserInfo.getUserId();
      requestRecord.Approved_Date__c = System.now();
      requestRecord.Manager_Remarks__c = managerRemarksValue;
    }

    insert requestRecord;
    return requestRecord;
  }

  private static Stock_Transaction__c createTransaction(
    String nameValue,
    Id inventoryId,
    Integer quantityValue,
    String notesValue
  ) {
    Stock_Transaction__c transactionRecord = new Stock_Transaction__c(
      Name = nameValue,
      Inventory__c = inventoryId,
      Quantity__c = quantityValue,
      Type__c = 'Adjustment',
      Transaction_Date__c = System.now(),
      Performed_By__c = UserInfo.getUserId(),
      Notes__c = notesValue
    );
    insert transactionRecord;
    return transactionRecord;
  }

  @isTest
  static void testGetDashboardDataCalculatesSummaryAndCollections() {
    Warehouse__c warehouseOne = createWarehouse('Dashboard Warehouse 1');
    Warehouse__c warehouseTwo = createWarehouse('Dashboard Warehouse 2');

    Product__c productOne = createProduct('Dashboard Product 1', 'DUP');
    Product__c productTwo = createProduct('Dashboard Product 2', 'DWO');
    Product__c productThree = createProduct('Dashboard Product 3', 'DTH');

    Inventory__c lowInventory = createInventory(productOne.Id, warehouseOne.Id, 10, 0, 20, 100);
    Inventory__c overInventory = createInventory(productTwo.Id, warehouseOne.Id, 120, 0, 80, 100);
    Inventory__c healthyInventory = createInventory(productThree.Id, warehouseTwo.Id, 80, 0, 20, 100);

    createRequest(lowInventory.Id, 'Out', 'Submitted', 'REQ-OLD-1', 3, 4, 'Damaged', null, null);
    createRequest(healthyInventory.Id, 'Transfer', 'Submitted', 'REQ-TRF-1', 4, 1, null, warehouseOne.Id, null);
    createRequest(healthyInventory.Id, 'Out', 'Approved', 'REQ-APP-1', 2, 0, 'Damaged', null, 'Approved in review.');
    createRequest(healthyInventory.Id, 'Out', 'Rejected', 'REQ-REJ-1', 1, 0, 'Damaged', null, 'Rejected by manager.');

    createTransaction('ADJ-001', healthyInventory.Id, 2, 'Opening adjustment');
    createTransaction('ADJ-002', healthyInventory.Id, 2, 'Count correction');

    Test.startTest();
    ManagerDashboardController.DashboardData dashboardData = ManagerDashboardController.getDashboardData();
    Test.stopTest();

    System.assertEquals(3, dashboardData.summary.inventoryCount, 'Inventory count should reflect all records.');
    System.assertEquals(2, dashboardData.summary.warehouseCount, 'Active warehouse count should reflect both warehouses.');
    System.assertEquals(Decimal.valueOf(210), dashboardData.summary.totalOnHandQty, 'Total on hand should add all inventory quantities.');
    System.assertEquals(Decimal.valueOf(210), dashboardData.summary.totalAvailableQty, 'Available quantity should match zero-reserved data.');
    System.assertEquals(Decimal.valueOf(0), dashboardData.summary.totalReservedQty, 'Reserved quantity should be zero for seeded data.');
    System.assertEquals(1, dashboardData.summary.lowStockCount, 'Low stock count should capture reorder breach.');
    System.assertEquals(1, dashboardData.summary.overStockCount, 'Overstock count should capture max breach.');
    System.assertEquals(2, dashboardData.summary.pendingRequestCount, 'Two requests should be pending for manager review.');
    System.assertEquals(1, dashboardData.summary.transferBacklogCount, 'One transfer should be waiting on destination inventory.');
    System.assertEquals(1, dashboardData.summary.staleRequestCount, 'One request should be stale.');
    System.assertEquals(1, dashboardData.summary.approvedTodayCount, 'Approved today should be counted.');
    System.assertEquals(1, dashboardData.summary.rejectedTodayCount, 'Rejected today should be counted.');
    System.assertEquals(2, dashboardData.summary.decisionTodayCount, 'Decision total should be the sum of approved and rejected today.');
    System.assertEquals(Decimal.valueOf(70), dashboardData.summary.utilizationPercent.setScale(0), 'Utilization should be 70 percent.');

    System.assertEquals(4, dashboardData.alerts.size(), 'All alert categories should be surfaced.');
    System.assertEquals(1, dashboardData.lowStockItems.size(), 'One low-stock item should be returned.');
    System.assertEquals(2, dashboardData.pendingRequests.size(), 'Two pending requests should be returned.');
    System.assertEquals(2, dashboardData.recentTransactions.size(), 'Two recent transactions should be returned.');
    System.assertNotEquals(null, dashboardData.refreshedAt, 'Refreshed timestamp should be populated.');

    Integer oldRequestWaitingHours = 0;
    for (ManagerDashboardController.PendingRequestItem pendingRequest : dashboardData.pendingRequests) {
      if (pendingRequest.reference == 'REQ-OLD-1') {
        oldRequestWaitingHours = pendingRequest.waitingHours;
        break;
      }
    }

    System.assert(oldRequestWaitingHours >= 96, 'Old pending request should have a waiting-hour value.');
  }

  @isTest
  static void testGetDashboardDataHandlesEmptyOrgState() {
    Test.startTest();
    ManagerDashboardController.DashboardData dashboardData = ManagerDashboardController.getDashboardData();
    Test.stopTest();

    System.assertEquals(0, dashboardData.summary.inventoryCount, 'Empty org should have zero inventory count.');
    System.assertEquals(0, dashboardData.summary.lowStockCount, 'Empty org should have zero low stock count.');
    System.assertEquals(0, dashboardData.summary.pendingRequestCount, 'Empty org should have zero pending requests.');
    System.assertEquals(0, dashboardData.summary.decisionTodayCount, 'Empty org should have zero decisions today.');
    System.assertEquals(0, dashboardData.alerts.size(), 'Empty org should have no alerts.');
    System.assertEquals(0, dashboardData.lowStockItems.size(), 'Empty org should have no low-stock rows.');
    System.assertEquals(0, dashboardData.pendingRequests.size(), 'Empty org should have no request rows.');
    System.assertEquals(0, dashboardData.recentTransactions.size(), 'Empty org should have no recent transactions.');
  }
}
