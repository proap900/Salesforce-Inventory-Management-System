/**
 * @description Service class for inventory operations including stock reservations and transactions
 */
public with sharing class InventoryService {
    
    /**
     * @description Reserves stock for order line items by updating Reserved_Qty__c
     * @param reserveQuantityByInventoryId Map of Inventory Id to quantity to reserve
     */
    public static void reserveStock(Map<Id, Decimal> reserveQuantityByInventoryId) {
        if (reserveQuantityByInventoryId == null || reserveQuantityByInventoryId.isEmpty()) {
            return;
        }

        List<Inventory__c> inventoriesToUpdate = new List<Inventory__c>();
        for (Id inventoryId : reserveQuantityByInventoryId.keySet()) {
            Decimal reserveQty = reserveQuantityByInventoryId.get(inventoryId);
            if (reserveQty > 0) {
                inventoriesToUpdate.add(new Inventory__c(
                    Id = inventoryId,
                    Reserved_Qty__c = reserveQty
                ));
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
    public static void applyStockTransactions(List<Stock_Transaction__c> newTransactions) {
        if (newTransactions == null || newTransactions.isEmpty()) {
            return;
        }

        Set<Id> inventoryIds = new Set<Id>();
        Set<Id> toInventoryIds = new Set<Id>();
        
        for (Stock_Transaction__c txn : newTransactions) {
            if (txn.Inventory__c != null) {
                inventoryIds.add(txn.Inventory__c);
            }
            // For transfer transactions, also track destination inventory
            if (txn.Dest_Warehouse__c != null && txn.Type__c == 'Transfer') {
                // Note: Transfer type transactions need additional logic to identify destination inventory
                // This would typically be handled via a lookup field To_Inventory__c if added
            }
        }

        if (inventoryIds.isEmpty()) {
            return;
        }

        // Fetch current inventory records
        Map<Id, Inventory__c> inventoriesById = new Map<Id, Inventory__c>([
            SELECT Id, Quantity__c, Reserved_Qty__c, Available_Qty__c
            FROM Inventory__c
            WHERE Id IN :inventoryIds
        ]);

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
            }

            inventoriesToUpdate.add(inv);
        }

        if (!inventoriesToUpdate.isEmpty()) {
            update inventoriesToUpdate;
        }

        // Handle Transfer destination inventory updates
        handleTransferDestinations(newTransactions);
    }

    /**
     * @description Handles inventory quantity updates for transfer destination warehouses
     * @param transferTransactions Stock transactions of type 'Transfer'
     */
    private static void handleTransferDestinations(List<Stock_Transaction__c> transferTransactions) {
        // Filter only transfer type transactions with destination warehouse
        List<Stock_Transaction__c> transfers = new List<Stock_Transaction__c>();
        Set<Id> destWarehouseIds = new Set<Id>();

        for (Stock_Transaction__c txn : transferTransactions) {
            if (txn.Type__c == 'Transfer' && txn.Dest_Warehouse__c != null) {
                transfers.add(txn);
                destWarehouseIds.add(txn.Dest_Warehouse__c);
            }
        }

        if (transfers.isEmpty()) {
            return;
        }

        // Get destination inventory records (Product + Destination Warehouse)
        Set<Id> productIds = new Set<Id>();
        for (Stock_Transaction__c txn : transfers) {
            // Query the source inventory to get product info
        }

        List<Stock_Transaction__c> sourceInventories = [
            SELECT Id, Inventory__c, Inventory__r.Product__c, Quantity__c, Dest_Warehouse__c
            FROM Stock_Transaction__c
            WHERE Type__c = 'Transfer'
                AND Dest_Warehouse__c != null
                AND Id IN :new Map<Id, Stock_Transaction__c>(transfers).keySet()
        ];

        Map<String, Inventory__c> destInventoriesByKey = new Map<String, Inventory__c>();
        Set<Id> destProductIds = new Set<Id>();
        
        for (Stock_Transaction__c txn : sourceInventories) {
            if (txn.Inventory__r.Product__c != null) {
                destProductIds.add(txn.Inventory__r.Product__c);
            }
        }

        // Find destination inventory records
        if (!destProductIds.isEmpty() && !destWarehouseIds.isEmpty()) {
            for (Inventory__c inv : [
                SELECT Id, Product__c, Warehouse__c, Quantity__c
                FROM Inventory__c
                WHERE Product__c IN :destProductIds
                    AND Warehouse__c IN :destWarehouseIds
            ]) {
                destInventoriesByKey.put(buildKey(inv.Product__c, inv.Warehouse__c), inv);
            }
        }

        // Update destination inventory quantities
        List<Inventory__c> destInventoriesToUpdate = new List<Inventory__c>();
        for (Stock_Transaction__c txn : sourceInventories) {
            String key = buildKey(txn.Inventory__r.Product__c, txn.Dest_Warehouse__c);
            if (destInventoriesByKey.containsKey(key)) {
                Inventory__c destInv = destInventoriesByKey.get(key);
                Decimal currentQty = destInv.Quantity__c == null ? 0 : destInv.Quantity__c;
                destInv.Quantity__c = currentQty + (txn.Quantity__c == null ? 0 : txn.Quantity__c);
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