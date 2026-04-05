/**
 * @description Service class for inventory operations including stock reservations and transactions
 */
public with sharing class InventoryService {
  /**
   * @description Reserves stock for order line items by updating Reserved_Qty__c
   * @param reserveQuantityByInventoryId Map of Inventory Id to quantity to reserve
   */
  public static void reserveStock(
    Map<Id, Decimal> reserveQuantityByInventoryId
  ) {
    if (
      reserveQuantityByInventoryId == null ||
      reserveQuantityByInventoryId.isEmpty()
    ) {
      return;
    }

    Map<Id, Decimal> positiveReserveDeltasById = new Map<Id, Decimal>();
    for (Id inventoryId : reserveQuantityByInventoryId.keySet()) {
      Decimal reserveQty = reserveQuantityByInventoryId.get(inventoryId);
      if (inventoryId != null && reserveQty != null && reserveQty > 0) {
        positiveReserveDeltasById.put(inventoryId, reserveQty);
      }
    }

    if (positiveReserveDeltasById.isEmpty()) {
      return;
    }

    List<Inventory__c> existingInventories = [
      SELECT Id, Quantity__c, Reserved_Qty__c
      FROM Inventory__c
      WHERE Id IN :positiveReserveDeltasById.keySet()
      FOR UPDATE
    ];

    List<Inventory__c> inventoriesToUpdate = new List<Inventory__c>();
    for (Inventory__c existingInventory : existingInventories) {
      Decimal currentReserved =
        existingInventory.Reserved_Qty__c == null
          ? 0
          : existingInventory.Reserved_Qty__c;
      Decimal currentQuantity =
        existingInventory.Quantity__c == null ? 0 : existingInventory.Quantity__c;
      Decimal reserveDelta = positiveReserveDeltasById.get(existingInventory.Id);
      Decimal newReserved = currentReserved + reserveDelta;

      // Enforce invariant: reserved quantity cannot exceed total quantity.
      newReserved = Math.min(newReserved, currentQuantity);

      inventoriesToUpdate.add(
        new Inventory__c(Id = existingInventory.Id, Reserved_Qty__c = newReserved)
      );
    }

    if (!inventoriesToUpdate.isEmpty()) {
      update inventoriesToUpdate;
    }
  }

  /**
   * @description Applies stock transactions to update inventory quantities
   * Handles In, Out, and Transfer transaction types
   * @param newTransactions List of Stock_Transaction__c records to process
   */
  public static void applyStockTransactions(
    List<Stock_Transaction__c> newTransactions
  ) {
    if (newTransactions == null || newTransactions.isEmpty()) {
      return;
    }

    Set<Id> inventoryIds = new Set<Id>();
    Set<Id> toInventoryIds = new Set<Id>();

    for (Stock_Transaction__c txn : newTransactions) {
      if (txn.Inventory__c != null) {
        inventoryIds.add(txn.Inventory__c);
      }
      // For transfer transactions, track destination inventory if provided
      if (txn.Type__c == 'Transfer' && txn.To_Inventory__c != null) {
        toInventoryIds.add(txn.To_Inventory__c);
      }
    }

    // Fetch all inventory records (both source and destination)
    Set<Id> allInventoryIds = new Set<Id>(inventoryIds);
    allInventoryIds.addAll(toInventoryIds);

    if (allInventoryIds.isEmpty()) {
      return;
    }

    Map<Id, Inventory__c> inventoriesById = new Map<Id, Inventory__c>(
      [
        SELECT Id, Quantity__c, Reserved_Qty__c, Available_Qty__c
        FROM Inventory__c
        WHERE Id IN :allInventoryIds
      ]
    );

    Map<Id, Decimal> workingQuantityByInventoryId = new Map<Id, Decimal>();
    Set<Id> touchedInventoryIds = new Set<Id>();
    for (Inventory__c inventoryRow : inventoriesById.values()) {
      workingQuantityByInventoryId.put(
        inventoryRow.Id,
        inventoryRow.Quantity__c == null ? 0 : inventoryRow.Quantity__c
      );
    }

    for (Stock_Transaction__c txn : newTransactions) {
      if (!inventoriesById.containsKey(txn.Inventory__c)) {
        continue;
      }

      Decimal currentQty = workingQuantityByInventoryId.get(txn.Inventory__c);
      Decimal txnQty = txn.Quantity__c == null ? 0 : txn.Quantity__c;

      if (txn.Type__c == 'In') {
        // Stock In: Increase quantity
        currentQty = currentQty + txnQty;
      } else if (txn.Type__c == 'Out') {
        // Stock Out: Decrease quantity
        currentQty = Math.max(0, currentQty - txnQty);
      } else if (txn.Type__c == 'Transfer') {
        // Transfer Out: Decrease from source inventory
        currentQty = Math.max(0, currentQty - txnQty);

        // Transfer In: Increase destination inventory if specified
        if (
          txn.To_Inventory__c != null &&
          workingQuantityByInventoryId.containsKey(txn.To_Inventory__c)
        ) {
          Decimal destCurrentQty = workingQuantityByInventoryId.get(
            txn.To_Inventory__c
          );
          workingQuantityByInventoryId.put(
            txn.To_Inventory__c,
            destCurrentQty + txnQty
          );
          touchedInventoryIds.add(txn.To_Inventory__c);
        }
      }

      workingQuantityByInventoryId.put(txn.Inventory__c, currentQty);
      touchedInventoryIds.add(txn.Inventory__c);
    }

    List<Inventory__c> inventoriesToUpdate = new List<Inventory__c>();
    for (Id inventoryId : touchedInventoryIds) {
      inventoriesToUpdate.add(
        new Inventory__c(
          Id = inventoryId,
          Quantity__c = workingQuantityByInventoryId.get(inventoryId)
        )
      );
    }

    if (!inventoriesToUpdate.isEmpty()) {
      update inventoriesToUpdate;
    }

    // Handle Transfer destination inventory auto-matching (if no explicit To_Inventory__c)
    handleTransferDestinations(newTransactions);
  }

  /**
   * @description Handles inventory quantity updates for transfer destination warehouses
   * Automatically matches destination inventory by Product + Destination Warehouse (fallback for transfers without explicit To_Inventory__c)
   * @param transferTransactions Stock transactions to process
   */
  private static void handleTransferDestinations(
    List<Stock_Transaction__c> transferTransactions
  ) {
    // Filter only transfer type transactions without explicit To_Inventory__c
    // that have a destination warehouse
    List<Stock_Transaction__c> autoMatchTransfers = new List<Stock_Transaction__c>();
    Set<Id> sourceInventoryIds = new Set<Id>();

    for (Stock_Transaction__c txn : transferTransactions) {
      if (txn.Type__c == 'Transfer' &&
          txn.Dest_Warehouse__c != null &&
          txn.To_Inventory__c == null &&
          txn.Inventory__c != null) {
        autoMatchTransfers.add(txn);
        sourceInventoryIds.add(txn.Inventory__c);
      }
    }

    if (autoMatchTransfers.isEmpty()) {
      return;
    }

    // Fetch source inventory records to get product information
    Map<Id, Inventory__c> sourceInventoriesById = new Map<Id, Inventory__c>(
      [
        SELECT Id, Product__c, Warehouse__c
        FROM Inventory__c
        WHERE Id IN :sourceInventoryIds
      ]
    );

    // Build queries for destination inventories
    Set<Id> destProductIds = new Set<Id>();
    Set<Id> destWarehouseIds = new Set<Id>();

    for (Stock_Transaction__c txn : autoMatchTransfers) {
      if (sourceInventoriesById.containsKey(txn.Inventory__c)) {
        Inventory__c srcInv = sourceInventoriesById.get(txn.Inventory__c);
        if (srcInv.Product__c != null) {
          destProductIds.add(srcInv.Product__c);
        }
      }
      if (txn.Dest_Warehouse__c != null) {
        destWarehouseIds.add(txn.Dest_Warehouse__c);
      }
    }

    if (destProductIds.isEmpty() || destWarehouseIds.isEmpty()) {
      return;
    }

    // Fetch destination inventory records
    Map<String, Inventory__c> destInventoriesByKey = new Map<String, Inventory__c>();
    for (Inventory__c inv : [
      SELECT Id, Product__c, Warehouse__c, Quantity__c
      FROM Inventory__c
      WHERE Product__c IN :destProductIds AND Warehouse__c IN :destWarehouseIds
    ]) {
      destInventoriesByKey.put(
        buildKey(inv.Product__c, inv.Warehouse__c),
        inv
      );
    }

    // Update destination inventory quantities
    Map<Id, Decimal> destQtyDeltaByInventoryId = new Map<Id, Decimal>();
    for (Stock_Transaction__c txn : autoMatchTransfers) {
      if (!sourceInventoriesById.containsKey(txn.Inventory__c)) {
        continue;
      }

      Inventory__c srcInv = sourceInventoriesById.get(txn.Inventory__c);
      String key = buildKey(srcInv.Product__c, txn.Dest_Warehouse__c);

      if (destInventoriesByKey.containsKey(key)) {
        Inventory__c destInv = destInventoriesByKey.get(key);
        Decimal txnQty = txn.Quantity__c == null ? 0 : txn.Quantity__c;
        Decimal existingDelta = destQtyDeltaByInventoryId.containsKey(destInv.Id)
          ? destQtyDeltaByInventoryId.get(destInv.Id)
          : 0;
        destQtyDeltaByInventoryId.put(destInv.Id, existingDelta + txnQty);
      }
    }

    List<Inventory__c> destInventoriesToUpdate = new List<Inventory__c>();
    for (Inventory__c destInventory : destInventoriesByKey.values()) {
      if (!destQtyDeltaByInventoryId.containsKey(destInventory.Id)) {
        continue;
      }

      Decimal currentQty =
        destInventory.Quantity__c == null ? 0 : destInventory.Quantity__c;
      destInventoriesToUpdate.add(
        new Inventory__c(
          Id = destInventory.Id,
          Quantity__c = currentQty + destQtyDeltaByInventoryId.get(destInventory.Id)
        )
      );
    }

    if (!destInventoriesToUpdate.isEmpty()) {
      update destInventoriesToUpdate;
    }
  }

  /**
   * @description Builds a composite key from Product and Warehouse IDs
   */
  private static String buildKey(Id productId, Id warehouseId) {
    return String.valueOf(productId) + '#' + String.valueOf(warehouseId);
  }
}
