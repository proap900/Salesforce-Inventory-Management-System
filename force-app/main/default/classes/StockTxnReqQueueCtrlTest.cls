@isTest
private class StockTxnReqQueueCtrlTest {
  private static Warehouse__c createWarehouse() {
    Warehouse__c warehouseRecord = new Warehouse__c(
      Name = 'Queue Warehouse',
      Is_Active__c = true,
      Capacity__c = 200,
      Location__c = 'Mumbai'
    );
    insert warehouseRecord;
    return warehouseRecord;
  }

  private static Product__c createProduct() {
    Product__c productRecord = new Product__c(
      Name = 'Queue Product',
      SKU__c = 'QUE-12345678',
      Cost_Price__c = 100,
      Selling_Price__c = 130,
      Category__c = 'Finished',
      Unit_of_Measure__c = 'Each',
      Is_Active__c = true
    );
    insert productRecord;
    return productRecord;
  }

  private static Inventory__c createInventory(Id productId, Id warehouseId) {
    Inventory__c inventoryRecord = new Inventory__c(
      Product__c = productId,
      Warehouse__c = warehouseId,
      Quantity__c = 50,
      Reserved_Qty__c = 0
    );
    insert inventoryRecord;
    return inventoryRecord;
  }

  @isTest
  static void testGetQueuedRequestsReturnsAllStatuses() {
    Warehouse__c warehouseRecord = createWarehouse();
    Product__c productRecord = createProduct();
    Inventory__c inventoryRecord = createInventory(productRecord.Id, warehouseRecord.Id);

    insert new Stock_Transaction_Request__c(
      Inventory__c = inventoryRecord.Id,
      Quantity__c = 3,
      Type__c = 'Out',
      Out_Reason__c = 'Damaged',
      Approval_Status__c = 'Draft',
      Requested_Date__c = System.now().addHours(-4),
      Reference__c = 'DRAFT-1'
    );

    insert new Stock_Transaction_Request__c(
      Inventory__c = inventoryRecord.Id,
      Quantity__c = 4,
      Type__c = 'Out',
      Out_Reason__c = 'Damaged',
      Approval_Status__c = 'Submitted',
      Requested_Date__c = System.now().addHours(-3),
      Reference__c = 'SUB-1'
    );

    insert new Stock_Transaction_Request__c(
      Inventory__c = inventoryRecord.Id,
      Quantity__c = 5,
      Type__c = 'Out',
      Out_Reason__c = 'Damaged',
      Approval_Status__c = 'Approved',
      Approved_By__c = UserInfo.getUserId(),
      Approved_Date__c = System.now(),
      Manager_Remarks__c = 'Approved for dispatch',
      Requested_Date__c = System.now().addHours(-2),
      Reference__c = 'APP-1'
    );

    insert new Stock_Transaction_Request__c(
      Inventory__c = inventoryRecord.Id,
      Quantity__c = 6,
      Type__c = 'Out',
      Out_Reason__c = 'Damaged',
      Staff_Reason__c = 'Expired stock',
      Approval_Status__c = 'Rejected',
      Approved_By__c = UserInfo.getUserId(),
      Approved_Date__c = System.now(),
      Manager_Remarks__c = 'Rejected as quantity mismatch.',
      Requested_Date__c = System.now().addHours(-1),
      Reference__c = 'REJ-1'
    );

    Test.startTest();
    List<StockTransactionRequestQueueController.QueueRequestRow> rows =
      StockTransactionRequestQueueController.getQueuedRequests();
    Test.stopTest();

    System.assertEquals(4, rows.size(), 'All request statuses should be returned.');
    System.assertEquals('Rejected', rows[0].approvalStatus, 'Most recent request should appear first.');
    System.assertEquals('Approved', rows[1].approvalStatus, 'Approved request should follow in date order.');

    Set<String> statuses = new Set<String>();
    Map<String, StockTransactionRequestQueueController.QueueRequestRow> rowByReference =
      new Map<String, StockTransactionRequestQueueController.QueueRequestRow>();

    for (StockTransactionRequestQueueController.QueueRequestRow row : rows) {
      statuses.add(row.approvalStatus);
      rowByReference.put(row.reference, row);
    }

    System.assert(statuses.contains('Draft'), 'Draft records should be present.');
    System.assert(statuses.contains('Submitted'), 'Submitted records should be present.');
    System.assert(statuses.contains('Approved'), 'Approved records should be present.');
    System.assert(statuses.contains('Rejected'), 'Rejected records should be present.');

    System.assertEquals(
      'Rejected as quantity mismatch.',
      rowByReference.get('REJ-1').managerRemarks,
      'Manager remarks should be exposed in the row DTO.'
    );
    System.assertEquals(
      'Expired stock',
      rowByReference.get('REJ-1').reason,
      'Reason should prioritize staff reason when available.'
    );
    System.assertNotEquals(null, rows[0].inventoryName, 'Inventory context should be included.');
    System.assertNotEquals(null, rows[0].warehouseName, 'Warehouse context should be included.');
  }
}
