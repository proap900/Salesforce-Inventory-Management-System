public with sharing class ProcurementAutomationHandler {
    private static Boolean isProcessingPoLineAfterUpdate = false;

    public static void beforeInsertPurchaseOrders(List<Purchase_Order__c> newRecords) {
        if (newRecords == null || newRecords.isEmpty()) {
            return;
        }

        String baseTs = DateTime.now().formatGMT('yyyyMMddHHmmss');
        Integer index = 0;
        for (Purchase_Order__c po : newRecords) {
            index++;
            if (String.isBlank(po.Name)) {
                po.Name = 'PO-AUTO-' + baseTs + '-' + index;
            }
            if (po.Order_Date__c == null) {
                po.Order_Date__c = Date.today();
            }
            if (String.isBlank(po.Status__c)) {
                po.Status__c = 'Draft';
            }
        }
    }

    public static void beforeUpdatePurchaseOrders(
        List<Purchase_Order__c> newRecords,
        Map<Id, Purchase_Order__c> oldMap
    ) {
        if (newRecords == null || newRecords.isEmpty() || oldMap == null || oldMap.isEmpty()) {
            return;
        }

        Id currentUserId = UserInfo.getUserId();
        DateTime nowTs = System.now();

        for (Purchase_Order__c po : newRecords) {
            Purchase_Order__c oldPo = oldMap.get(po.Id);
            if (oldPo == null || po.Status__c == oldPo.Status__c) {
                continue;
            }

            if (!isValidPurchaseOrderTransition(oldPo.Status__c, po.Status__c)) {
                po.addError('Invalid status transition from ' + oldPo.Status__c + ' to ' + po.Status__c + '.');
                continue;
            }

            if (po.Status__c == 'Approved') {
                po.Approved_By__c = currentUserId;
                po.Approved_Date__c = nowTs;
            }

            if (po.Status__c == 'Received') {
                Decimal orderedQty = (po.Total_Ordered_Qty__c == null) ? 0 : po.Total_Ordered_Qty__c;
                Decimal receivedQty = (po.Total_Received_Qty__c == null) ? 0 : po.Total_Received_Qty__c;

                if (orderedQty <= 0 || receivedQty < orderedQty) {
                    po.addError('PO can be marked as Received only when all line quantities are fully received.');
                }
            }
        }
    }

    public static void beforeInsertPoLines(List<PO_Line__c> newRecords) {
        if (newRecords == null || newRecords.isEmpty()) {
            return;
        }

        String baseTs = DateTime.now().formatGMT('yyyyMMddHHmmss');
        Integer index = 0;
        for (PO_Line__c line : newRecords) {
            index++;
            if (String.isBlank(line.Name)) {
                line.Name = 'POL-AUTO-' + baseTs + '-' + index;
            }
            if (line.Received_Qty__c == null) {
                line.Received_Qty__c = 0;
            }
        }
    }

    public static void beforeUpdatePoLines(
        List<PO_Line__c> newRecords,
        Map<Id, PO_Line__c> oldMap
    ) {
        if (newRecords == null || newRecords.isEmpty() || oldMap == null || oldMap.isEmpty()) {
            return;
        }

        Set<Id> parentPoIds = new Set<Id>();
        Set<Id> productIds = new Set<Id>();
        for (PO_Line__c line : newRecords) {
            PO_Line__c oldLine = oldMap.get(line.Id);
            if (oldLine == null) {
                continue;
            }

            Decimal oldReceived = (oldLine.Received_Qty__c == null) ? 0 : oldLine.Received_Qty__c;
            Decimal newReceived = (line.Received_Qty__c == null) ? 0 : line.Received_Qty__c;
            if (newReceived > oldReceived) {
                if (line.Purchase_Order__c != null) {
                    parentPoIds.add(line.Purchase_Order__c);
                }
                if (line.Product__c != null) {
                    productIds.add(line.Product__c);
                }
            }
        }

        Map<Id, Purchase_Order__c> poById = new Map<Id, Purchase_Order__c>();
        if (!parentPoIds.isEmpty()) {
            poById = new Map<Id, Purchase_Order__c>([
                SELECT Id, Status__c, Warehouse__c
                FROM Purchase_Order__c
                WHERE Id IN :parentPoIds
            ]);
        }

        Set<String> inventoryKeys = new Set<String>();
        if (!productIds.isEmpty() && !parentPoIds.isEmpty()) {
            Set<Id> warehouseIds = new Set<Id>();
            for (Purchase_Order__c po : poById.values()) {
                if (po.Warehouse__c != null) {
                    warehouseIds.add(po.Warehouse__c);
                }
            }

            if (!warehouseIds.isEmpty()) {
                for (Inventory__c inv : [
                    SELECT Id, Product__c, Warehouse__c
                    FROM Inventory__c
                    WHERE Product__c IN :productIds
                        AND Warehouse__c IN :warehouseIds
                ]) {
                    inventoryKeys.add(buildInventoryKey(inv.Product__c, inv.Warehouse__c));
                }
            }
        }

        for (PO_Line__c line : newRecords) {
            PO_Line__c oldLine = oldMap.get(line.Id);
            if (oldLine == null) {
                continue;
            }

            Decimal qty = (line.Quantity__c == null) ? 0 : line.Quantity__c;
            Decimal receivedQty = (line.Received_Qty__c == null) ? 0 : line.Received_Qty__c;

            if (receivedQty < 0) {
                line.addError('Received Qty cannot be negative.');
                continue;
            }

            if (qty > 0 && receivedQty > qty) {
                line.addError('Received Qty cannot be greater than ordered Quantity.');
                continue;
            }

            Decimal oldReceived = (oldLine.Received_Qty__c == null) ? 0 : oldLine.Received_Qty__c;
            if (receivedQty < oldReceived) {
                line.addError('Received Qty cannot be reduced after receipt is posted.');
                continue;
            }

            if (receivedQty <= oldReceived) {
                continue;
            }

            Purchase_Order__c parentPo = poById.get(line.Purchase_Order__c);
            if (parentPo == null) {
                line.addError('Parent Purchase Order is required for receiving updates.');
                continue;
            }

            if (parentPo.Status__c != 'Approved' && parentPo.Status__c != 'Received') {
                line.addError('Received Qty can be increased only when the parent Purchase Order is Approved or Received.');
                continue;
            }

            if (line.Product__c == null || parentPo.Warehouse__c == null) {
                line.addError('Product and Purchase Order Warehouse are required to post stock receipt.');
                continue;
            }

            String invKey = buildInventoryKey(line.Product__c, parentPo.Warehouse__c);
            if (!inventoryKeys.contains(invKey)) {
                line.addError('No Inventory record exists for this Product in the PO warehouse. Create inventory first, then receive stock.');
            }
        }
    }

    public static void afterUpdatePoLines(
        List<PO_Line__c> newRecords,
        Map<Id, PO_Line__c> oldMap
    ) {
        if (isProcessingPoLineAfterUpdate ||
            newRecords == null ||
            newRecords.isEmpty() ||
            oldMap == null ||
            oldMap.isEmpty()) {
            return;
        }

        Set<Id> poIds = new Set<Id>();
        Set<Id> productIds = new Set<Id>();
        for (PO_Line__c line : newRecords) {
            PO_Line__c oldLine = oldMap.get(line.Id);
            if (oldLine == null) {
                continue;
            }

            Decimal oldReceived = (oldLine.Received_Qty__c == null) ? 0 : oldLine.Received_Qty__c;
            Decimal newReceived = (line.Received_Qty__c == null) ? 0 : line.Received_Qty__c;
            if (newReceived > oldReceived) {
                if (line.Purchase_Order__c != null) {
                    poIds.add(line.Purchase_Order__c);
                }
                if (line.Product__c != null) {
                    productIds.add(line.Product__c);
                }
            }
        }

        if (poIds.isEmpty() || productIds.isEmpty()) {
            return;
        }

        Map<Id, Purchase_Order__c> poById = new Map<Id, Purchase_Order__c>([
            SELECT Id, PO_Number__c, Warehouse__c
            FROM Purchase_Order__c
            WHERE Id IN :poIds
        ]);

        Set<Id> warehouseIds = new Set<Id>();
        for (Purchase_Order__c po : poById.values()) {
            if (po.Warehouse__c != null) {
                warehouseIds.add(po.Warehouse__c);
            }
        }

        if (warehouseIds.isEmpty()) {
            return;
        }

        Map<String, Inventory__c> inventoryByKey = new Map<String, Inventory__c>();
        for (Inventory__c inv : [
            SELECT Id, Product__c, Warehouse__c
            FROM Inventory__c
            WHERE Product__c IN :productIds
                AND Warehouse__c IN :warehouseIds
        ]) {
            inventoryByKey.put(buildInventoryKey(inv.Product__c, inv.Warehouse__c), inv);
        }

        List<Stock_Transaction__c> txnsToInsert = new List<Stock_Transaction__c>();
        for (PO_Line__c line : newRecords) {
            PO_Line__c oldLine = oldMap.get(line.Id);
            if (oldLine == null) {
                continue;
            }

            Decimal oldReceived = (oldLine.Received_Qty__c == null) ? 0 : oldLine.Received_Qty__c;
            Decimal newReceived = (line.Received_Qty__c == null) ? 0 : line.Received_Qty__c;
            Decimal delta = newReceived - oldReceived;
            if (delta <= 0) {
                continue;
            }

            Purchase_Order__c po = poById.get(line.Purchase_Order__c);
            if (po == null || line.Product__c == null || po.Warehouse__c == null) {
                continue;
            }

            Inventory__c inv = inventoryByKey.get(buildInventoryKey(line.Product__c, po.Warehouse__c));
            if (inv == null) {
                continue;
            }

            txnsToInsert.add(new Stock_Transaction__c(
                Name = 'PO-REC-' + String.valueOf(line.Id).right(6) + '-' + String.valueOf(DateTime.now().getTime()),
                Type__c = 'In',
                Inventory__c = inv.Id,
                Quantity__c = delta,
                Performed_By__c = UserInfo.getUserId(),
                Notes__c = 'Auto-posted from PO receipt. PO: ' +
                    (String.isBlank(po.PO_Number__c) ? String.valueOf(po.Id) : po.PO_Number__c) +
                    ', PO Line: ' + line.Name
            ));
        }

        if (txnsToInsert.isEmpty()) {
            return;
        }

        isProcessingPoLineAfterUpdate = true;
        try {
            insert txnsToInsert;
        } finally {
            isProcessingPoLineAfterUpdate = false;
        }
    }

    private static Boolean isValidPurchaseOrderTransition(String oldStatus, String newStatus) {
        if (oldStatus == newStatus || String.isBlank(newStatus)) {
            return true;
        }

        if (String.isBlank(oldStatus) || oldStatus == 'Draft') {
            return new Set<String>{'Draft', 'Submitted', 'Cancelled'}.contains(newStatus);
        }
        if (oldStatus == 'Submitted') {
            return new Set<String>{'Draft', 'Approved', 'Cancelled'}.contains(newStatus);
        }
        if (oldStatus == 'Approved') {
            return new Set<String>{'Received', 'Cancelled'}.contains(newStatus);
        }
        if (oldStatus == 'Received') {
            return new Set<String>{'Closed'}.contains(newStatus);
        }

        return false;
    }

    private static String buildInventoryKey(Id productId, Id warehouseId) {
        if (productId == null || warehouseId == null) {
            return null;
        }
        return String.valueOf(productId) + '::' + String.valueOf(warehouseId);
    }
}
