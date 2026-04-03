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

    List<Inventory__c> inventoriesToUpdate = new List<Inventory__c>();
    for (Id inventoryId : reserveQuantityByInventoryId.keySet()) {
      Decimal reserveQty = reserveQuantityByInventoryId.get(inventoryId);
      if (reserveQty > 0) {
        inventoriesToUpdate.add(
          new Inventory__c(Id = inventoryId, Reserved_Qty__c = reserveQty)
        );
      }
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

    List<Inventory__c> inventoriesToUpdate = new List<Inventory__c>();

    for (Stock_Transaction__c txn : newTransactions) {
      if (!inventoriesById.containsKey(txn.Inventory__c)) {
        continue;
      }

      Inventory__c inv = inventoriesById.get(txn.Inventory__c);
      Decimal currentQty = inv.Quantity__c == null ? 0 : inv.Quantity__c;
      Decimal txnQty = txn.Quantity__c == null ? 0 : txn.Quantity__c;

      if (txn.Type__c == 'In') {
        // Stock In: Increase quantity
        inv.Quantity__c = currentQty + txnQty;
      } else if (txn.Type__c == 'Out') {
        // Stock Out: Decrease quantity
        inv.Quantity__c = Math.max(0, currentQty - txnQty);
      } else if (txn.Type__c == 'Transfer') {
        // Transfer Out: Decrease from source inventory
        inv.Quantity__c = Math.max(0, currentQty - txnQty);

        // Transfer In: Increase destination inventory if specified
        if (txn.To_Inventory__c != null && inventoriesById.containsKey(txn.To_Inventory__c)) {
          Inventory__c destInv = inventoriesById.get(txn.To_Inventory__c);
          Decimal destCurrentQty = destInv.Quantity__c == null ? 0 : destInv.Quantity__c;
          destInv.Quantity__c = destCurrentQty + txnQty;
          inventoriesToUpdate.add(destInv);
        }
      }

      inventoriesToUpdate.add(inv);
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
    List<Inventory__c> destInventoriesToUpdate = new List<Inventory__c>();
    for (Stock_Transaction__c txn : autoMatchTransfers) {
      if (!sourceInventoriesById.containsKey(txn.Inventory__c)) {
        continue;
      }

      Inventory__c srcInv = sourceInventoriesById.get(txn.Inventory__c);
      String key = buildKey(srcInv.Product__c, txn.Dest_Warehouse__c);

      if (destInventoriesByKey.containsKey(key)) {
        Inventory__c destInv = destInventoriesByKey.get(key);
        Decimal currentQty = destInv.Quantity__c == null ? 0 : destInv.Quantity__c;
        Decimal txnQty = txn.Quantity__c == null ? 0 : txn.Quantity__c;
        destInv.Quantity__c = currentQty + txnQty;
        destInventoriesToUpdate.add(destInv);
      }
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
