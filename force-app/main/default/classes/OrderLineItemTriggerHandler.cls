/**
 * @description Reserves inventory when new order line items are created.
 */
public with sharing class OrderLineItemTriggerHandler {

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

        Map<Id, Order__c> ordersById = new Map<Id, Order__c>([
            SELECT Id, Warehouse__c
            FROM Order__c
            WHERE Id IN :orderIds
        ]);

        Set<Id> warehouseIds = new Set<Id>();
        for (Order__c orderRecord : ordersById.values()) {
            if (orderRecord.Warehouse__c != null) {
                warehouseIds.add(orderRecord.Warehouse__c);
            }
        }

        Map<String, Inventory__c> inventoryByKey = new Map<String, Inventory__c>();
        if (!productIds.isEmpty() && !warehouseIds.isEmpty()) {
            for (Inventory__c inventoryRecord : [
                SELECT Id, Product__c, Warehouse__c
                FROM Inventory__c
                WHERE Product__c IN :productIds AND Warehouse__c IN :warehouseIds
            ]) {
                inventoryByKey.put(buildInventoryKey(inventoryRecord.Product__c, inventoryRecord.Warehouse__c), inventoryRecord);
            }
        }

        Map<Id, Decimal> reserveQuantityByInventoryId = new Map<Id, Decimal>();
        List<Order_Line_Item__c> lineItemUpdates = new List<Order_Line_Item__c>();

        for (Order_Line_Item__c lineItem : newLineItems) {
            if (lineItem.Order__c == null || lineItem.Product__c == null || lineItem.Quantity__c == null || lineItem.Quantity__c <= 0) {
                continue;
            }

            Order__c orderRecord = ordersById.get(lineItem.Order__c);
            if (orderRecord == null || orderRecord.Warehouse__c == null) {
                lineItem.addError('A warehouse is required on the order before stock can be reserved.');
                continue;
            }

            Inventory__c inventoryRecord = inventoryByKey.get(buildInventoryKey(lineItem.Product__c, orderRecord.Warehouse__c));
            if (inventoryRecord == null) {
                lineItem.addError('No inventory record exists for this product in the order warehouse.');
                continue;
            }

            Decimal existingQuantity = reserveQuantityByInventoryId.containsKey(inventoryRecord.Id)
                ? reserveQuantityByInventoryId.get(inventoryRecord.Id)
                : 0;
            reserveQuantityByInventoryId.put(inventoryRecord.Id, existingQuantity + lineItem.Quantity__c);
            lineItemUpdates.add(new Order_Line_Item__c(
                Id = lineItem.Id,
                Reserved__c = true
            ));
        }

        if (!reserveQuantityByInventoryId.isEmpty()) {
            InventoryService.reserveStock(reserveQuantityByInventoryId);
        }

        if (!lineItemUpdates.isEmpty()) {
            update lineItemUpdates;
        }
    }

    private static String buildInventoryKey(Id productId, Id warehouseId) {
        return String.valueOf(productId) + ':' + String.valueOf(warehouseId);
    }
}