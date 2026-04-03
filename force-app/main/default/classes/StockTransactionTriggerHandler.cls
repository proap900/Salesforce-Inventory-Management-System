/**
 * @description Trigger handler entry point required by the system design.
 */
public with sharing class StockTransactionTriggerHandler {
  public static void handleBeforeInsert(
    List<Stock_Transaction__c> newTransactions
  ) {
    validateTransferTransactions(newTransactions);
  }

  public static void handleAfterInsert(
    List<Stock_Transaction__c> newTransactions
  ) {
    InventoryService.applyStockTransactions(newTransactions);
  }

  /**
   * @description Validates transfer transactions to prevent data loss
   * Ensures Transfer type transactions have either:
   * 1. To_Inventory__c explicitly selected, OR
   * 2. A matching inventory in the destination warehouse for the product
   * @param transactions List of Stock_Transaction__c records to validate
   */
  private static void validateTransferTransactions(
    List<Stock_Transaction__c> transactions
  ) {
    if (transactions == null || transactions.isEmpty()) {
      return;
    }

    // Collect transfer transactions
    List<Stock_Transaction__c> transferTxns = new List<Stock_Transaction__c>();
    Set<Id> sourceInventoryIds = new Set<Id>();
    Set<Id> destWarehouseIds = new Set<Id>();

    for (Stock_Transaction__c txn : transactions) {
      if (txn.Type__c == 'Transfer') {
        transferTxns.add(txn);
        if (txn.Inventory__c != null) {
          sourceInventoryIds.add(txn.Inventory__c);
        }
        if (txn.Dest_Warehouse__c != null) {
          destWarehouseIds.add(txn.Dest_Warehouse__c);
        }
      }
    }

    if (transferTxns.isEmpty()) {
      return;
    }

    // Fetch source inventory product information
    Map<Id, Inventory__c> sourceInventoriesById = new Map<Id, Inventory__c>(
      [
        SELECT Id, Product__c, Warehouse__c
        FROM Inventory__c
        WHERE Id IN :sourceInventoryIds
      ]
    );

    // Fetch destination inventories to validate availability
    Set<Id> productIds = new Set<Id>();
    for (Inventory__c inv : sourceInventoriesById.values()) {
      if (inv.Product__c != null) {
        productIds.add(inv.Product__c);
      }
    }

    Map<String, Inventory__c> destInventoriesByKey = new Map<String, Inventory__c>();
    if (!productIds.isEmpty() && !destWarehouseIds.isEmpty()) {
      for (Inventory__c inv : [
        SELECT Id, Product__c, Warehouse__c
        FROM Inventory__c
        WHERE Product__c IN :productIds AND Warehouse__c IN :destWarehouseIds
      ]) {
        destInventoriesByKey.put(
          buildKey(inv.Product__c, inv.Warehouse__c),
          inv
        );
      }
    }

    // Validate each transfer transaction
    for (Stock_Transaction__c txn : transferTxns) {
      // Skip validation if explicit destination inventory is provided
      if (txn.To_Inventory__c != null) {
        continue;
      }

      // Validate that destination warehouse exists or auto-match is possible
      if (txn.Dest_Warehouse__c == null) {
        txn.addError(
          'Transfer transactions must specify either a Destination Warehouse or explicitly select a Destination Inventory.'
        );
        continue;
      }

      if (!sourceInventoriesById.containsKey(txn.Inventory__c)) {
        txn.addError(
          'Source inventory not found. Please ensure the source inventory is valid.'
        );
        continue;
      }

      Inventory__c sourceInv = sourceInventoriesById.get(txn.Inventory__c);
      if (sourceInv.Product__c == null) {
        txn.addError(
          'Source inventory must have a Product assigned.'
        );
        continue;
      }

      // Check if destination inventory exists for the product in destination warehouse
      String destKey = buildKey(sourceInv.Product__c, txn.Dest_Warehouse__c);
      if (!destInventoriesByKey.containsKey(destKey)) {
        txn.addError(
          'No inventory found for Product: ' +
          sourceInv.Product__c +
          ' in the destination warehouse. ' +
          'Please create the inventory record in the destination warehouse first, ' +
          'or explicitly select a Destination Inventory.'
        );
      }
    }
  }

  /**
   * @description Builds a composite key from Product and Warehouse IDs
   */
  private static String buildKey(Id productId, Id warehouseId) {
    return String.valueOf(productId) + '#' + String.valueOf(warehouseId);
  }
}

