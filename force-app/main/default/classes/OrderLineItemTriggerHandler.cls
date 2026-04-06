/**
 * @description Reserves inventory when new order line items are created.
 */
public with sharing class OrderLineItemTriggerHandler {
  public static void handleBeforeInsert(List<Order_Line_Item__c> newLineItems) {
    applyUnitPriceFromProduct(newLineItems, null);
  }

  public static void handleBeforeUpdate(
    List<Order_Line_Item__c> newLineItems,
    Map<Id, Order_Line_Item__c> oldMap
  ) {
    applyUnitPriceFromProduct(newLineItems, oldMap);
  }

  private static void applyUnitPriceFromProduct(
    List<Order_Line_Item__c> lineItems,
    Map<Id, Order_Line_Item__c> oldMap
  ) {
    if (lineItems == null || lineItems.isEmpty()) {
      return;
    }

    Set<Id> productIdsToQuery = new Set<Id>();
    for (Order_Line_Item__c lineItem : lineItems) {
      if (lineItem.Product__c == null) {
        continue;
      }

      productIdsToQuery.add(lineItem.Product__c);
    }

    if (productIdsToQuery.isEmpty()) {
      return;
    }

    Map<Id, Product__c> productsById = new Map<Id, Product__c>(
      [
        SELECT Id, Selling_Price__c
        FROM Product__c
        WHERE Id IN :productIdsToQuery
      ]
    );

    for (Order_Line_Item__c lineItem : lineItems) {
      if (lineItem.Product__c == null || !productsById.containsKey(lineItem.Product__c)) {
        continue;
      }

      if (oldMap != null) {
        Order_Line_Item__c oldLineItem = oldMap.get(lineItem.Id);
        if (
          oldLineItem != null &&
          oldLineItem.Product__c == lineItem.Product__c &&
          lineItem.Unit_Price__c == oldLineItem.Unit_Price__c
        ) {
          continue;
        }
      }

      lineItem.Unit_Price__c = productsById.get(lineItem.Product__c).Selling_Price__c;
    }
  }

  public static void handleAfterInsert(List<Order_Line_Item__c> newLineItems) {
    if (newLineItems == null || newLineItems.isEmpty()) {
      return;
    }

    Set<Id> orderIds = new Set<Id>();
    Set<Id> productIds = new Set<Id>();
    for (Order_Line_Item__c lineItem : newLineItems) {
      if (lineItem.Order__c != null) {
        orderIds.add(lineItem.Order__c);
      }
      if (lineItem.Product__c != null) {
        productIds.add(lineItem.Product__c);
      }
    }

    Map<Id, Order__c> ordersById = new Map<Id, Order__c>(
      [
        SELECT Id, Warehouse__c
        FROM Order__c
        WHERE Id IN :orderIds
      ]
    );

    Set<Id> warehouseIds = new Set<Id>();
    for (Order__c orderRecord : ordersById.values()) {
      if (orderRecord.Warehouse__c != null) {
        warehouseIds.add(orderRecord.Warehouse__c);
      }
    }

    Map<String, Inventory__c> inventoryByKey = new Map<String, Inventory__c>();
    if (!productIds.isEmpty() && !warehouseIds.isEmpty()) {
      for (Inventory__c inventoryRecord : [
        SELECT
          Id,
          Product__c,
          Warehouse__c,
          Quantity__c,
          Reserved_Qty__c,
          Available_Qty__c
        FROM Inventory__c
        WHERE Product__c IN :productIds AND Warehouse__c IN :warehouseIds
      ]) {
        inventoryByKey.put(
          buildInventoryKey(
            inventoryRecord.Product__c,
            inventoryRecord.Warehouse__c
          ),
          inventoryRecord
        );
      }
    }

    Map<Id, Decimal> reserveQuantityByInventoryId = new Map<Id, Decimal>();
    List<Order_Line_Item__c> lineItemUpdates = new List<Order_Line_Item__c>();

    for (Order_Line_Item__c lineItem : newLineItems) {
      if (lineItem.Order__c == null || lineItem.Product__c == null) {
        continue;
      }

      if (lineItem.Quantity__c == null || lineItem.Quantity__c <= 0) {
        lineItem.addError('Quantity must be greater than 0.');
        continue;
      }

      Order__c orderRecord = ordersById.get(lineItem.Order__c);
      if (orderRecord == null || orderRecord.Warehouse__c == null) {
        lineItem.addError(
          'A warehouse is required on the order before stock can be reserved.'
        );
        continue;
      }

      Inventory__c inventoryRecord = inventoryByKey.get(
        buildInventoryKey(lineItem.Product__c, orderRecord.Warehouse__c)
      );
      if (inventoryRecord == null) {
        lineItem.addError(
          'No inventory record exists for this product in the order warehouse.'
        );
        continue;
      }

      Decimal existingQuantity = reserveQuantityByInventoryId.containsKey(
          inventoryRecord.Id
        )
        ? reserveQuantityByInventoryId.get(inventoryRecord.Id)
        : 0;

      Decimal availableQty = inventoryRecord.Available_Qty__c;
      if (availableQty == null) {
        Decimal totalQty = inventoryRecord.Quantity__c == null
          ? 0
          : inventoryRecord.Quantity__c;
        Decimal reservedQty = inventoryRecord.Reserved_Qty__c == null
          ? 0
          : inventoryRecord.Reserved_Qty__c;
        availableQty = totalQty - reservedQty;
      }

      Decimal remainingAvailable = availableQty - existingQuantity;
      if (lineItem.Quantity__c > remainingAvailable) {
        lineItem.addError(
          'Insufficient stock for this product in the selected warehouse. Requested: ' +
            String.valueOf(lineItem.Quantity__c) +
            ', Available: ' +
            String.valueOf(Math.max(remainingAvailable, 0)) +
            '.'
        );
        continue;
      }

      reserveQuantityByInventoryId.put(
        inventoryRecord.Id,
        existingQuantity + lineItem.Quantity__c
      );
      lineItemUpdates.add(
        new Order_Line_Item__c(Id = lineItem.Id, Reserved__c = true)
      );
    }

    if (!reserveQuantityByInventoryId.isEmpty()) {
      InventoryService.reserveStock(reserveQuantityByInventoryId);
    }

    if (!lineItemUpdates.isEmpty()) {
      update lineItemUpdates;
    }
  }

  public static void handleAfterUpdate(
    List<Order_Line_Item__c> newLineItems,
    Map<Id, Order_Line_Item__c> oldMap
  ) {
    // Auto-fulfill is handled by the Is_Fulfilled__c formula field:
    // Formula: AND(NOT(ISBLANK(Quantity__c)), NOT(ISBLANK(Shipped_Qty__c)), Shipped_Qty__c >= Quantity__c)
    // This method is a placeholder for future after-update logic
    if (newLineItems == null || newLineItems.isEmpty()) {
      return;
    }
    // Future enhancement: Add additional after-update logic here if needed
  }

  public static void handleBeforeDelete(List<Order_Line_Item__c> oldLineItems) {
    if (oldLineItems == null || oldLineItems.isEmpty()) {
      return;
    }

    Set<Id> orderIds = new Set<Id>();
    for (Order_Line_Item__c lineItem : oldLineItems) {
      if (lineItem.Order__c != null) {
        orderIds.add(lineItem.Order__c);
      }
    }

    Map<Id, Order__c> orderById = new Map<Id, Order__c>();
    if (!orderIds.isEmpty()) {
      orderById = new Map<Id, Order__c>(
        [SELECT Id, Status__c FROM Order__c WHERE Id IN :orderIds]
      );
    }

    for (Order_Line_Item__c lineItem : oldLineItems) {
      Order__c parentOrder = orderById.get(lineItem.Order__c);
      if (parentOrder != null) {
        if (parentOrder.Status__c == 'Fulfilled' || parentOrder.Status__c == 'Cancelled') {
          lineItem.addError(
            'Cannot delete Order Line Items when the parent Order has status: ' +
              parentOrder.Status__c +
              '. Line items cannot be deleted from fulfilled or cancelled orders.'
          );
        }
      }
    }
  }

  private static String buildInventoryKey(Id productId, Id warehouseId) {
    return String.valueOf(productId) + ':' + String.valueOf(warehouseId);
  }
}
