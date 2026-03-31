/**
 * @description Test class for OrderLineItemTriggerHandler
 */
@isTest
public class OrderLineItemTriggerHandlerTest {
  @testSetup
  static void setupTestData() {
    // Create test warehouse
    Warehouse__c warehouse = new Warehouse__c(
      Name = 'Test Warehouse',
      Location__c = 'Test Location'
    );
    insert warehouse;

    // Create test product
    Product__c product = new Product__c(
      Name = 'Test Product',
      SKU__c = 'SKU001',
      Category__c = 'Electronics',
      Selling_Price__c = 100,
      Cost_Price__c = 50
    );
    insert product;

    // Create test inventory
    Inventory__c inventory = new Inventory__c(
      Product__c = product.Id,
      Warehouse__c = warehouse.Id,
      Quantity__c = 100,
      Reorder_Level__c = 20,
      Max_Level__c = 500
    );
    insert inventory;

    // Create test order
    Order__c order = new Order__c(
      Name = 'ORD-001',
      Customer_Name__c = 'Test Customer',
      Order_Date__c = System.today(),
      Status__c = 'Pending',
      Total_Amount__c = 0
    );
    insert order;
  }

  @isTest
  static void testOrderLineItemCreation() {
    Order__c order = [SELECT Id FROM Order__c LIMIT 1];
    Product__c product = [SELECT Id FROM Product__c LIMIT 1];

    Order_Line_Item__c lineItem = new Order_Line_Item__c(
      Order__c = order.Id,
      Product__c = product.Id,
      Unit_Price__c = 100,
      Quantity__c = 5,
      Shipped_Qty__c = 0
    );

    Test.startTest();
    insert lineItem;
    Test.stopTest();

    Order_Line_Item__c result = [SELECT Id FROM Order_Line_Item__c WHERE Id = :lineItem.Id];
    System.assertNotEquals(null, result);
  }

  @isTest
  static void testOrderLineItemBulkCreation() {
    Order__c order = [SELECT Id FROM Order__c LIMIT 1];
    Product__c product = [SELECT Id FROM Product__c LIMIT 1];

    List<Order_Line_Item__c> lineItems = new List<Order_Line_Item__c>();
    for (Integer i = 0; i < 5; i++) {
      lineItems.add(
        new Order_Line_Item__c(
          Order__c = order.Id,
          Product__c = product.Id,
          Unit_Price__c = 100,
          Quantity__c = 10 + i,
          Shipped_Qty__c = 0
        )
      );
    }

    Test.startTest();
    insert lineItems;
    Test.stopTest();

    List<Order_Line_Item__c> result = [SELECT Id FROM Order_Line_Item__c WHERE Order__c = :order.Id];
    System.assertEquals(5, result.size());
  }
}
