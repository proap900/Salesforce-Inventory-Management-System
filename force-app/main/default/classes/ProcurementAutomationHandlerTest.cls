@isTest
private class ProcurementAutomationHandlerTest {
  @testSetup
  static void setupData() {
    Supplier__c supplier = new Supplier__c(Name = 'Test Supplier');
    insert supplier;

    Warehouse__c warehouse = new Warehouse__c(
      Name = 'Test Warehouse',
      Location__c = 'BLR'
    );
    insert warehouse;

    Product__c product = new Product__c(
      Name = 'Test Product',
      SKU__c = 'PRC-12345678',
      Category__c = 'Finished',
      Selling_Price__c = 120,
      Cost_Price__c = 80
    );
    insert product;
  }

  @isTest
  static void testBeforeInsertPurchaseOrderDefaults() {
    Supplier__c supplier = [SELECT Id FROM Supplier__c LIMIT 1];
    Warehouse__c warehouse = [SELECT Id FROM Warehouse__c LIMIT 1];

    Purchase_Order__c po = new Purchase_Order__c(
      Supplier__c = supplier.Id,
      Warehouse__c = warehouse.Id,
      Expected_Date__c = Date.today().addDays(7)
    );

    Test.startTest();
    insert po;
    Test.stopTest();

    Purchase_Order__c insertedPo = [
      SELECT Name, Order_Date__c, Status__c
      FROM Purchase_Order__c
      WHERE Id = :po.Id
    ];

    System.assert(
      String.isNotBlank(insertedPo.Name),
      'PO name should be auto-generated when blank.'
    );
    System.assertEquals(
      Date.today(),
      insertedPo.Order_Date__c,
      'Order date should default to today.'
    );
    System.assertEquals(
      'Draft',
      insertedPo.Status__c,
      'Status should default to Draft.'
    );
  }

  @isTest
  static void testSubmittedCannotMoveBackToDraft() {
    Supplier__c supplier = [SELECT Id FROM Supplier__c LIMIT 1];
    Warehouse__c warehouse = [SELECT Id FROM Warehouse__c LIMIT 1];

    Purchase_Order__c po = new Purchase_Order__c(
      Supplier__c = supplier.Id,
      Warehouse__c = warehouse.Id,
      Order_Date__c = Date.today(),
      Expected_Date__c = Date.today().addDays(5),
      Status__c = 'Draft'
    );
    insert po;

    po.Status__c = 'Submitted';
    update po;

    po.Status__c = 'Draft';

    Test.startTest();
    try {
      update po;
      System.assert(false, 'Submitted to Draft transition must be blocked.');
    } catch (DmlException e) {
      System.assert(
        e.getMessage().contains('Invalid status transition') ||
          e.getMessage().contains('Invalid status transition from Submitted to Draft'),
        'Expected forward-only status transition error.'
      );
    }
    Test.stopTest();
  }

  @isTest
  static void testCannotDeleteApprovedPurchaseOrder() {
    Supplier__c supplier = [SELECT Id FROM Supplier__c LIMIT 1];
    Warehouse__c warehouse = [SELECT Id FROM Warehouse__c LIMIT 1];

    Purchase_Order__c po = new Purchase_Order__c(
      Supplier__c = supplier.Id,
      Warehouse__c = warehouse.Id,
      Order_Date__c = Date.today(),
      Expected_Date__c = Date.today().addDays(5),
      Status__c = 'Approved'
    );
    insert po;

    Test.startTest();
    try {
      delete po;
      System.assert(false, 'Approved PO delete should be blocked.');
    } catch (DmlException e) {
      System.assert(
        e.getMessage().contains('Cannot delete Purchase Order with status'),
        'Expected delete block for approved PO.'
      );
    }
    Test.stopTest();
  }

  @isTest
  static void testApprovedPoLineLocksBusinessFields() {
    Supplier__c supplier = [SELECT Id FROM Supplier__c LIMIT 1];
    Warehouse__c warehouse = [SELECT Id FROM Warehouse__c LIMIT 1];
    Product__c product = [SELECT Id FROM Product__c LIMIT 1];

    Purchase_Order__c po = new Purchase_Order__c(
      Supplier__c = supplier.Id,
      Warehouse__c = warehouse.Id,
      Order_Date__c = Date.today(),
      Expected_Date__c = Date.today().addDays(5),
      Status__c = 'Draft'
    );
    insert po;

    PO_Line__c poLine = new PO_Line__c(
      Purchase_Order__c = po.Id,
      Product__c = product.Id,
      Quantity__c = 10,
      Unit_Price__c = 100
    );
    insert poLine;

    po.Status__c = 'Submitted';
    update po;
    po.Status__c = 'Approved';
    update po;

    poLine.Unit_Price__c = 110;

    Test.startTest();
    try {
      update poLine;
      System.assert(false, 'Editing core fields on approved PO line should be blocked.');
    } catch (DmlException e) {
      System.assert(
        e.getMessage().contains('Cannot edit PO Line Items') ||
          e.getMessage().contains('PO Line Items cannot be edited'),
        'Expected PO line lock error when parent PO is approved.'
      );
    }
    Test.stopTest();
  }

  @isTest
  static void testCancelledPurchaseOrderCannotBeDeleted() {
    Supplier__c supplier = [SELECT Id FROM Supplier__c LIMIT 1];
    Warehouse__c warehouse = [SELECT Id FROM Warehouse__c LIMIT 1];

    Purchase_Order__c po = new Purchase_Order__c(
      Supplier__c = supplier.Id,
      Warehouse__c = warehouse.Id,
      Order_Date__c = Date.today(),
      Expected_Date__c = Date.today().addDays(5),
      Status__c = 'Cancelled'
    );
    insert po;

    Test.startTest();
    try {
      delete po;
      System.assert(false, 'Cancelled PO delete should be blocked.');
    } catch (DmlException e) {
      System.assert(
        e.getMessage().contains('Cannot delete Purchase Order with status'),
        'Expected delete block for cancelled PO.'
      );
    }
    Test.stopTest();
  }

  @isTest
  static void testCancelledPoLineLocksBusinessFields() {
    Supplier__c supplier = [SELECT Id FROM Supplier__c LIMIT 1];
    Warehouse__c warehouse = [SELECT Id FROM Warehouse__c LIMIT 1];
    Product__c product = [SELECT Id FROM Product__c LIMIT 1];

    Purchase_Order__c po = new Purchase_Order__c(
      Supplier__c = supplier.Id,
      Warehouse__c = warehouse.Id,
      Order_Date__c = Date.today(),
      Expected_Date__c = Date.today().addDays(5),
      Status__c = 'Draft'
    );
    insert po;

    PO_Line__c poLine = new PO_Line__c(
      Purchase_Order__c = po.Id,
      Product__c = product.Id,
      Quantity__c = 10,
      Unit_Price__c = 100
    );
    insert poLine;

    po.Status__c = 'Cancelled';
    update po;

    poLine.Quantity__c = 12;

    Test.startTest();
    try {
      update poLine;
      System.assert(false, 'Cancelled PO line edits should be blocked.');
    } catch (DmlException e) {
      System.assert(
        e.getMessage().contains('Cannot edit PO Line Items') ||
          e.getMessage().contains('PO Line Items cannot be edited'),
        'Expected PO line lock error when parent PO is cancelled.'
      );
    }
    Test.stopTest();
  }

  @isTest
  static void testCancelledPoLineCannotBeDeleted() {
    Supplier__c supplier = [SELECT Id FROM Supplier__c LIMIT 1];
    Warehouse__c warehouse = [SELECT Id FROM Warehouse__c LIMIT 1];
    Product__c product = [SELECT Id FROM Product__c LIMIT 1];

    Purchase_Order__c po = new Purchase_Order__c(
      Supplier__c = supplier.Id,
      Warehouse__c = warehouse.Id,
      Order_Date__c = Date.today(),
      Expected_Date__c = Date.today().addDays(5),
      Status__c = 'Draft'
    );
    insert po;

    PO_Line__c poLine = new PO_Line__c(
      Purchase_Order__c = po.Id,
      Product__c = product.Id,
      Quantity__c = 10,
      Unit_Price__c = 100
    );
    insert poLine;

    po.Status__c = 'Cancelled';
    update po;

    Test.startTest();
    try {
      delete poLine;
      System.assert(false, 'Cancelled PO line delete should be blocked.');
    } catch (DmlException e) {
      System.assert(
        e.getMessage().contains('Cannot delete PO Line Item'),
        'Expected PO line delete error when parent PO is cancelled.'
      );
    }
    Test.stopTest();
  }
}
