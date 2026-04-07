@isTest
private class StockTxnDecisionCtrlTest {
  private static User createSystemAdminUser() {
    Profile adminProfile = [
      SELECT Id
      FROM Profile
      WHERE Name = 'System Administrator'
      LIMIT 1
    ];

    String uniqueValue = String.valueOf(System.currentTimeMillis());
    User adminUser = new User(
      FirstName = 'Decision',
      LastName = 'Manager',
      Alias = 'dman',
      Email = 'decision.manager.' + uniqueValue + '@example.com',
      Username = 'decision.manager.' + uniqueValue + '@example.com',
      ProfileId = adminProfile.Id,
      TimeZoneSidKey = 'Asia/Kolkata',
      LocaleSidKey = 'en_US',
      EmailEncodingKey = 'UTF-8',
      LanguageLocaleKey = 'en_US'
    );
    insert adminUser;
    return adminUser;
  }

  private static Inventory__c createInventory() {
    Warehouse__c warehouseRecord = new Warehouse__c(
      Name = 'Decision Warehouse',
      Is_Active__c = true,
      Capacity__c = 500,
      Location__c = 'Pune'
    );
    insert warehouseRecord;

    Product__c productRecord = new Product__c(
      Name = 'Decision Product',
      SKU__c = 'DEC-12345678',
      Cost_Price__c = 90,
      Selling_Price__c = 120,
      Category__c = 'Finished',
      Unit_of_Measure__c = 'Each',
      Is_Active__c = true
    );
    insert productRecord;

    Inventory__c inventoryRecord = new Inventory__c(
      Product__c = productRecord.Id,
      Warehouse__c = warehouseRecord.Id,
      Quantity__c = 100,
      Reserved_Qty__c = 0
    );
    insert inventoryRecord;

    return inventoryRecord;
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

  @isTest
  static void testGetDecisionRequestsReturnsSubmittedOnly() {
    Inventory__c inventoryRecord = createInventory();

    insert new Stock_Transaction_Request__c(
      Inventory__c = inventoryRecord.Id,
      Quantity__c = 5,
      Type__c = 'Out',
      Out_Reason__c = 'Damaged',
      Approval_Status__c = 'Submitted',
      Staff_Reason__c = 'Damaged carton',
      Requested_Date__c = System.now().addHours(-2),
      Reference__c = 'SUB-DEC-1'
    );

    insert new Stock_Transaction_Request__c(
      Inventory__c = inventoryRecord.Id,
      Quantity__c = 4,
      Type__c = 'Out',
      Out_Reason__c = 'Damaged',
      Approval_Status__c = 'Approved',
      Approved_By__c = UserInfo.getUserId(),
      Approved_Date__c = System.now(),
      Manager_Remarks__c = 'Already approved',
      Requested_Date__c = System.now().addHours(-1),
      Reference__c = 'APP-DEC-1'
    );

    Test.startTest();
    List<StockTransactionDecisionController.DecisionRequestRow> rows =
      StockTransactionDecisionController.getDecisionRequests();
    Test.stopTest();

    System.assertEquals(1, rows.size(), 'Only submitted requests should be available for decision.');
    System.assertEquals('Submitted', rows[0].approvalStatus, 'Returned row should remain submitted.');
    System.assertEquals('Damaged carton', rows[0].reason, 'Reason should include staff reason value.');
  }

  @isTest
  static void testApplyDecisionApprovesSubmittedRequest() {
    User adminUser = createSystemAdminUser();

    System.runAs(adminUser) {
      Inventory__c inventoryRecord = createInventory();

      Stock_Transaction_Request__c submittedRequest = new Stock_Transaction_Request__c(
        Inventory__c = inventoryRecord.Id,
        Quantity__c = 3,
        Type__c = 'Out',
        Out_Reason__c = 'Damaged',
        Approval_Status__c = 'Submitted',
        Requested_Date__c = System.now(),
        Reference__c = 'SUB-APP-1'
      );
      insert submittedRequest;

      Test.startTest();
      Id updatedId = StockTransactionDecisionController.applyDecision(
        submittedRequest.Id,
        'Approved',
        'Approved after verification.'
      );
      Test.stopTest();

      Stock_Transaction_Request__c refreshedRequest = [
        SELECT Approval_Status__c, Approved_By__c, Approved_Date__c, Manager_Remarks__c, Stock_Transaction__c
        FROM Stock_Transaction_Request__c
        WHERE Id = :updatedId
        LIMIT 1
      ];

      System.assertEquals('Approved', refreshedRequest.Approval_Status__c);
      System.assertNotEquals(null, refreshedRequest.Approved_By__c, 'Approved by should be auto-populated.');
      System.assertNotEquals(null, refreshedRequest.Approved_Date__c, 'Approved date should be auto-populated.');
      System.assertEquals('Approved after verification.', refreshedRequest.Manager_Remarks__c);
      System.assertNotEquals(null, refreshedRequest.Stock_Transaction__c, 'Approval should create stock transaction.');
    }
  }

  @isTest
  static void testApplyDecisionRejectsSubmittedRequest() {
    User adminUser = createSystemAdminUser();

    System.runAs(adminUser) {
      Inventory__c inventoryRecord = createInventory();

      Stock_Transaction_Request__c submittedRequest = new Stock_Transaction_Request__c(
        Inventory__c = inventoryRecord.Id,
        Quantity__c = 2,
        Type__c = 'Out',
        Out_Reason__c = 'Damaged',
        Approval_Status__c = 'Submitted',
        Requested_Date__c = System.now(),
        Reference__c = 'SUB-REJ-1'
      );
      insert submittedRequest;

      Test.startTest();
      StockTransactionDecisionController.applyDecision(
        submittedRequest.Id,
        'Rejected',
        'Rejected due to missing evidence.'
      );
      Test.stopTest();

      Stock_Transaction_Request__c refreshedRequest = [
        SELECT Approval_Status__c, Manager_Remarks__c, Stock_Transaction__c
        FROM Stock_Transaction_Request__c
        WHERE Id = :submittedRequest.Id
        LIMIT 1
      ];

      System.assertEquals('Rejected', refreshedRequest.Approval_Status__c);
      System.assertEquals('Rejected due to missing evidence.', refreshedRequest.Manager_Remarks__c);
      System.assertEquals(null, refreshedRequest.Stock_Transaction__c, 'Rejected request should not create transaction.');
    }
  }

  @isTest
  static void testCanCurrentUserDecideForAdmin() {
    User adminUser = createSystemAdminUser();

    System.runAs(adminUser) {
      Test.startTest();
      Boolean canDecide = StockTransactionDecisionController.canCurrentUserDecide();
      Test.stopTest();

      System.assertEquals(true, canDecide, 'System Administrator should be able to decide requests.');
    }
  }

  @isTest
  static void testApplyDecisionRejectsInvalidDecisionValue() {
    User adminUser = createSystemAdminUser();

    System.runAs(adminUser) {
      Inventory__c inventoryRecord = createInventory();
      Stock_Transaction_Request__c submittedRequest = new Stock_Transaction_Request__c(
        Inventory__c = inventoryRecord.Id,
        Quantity__c = 3,
        Type__c = 'Out',
        Out_Reason__c = 'Damaged',
        Approval_Status__c = 'Submitted',
        Requested_Date__c = System.now(),
        Reference__c = 'SUB-INV-1'
      );
      insert submittedRequest;

      Boolean hasException = false;
      try {
        StockTransactionDecisionController.applyDecision(
          submittedRequest.Id,
          'InvalidDecision',
          'Any remarks'
        );
      } catch (Exception ex) {
        hasException = true;
      }

      System.assertEquals(true, hasException, 'Invalid decision value should fail.');
    }
  }

  @isTest
  static void testApplyDecisionRequiresRemarks() {
    User adminUser = createSystemAdminUser();

    System.runAs(adminUser) {
      Inventory__c inventoryRecord = createInventory();
      Stock_Transaction_Request__c submittedRequest = new Stock_Transaction_Request__c(
        Inventory__c = inventoryRecord.Id,
        Quantity__c = 3,
        Type__c = 'Out',
        Out_Reason__c = 'Damaged',
        Approval_Status__c = 'Submitted',
        Requested_Date__c = System.now(),
        Reference__c = 'SUB-RMK-1'
      );
      insert submittedRequest;

      Boolean hasException = false;
      try {
        StockTransactionDecisionController.applyDecision(
          submittedRequest.Id,
          'Approved',
          '   '
        );
      } catch (Exception ex) {
        hasException = true;
      }

      System.assertEquals(true, hasException, 'Blank manager remarks should fail.');
    }
  }

  @isTest
  static void testApplyDecisionFailsForNonSubmittedRequest() {
    User adminUser = createSystemAdminUser();

    System.runAs(adminUser) {
      Inventory__c inventoryRecord = createInventory();
      Stock_Transaction_Request__c draftRequest = new Stock_Transaction_Request__c(
        Inventory__c = inventoryRecord.Id,
        Quantity__c = 2,
        Type__c = 'Out',
        Out_Reason__c = 'Damaged',
        Approval_Status__c = 'Draft',
        Requested_Date__c = System.now(),
        Reference__c = 'DRF-APP-1'
      );
      insert draftRequest;

      Boolean hasException = false;
      try {
        StockTransactionDecisionController.applyDecision(
          draftRequest.Id,
          'Approved',
          'Trying to approve draft.'
        );
      } catch (Exception ex) {
        hasException = true;
      }

      System.assertEquals(true, hasException, 'Only submitted requests should be approved.');
    }
  }

  @isTest
  static void testApplyDecisionTransferWithoutDestinationInventoryFails() {
    User adminUser = createSystemAdminUser();

    System.runAs(adminUser) {
      Inventory__c sourceInventory = createInventory();
      Warehouse__c destinationWarehouse = createWarehouse('Decision Dest Without Inventory');

      Stock_Transaction_Request__c transferRequest = new Stock_Transaction_Request__c(
        Inventory__c = sourceInventory.Id,
        Quantity__c = 2,
        Type__c = 'Transfer',
        Dest_Warehouse__c = destinationWarehouse.Id,
        Approval_Status__c = 'Submitted',
        Requested_Date__c = System.now(),
        Reference__c = 'TRF-NOINV-1'
      );
      insert transferRequest;

      Boolean hasException = false;
      try {
        StockTransactionDecisionController.applyDecision(
          transferRequest.Id,
          'Approved',
          'Approve transfer without destination inventory.'
        );
      } catch (Exception ex) {
        hasException = true;
      }

      System.assertEquals(
        true,
        hasException,
        'Transfer approval should fail when destination inventory does not exist.'
      );
    }
  }

}
