public with sharing class ProcurementAutomationHandler {
  private static Boolean isProcessingPoLineAfterUpdate = false;
  private static final Decimal TARGET_GROSS_MARGIN = 0.30;

  public static void beforeInsertPurchaseOrders(
    List<Purchase_Order__c> newRecords
  ) {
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
    if (
      newRecords == null ||
      newRecords.isEmpty() ||
      oldMap == null ||
      oldMap.isEmpty()
    ) {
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
        po.addError(
          'Invalid status transition from ' +
            oldPo.Status__c +
            ' to ' +
            po.Status__c +
            '.'
        );
        continue;
      }

      if (po.Status__c == 'Approved') {
        po.Approved_By__c = currentUserId;
        po.Approved_Date__c = nowTs;
      }

      if (po.Status__c == 'Received') {
        Decimal orderedQty = (po.Total_Ordered_Qty__c == null)
          ? 0
          : po.Total_Ordered_Qty__c;
        Decimal receivedQty = (po.Total_Received_Qty__c == null)
          ? 0
          : po.Total_Received_Qty__c;

        if (orderedQty <= 0 || receivedQty < orderedQty) {
          po.addError(
            'PO can be marked as Received only when all line quantities are fully received.'
          );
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
    if (
      newRecords == null ||
      newRecords.isEmpty() ||
      oldMap == null ||
      oldMap.isEmpty()
    ) {
      return;
    }

    // Check if any non-Received_Qty fields are being changed when parent PO is approved/received
    Set<Id> poIds = new Set<Id>();
    for (PO_Line__c line : newRecords) {
      if (line.Purchase_Order__c != null) {
        poIds.add(line.Purchase_Order__c);
      }
    }

    Map<Id, Purchase_Order__c> poById = new Map<Id, Purchase_Order__c>();
    if (!poIds.isEmpty()) {
      poById = new Map<Id, Purchase_Order__c>(
        [SELECT Id, Status__c FROM Purchase_Order__c WHERE Id IN :poIds]
      );
    }

    for (PO_Line__c line : newRecords) {
      PO_Line__c oldLine = oldMap.get(line.Id);
      if (oldLine == null) {
        continue;
      }

      Purchase_Order__c parentPo = poById.get(line.Purchase_Order__c);
      if (parentPo == null && line.Purchase_Order__c != null) {
        List<Purchase_Order__c> poRows = [
          SELECT Id, Status__c
          FROM Purchase_Order__c
          WHERE Id = :line.Purchase_Order__c
          LIMIT 1
        ];
        if (!poRows.isEmpty()) {
          parentPo = poRows[0];
        }
      }

      if (parentPo != null) {
        if (
          parentPo.Status__c == 'Approved' ||
          parentPo.Status__c == 'Received' ||
          parentPo.Status__c == 'Closed'
        ) {
          // Allow changes only to Received_Qty for stock receipt
          if (
            line.Quantity__c != oldLine.Quantity__c ||
            line.Product__c != oldLine.Product__c ||
            line.Unit_Price__c != oldLine.Unit_Price__c ||
            (line.Received_Qty__c == null && oldLine.Received_Qty__c == null
              ? false
              : (line.Received_Qty__c == null ||
                oldLine.Received_Qty__c == null ||
                line.Received_Qty__c < oldLine.Received_Qty__c))
          ) {
            // Only allow Received_Qty to increase
            if (!(line.Received_Qty__c != oldLine.Received_Qty__c &&
            (oldLine.Received_Qty__c == null || line.Received_Qty__c > oldLine.Received_Qty__c) &&
            line.Quantity__c == oldLine.Quantity__c &&
            line.Product__c == oldLine.Product__c &&
            line.Unit_Price__c == oldLine.Unit_Price__c)) {
              line.addError(
                'Cannot edit PO Line Items when the parent Purchase Order is Approved or Received. Only Received Quantity can be updated for stock receipts.'
              );
            }
          }
        }
      }
    }

    Map<Id, PO_Line__c> dbLineById = new Map<Id, PO_Line__c>(
      [
        SELECT Id, Purchase_Order__c, Product__c, Quantity__c
        FROM PO_Line__c
        WHERE Id IN :oldMap.keySet()
      ]
    );

    Set<Id> parentPoIds2 = new Set<Id>();
    Set<Id> productIds2 = new Set<Id>();
    for (PO_Line__c line : newRecords) {
      PO_Line__c oldLine = oldMap.get(line.Id);
      if (oldLine == null) {
        continue;
      }

      PO_Line__c dbLine = dbLineById.get(line.Id);
      Id effectivePoId = line.Purchase_Order__c;
      if (effectivePoId == null && oldLine != null) {
        effectivePoId = oldLine.Purchase_Order__c;
      }
      if (effectivePoId == null && dbLine != null) {
        effectivePoId = dbLine.Purchase_Order__c;
      }

      Id effectiveProductId = line.Product__c;
      if (effectiveProductId == null && oldLine != null) {
        effectiveProductId = oldLine.Product__c;
      }
      if (effectiveProductId == null && dbLine != null) {
        effectiveProductId = dbLine.Product__c;
      }

      Decimal oldReceived = (oldLine.Received_Qty__c == null)
        ? 0
        : oldLine.Received_Qty__c;
      Decimal newReceived = (line.Received_Qty__c == null)
        ? 0
        : line.Received_Qty__c;
      if (newReceived > oldReceived) {
        if (effectivePoId != null) {
          parentPoIds2.add(effectivePoId);
        }
        if (effectiveProductId != null) {
          productIds2.add(effectiveProductId);
        }
      }
    }

    Map<Id, Purchase_Order__c> poById2 = new Map<Id, Purchase_Order__c>();
    if (!parentPoIds2.isEmpty()) {
      poById2 = new Map<Id, Purchase_Order__c>(
        [
          SELECT Id, Status__c, Warehouse__c
          FROM Purchase_Order__c
          WHERE Id IN :parentPoIds2
        ]
      );
    }

    for (PO_Line__c line : newRecords) {
      PO_Line__c oldLine = oldMap.get(line.Id);
      if (oldLine == null) {
        continue;
      }

      PO_Line__c dbLine = dbLineById.get(line.Id);
      Id effectivePoId = line.Purchase_Order__c;
      if (effectivePoId == null && oldLine != null) {
        effectivePoId = oldLine.Purchase_Order__c;
      }
      if (effectivePoId == null && dbLine != null) {
        effectivePoId = dbLine.Purchase_Order__c;
      }

      Id effectiveProductId = line.Product__c;
      if (effectiveProductId == null && oldLine != null) {
        effectiveProductId = oldLine.Product__c;
      }
      if (effectiveProductId == null && dbLine != null) {
        effectiveProductId = dbLine.Product__c;
      }

      Decimal qty = line.Quantity__c;
      if (qty == null && oldLine != null) {
        qty = oldLine.Quantity__c;
      }
      if (qty == null && dbLine != null) {
        qty = dbLine.Quantity__c;
      }
      qty = (qty == null) ? 0 : qty;
      Decimal receivedQty = (line.Received_Qty__c == null)
        ? 0
        : line.Received_Qty__c;
      Decimal oldReceived = (oldLine.Received_Qty__c == null)
        ? 0
        : oldLine.Received_Qty__c;

      if (receivedQty < 0) {
        line.addError('Received Qty cannot be negative.');
        continue;
      }

      if (qty > 0 && receivedQty > qty) {
        line.addError('Received Qty cannot be greater than ordered Quantity.');
        continue;
      }

      if (receivedQty < oldReceived) {
        line.addError(
          'Received Qty cannot be reduced after receipt is posted.'
        );
        continue;
      }

      if (receivedQty <= oldReceived) {
        continue;
      }

      Purchase_Order__c parentPo = poById2.get(effectivePoId);
      if (
        parentPo == null &&
        dbLine != null &&
        dbLine.Purchase_Order__c != null
      ) {
        effectivePoId = dbLine.Purchase_Order__c;
        parentPo = poById2.get(effectivePoId);
      }
      if (parentPo == null && effectivePoId != null) {
        List<Purchase_Order__c> parentRows = [
          SELECT Id, Status__c, Warehouse__c
          FROM Purchase_Order__c
          WHERE Id = :effectivePoId
          LIMIT 1
        ];
        if (!parentRows.isEmpty()) {
          parentPo = parentRows[0];
          poById2.put(parentPo.Id, parentPo);
        }
      }
      if (parentPo == null) {
        continue;
      }

      if (parentPo.Status__c == 'Closed' || parentPo.Status__c == 'Cancelled') {
        line.addError('Closed/Cancelled PO is locked for receiving.');
        continue;
      }

      if (
        parentPo.Status__c != 'Approved' &&
        parentPo.Status__c != 'Received'
      ) {
        line.addError(
          'Received Qty can be increased only when the parent Purchase Order is Approved or Received.'
        );
        continue;
      }

      if (effectiveProductId == null || parentPo.Warehouse__c == null) {
        line.addError(
          'Product and Purchase Order Warehouse are required to post stock receipt.'
        );
        continue;
      }
    }
  }

  public static void afterUpdatePoLines(
    List<PO_Line__c> newRecords,
    Map<Id, PO_Line__c> oldMap
  ) {
    if (
      isProcessingPoLineAfterUpdate ||
      newRecords == null ||
      newRecords.isEmpty() ||
      oldMap == null ||
      oldMap.isEmpty()
    ) {
      return;
    }

    Map<Id, PO_Line__c> dbLineById = new Map<Id, PO_Line__c>(
      [
        SELECT
          Id,
          Name,
          Purchase_Order__c,
          Product__c,
          Quantity__c,
          Unit_Price__c
        FROM PO_Line__c
        WHERE Id IN :oldMap.keySet()
      ]
    );

    Set<Id> poIds = new Set<Id>();
    Set<Id> productIds = new Set<Id>();
    for (PO_Line__c line : newRecords) {
      PO_Line__c oldLine = oldMap.get(line.Id);
      if (oldLine == null) {
        continue;
      }

      PO_Line__c dbLine = dbLineById.get(line.Id);
      Id effectivePoId = line.Purchase_Order__c;
      if (effectivePoId == null && oldLine != null) {
        effectivePoId = oldLine.Purchase_Order__c;
      }
      if (effectivePoId == null && dbLine != null) {
        effectivePoId = dbLine.Purchase_Order__c;
      }

      Id effectiveProductId = line.Product__c;
      if (effectiveProductId == null && oldLine != null) {
        effectiveProductId = oldLine.Product__c;
      }
      if (effectiveProductId == null && dbLine != null) {
        effectiveProductId = dbLine.Product__c;
      }

      Decimal oldReceived = (oldLine.Received_Qty__c == null)
        ? 0
        : oldLine.Received_Qty__c;
      Decimal newReceived = (line.Received_Qty__c == null)
        ? 0
        : line.Received_Qty__c;
      if (newReceived > oldReceived) {
        if (effectivePoId != null) {
          poIds.add(effectivePoId);
        }
        if (effectiveProductId != null) {
          productIds.add(effectiveProductId);
        }
      }
    }

    if (poIds.isEmpty() || productIds.isEmpty()) {
      return;
    }

    Map<Id, Purchase_Order__c> poById = new Map<Id, Purchase_Order__c>(
      [
        SELECT Id, PO_Number__c, Warehouse__c
        FROM Purchase_Order__c
        WHERE Id IN :poIds
      ]
    );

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
      WHERE Product__c IN :productIds AND Warehouse__c IN :warehouseIds
    ]) {
      inventoryByKey.put(
        buildInventoryKey(inv.Product__c, inv.Warehouse__c),
        inv
      );
    }

    Map<String, Inventory__c> missingInventoryByKey = new Map<String, Inventory__c>();
    Map<String, List<PO_Line__c>> linesByInventoryKey = new Map<String, List<PO_Line__c>>();
    for (PO_Line__c line : newRecords) {
      PO_Line__c oldLine = oldMap.get(line.Id);
      if (oldLine == null) {
        continue;
      }

      PO_Line__c dbLine = dbLineById.get(line.Id);
      Id effectivePoId = line.Purchase_Order__c;
      if (effectivePoId == null && oldLine != null) {
        effectivePoId = oldLine.Purchase_Order__c;
      }
      if (effectivePoId == null && dbLine != null) {
        effectivePoId = dbLine.Purchase_Order__c;
      }

      Id effectiveProductId = line.Product__c;
      if (effectiveProductId == null && oldLine != null) {
        effectiveProductId = oldLine.Product__c;
      }
      if (effectiveProductId == null && dbLine != null) {
        effectiveProductId = dbLine.Product__c;
      }

      Decimal oldReceived = (oldLine.Received_Qty__c == null)
        ? 0
        : oldLine.Received_Qty__c;
      Decimal newReceived = (line.Received_Qty__c == null)
        ? 0
        : line.Received_Qty__c;
      Decimal delta = newReceived - oldReceived;
      if (delta <= 0) {
        continue;
      }

      Purchase_Order__c po = poById.get(effectivePoId);
      if (po == null || effectiveProductId == null || po.Warehouse__c == null) {
        continue;
      }

      String invKey = buildInventoryKey(effectiveProductId, po.Warehouse__c);
      if (!linesByInventoryKey.containsKey(invKey)) {
        linesByInventoryKey.put(invKey, new List<PO_Line__c>());
      }
      linesByInventoryKey.get(invKey).add(line);

      if (
        !inventoryByKey.containsKey(invKey) &&
        !missingInventoryByKey.containsKey(invKey)
      ) {
        missingInventoryByKey.put(
          invKey,
          new Inventory__c(
            Name = 'INV-AUTO-' +
              String.valueOf(effectiveProductId).right(6) +
              '-' +
              String.valueOf(po.Warehouse__c).right(6),
            Product__c = effectiveProductId,
            Warehouse__c = po.Warehouse__c,
            Quantity__c = 0,
            Reserved_Qty__c = 0
          )
        );
      }
    }

    if (!missingInventoryByKey.isEmpty()) {
      List<Inventory__c> invRowsToInsert = missingInventoryByKey.values();
      Database.SaveResult[] invInsertResults = Database.insert(
        invRowsToInsert,
        false
      );

      for (Integer i = 0; i < invInsertResults.size(); i++) {
        Inventory__c attemptedInv = invRowsToInsert[i];
        String key = buildInventoryKey(
          attemptedInv.Product__c,
          attemptedInv.Warehouse__c
        );

        if (invInsertResults[i].isSuccess()) {
          attemptedInv.Id = invInsertResults[i].getId();
          inventoryByKey.put(key, attemptedInv);
          continue;
        }

        String errMsg = 'Unable to auto-create Inventory for this Product and Warehouse.';
        if (!invInsertResults[i].getErrors().isEmpty()) {
          errMsg =
            errMsg +
            ' ' +
            invInsertResults[i].getErrors()[0].getMessage();
        }

        List<PO_Line__c> impactedLines = linesByInventoryKey.get(key);
        if (impactedLines != null) {
          for (PO_Line__c impactedLine : impactedLines) {
            impactedLine.addError(errMsg);
          }
        }
      }
    }

    List<Stock_Transaction__c> txnsToInsert = new List<Stock_Transaction__c>();
    Map<Id, Decimal> incomingQtyByProductId = new Map<Id, Decimal>();
    Map<Id, Decimal> incomingValueByProductId = new Map<Id, Decimal>();
    for (PO_Line__c line : newRecords) {
      PO_Line__c oldLine = oldMap.get(line.Id);
      if (oldLine == null) {
        continue;
      }

      PO_Line__c dbLine = dbLineById.get(line.Id);
      Id effectivePoId = line.Purchase_Order__c;
      if (effectivePoId == null && oldLine != null) {
        effectivePoId = oldLine.Purchase_Order__c;
      }
      if (effectivePoId == null && dbLine != null) {
        effectivePoId = dbLine.Purchase_Order__c;
      }

      Id effectiveProductId = line.Product__c;
      if (effectiveProductId == null && oldLine != null) {
        effectiveProductId = oldLine.Product__c;
      }
      if (effectiveProductId == null && dbLine != null) {
        effectiveProductId = dbLine.Product__c;
      }

      Decimal oldReceived = (oldLine.Received_Qty__c == null)
        ? 0
        : oldLine.Received_Qty__c;
      Decimal newReceived = (line.Received_Qty__c == null)
        ? 0
        : line.Received_Qty__c;
      Decimal delta = newReceived - oldReceived;
      if (delta <= 0) {
        continue;
      }

      Purchase_Order__c po = poById.get(effectivePoId);
      if (po == null || effectiveProductId == null || po.Warehouse__c == null) {
        continue;
      }

      Inventory__c inv = inventoryByKey.get(
        buildInventoryKey(effectiveProductId, po.Warehouse__c)
      );
      if (inv == null) {
        line.addError(
          'Inventory could not be resolved for this Product and Warehouse.'
        );
        continue;
      }

      Decimal effectiveUnitPrice = line.Unit_Price__c;
      if (effectiveUnitPrice == null && oldLine != null) {
        effectiveUnitPrice = oldLine.Unit_Price__c;
      }
      if (effectiveUnitPrice == null && dbLine != null) {
        effectiveUnitPrice = dbLine.Unit_Price__c;
      }
      Decimal unitPrice = (effectiveUnitPrice == null ||
        effectiveUnitPrice < 0)
        ? 0
        : effectiveUnitPrice;
      Decimal existingIncomingQty = incomingQtyByProductId.containsKey(
          effectiveProductId
        )
        ? incomingQtyByProductId.get(effectiveProductId)
        : 0;
      Decimal existingIncomingValue = incomingValueByProductId.containsKey(
          effectiveProductId
        )
        ? incomingValueByProductId.get(effectiveProductId)
        : 0;
      incomingQtyByProductId.put(
        effectiveProductId,
        existingIncomingQty + delta
      );
      incomingValueByProductId.put(
        effectiveProductId,
        existingIncomingValue + (delta * unitPrice)
      );

      txnsToInsert.add(
        new Stock_Transaction__c(
          Name = 'PO-REC-' +
            String.valueOf(line.Id).right(6) +
            '-' +
            String.valueOf(DateTime.now().getTime()),
          Type__c = 'In',
          Inventory__c = inv.Id,
          Quantity__c = delta,
          Performed_By__c = UserInfo.getUserId(),
          Notes__c = 'Auto-posted from PO receipt. PO: ' +
            (String.isBlank(po.PO_Number__c)
              ? String.valueOf(po.Id)
              : po.PO_Number__c) +
            ', PO Line: ' +
            line.Name
        )
      );
    }

    if (txnsToInsert.isEmpty()) {
      return;
    }

    recalculateProductPricingFromReceipts(
      incomingQtyByProductId,
      incomingValueByProductId
    );

    isProcessingPoLineAfterUpdate = true;
    try {
      insert txnsToInsert;
    } finally {
      isProcessingPoLineAfterUpdate = false;
    }
  }

  private static void recalculateProductPricingFromReceipts(
    Map<Id, Decimal> incomingQtyByProductId,
    Map<Id, Decimal> incomingValueByProductId
  ) {
    if (incomingQtyByProductId == null || incomingQtyByProductId.isEmpty()) {
      return;
    }

    Set<Id> productIds = incomingQtyByProductId.keySet();
    Map<Id, Decimal> onHandQtyByProductId = new Map<Id, Decimal>();
    for (AggregateResult ar : [
      SELECT Product__c productId, SUM(Quantity__c) totalQty
      FROM Inventory__c
      WHERE Product__c IN :productIds
      GROUP BY Product__c
    ]) {
      onHandQtyByProductId.put(
        (Id) ar.get('productId'),
        (Decimal) ar.get('totalQty')
      );
    }

    List<Product__c> productsToUpdate = new List<Product__c>();
    for (Product__c productRow : [
      SELECT Id, Cost_Price__c, Selling_Price__c
      FROM Product__c
      WHERE Id IN :productIds
    ]) {
      Decimal incomingQty = incomingQtyByProductId.get(productRow.Id);
      if (incomingQty == null || incomingQty <= 0) {
        continue;
      }

      Decimal oldCost = (productRow.Cost_Price__c == null ||
        productRow.Cost_Price__c < 0)
        ? 0
        : productRow.Cost_Price__c;
      Decimal baseQty = onHandQtyByProductId.containsKey(productRow.Id)
        ? onHandQtyByProductId.get(productRow.Id)
        : 0;
      Decimal incomingValue = incomingValueByProductId.containsKey(
          productRow.Id
        )
        ? incomingValueByProductId.get(productRow.Id)
        : 0;

      if (incomingValue <= 0 && oldCost > 0) {
        incomingValue = incomingQty * oldCost;
      }

      Decimal denominator = baseQty + incomingQty;
      if (denominator <= 0) {
        continue;
      }

      Decimal weightedCost =
        ((baseQty * oldCost) + incomingValue) / denominator;
      Decimal newCost = weightedCost.setScale(2);

      Decimal newSelling = (newCost / (1 - TARGET_GROSS_MARGIN)).setScale(2);
      if (newSelling <= newCost) {
        newSelling = (newCost + 0.01).setScale(2);
      }

      productsToUpdate.add(
        new Product__c(
          Id = productRow.Id,
          Cost_Price__c = newCost,
          Selling_Price__c = newSelling
        )
      );
    }

    if (!productsToUpdate.isEmpty()) {
      update productsToUpdate;
    }
  }

  private static Boolean isValidPurchaseOrderTransition(
    String oldStatus,
    String newStatus
  ) {
    if (oldStatus == newStatus || String.isBlank(newStatus)) {
      return true;
    }

    if (String.isBlank(oldStatus) || oldStatus == 'Draft') {
      return new Set<String>{ 'Draft', 'Submitted', 'Cancelled' }
        .contains(newStatus);
    }
    if (oldStatus == 'Submitted') {
      return new Set<String>{ 'Draft', 'Approved', 'Cancelled' }
        .contains(newStatus);
    }
    if (oldStatus == 'Approved') {
      return new Set<String>{ 'Received', 'Cancelled' }.contains(newStatus);
    }
    if (oldStatus == 'Received') {
      return new Set<String>{ 'Closed' }.contains(newStatus);
    }

    return false;
  }

  public static void beforeDeletePurchaseOrders(List<Purchase_Order__c> oldRecords) {
    if (oldRecords == null || oldRecords.isEmpty()) {
      return;
    }

    for (Purchase_Order__c po : oldRecords) {
      if (
        po.Status__c == 'Approved' ||
        po.Status__c == 'Received' ||
        po.Status__c == 'Closed'
      ) {
        po.addError(
          'Cannot delete Purchase Order with status: ' +
            po.Status__c +
            '. Only Draft or Submitted POs can be deleted.'
        );
      }
    }
  }

  public static void beforeDeletePoLines(List<PO_Line__c> oldRecords) {
    if (oldRecords == null || oldRecords.isEmpty()) {
      return;
    }

    Set<Id> poIds = new Set<Id>();
    for (PO_Line__c line : oldRecords) {
      if (line.Purchase_Order__c != null) {
        poIds.add(line.Purchase_Order__c);
      }
    }

    Map<Id, Purchase_Order__c> poById = new Map<Id, Purchase_Order__c>();
    if (!poIds.isEmpty()) {
      poById = new Map<Id, Purchase_Order__c>(
        [SELECT Id, Status__c FROM Purchase_Order__c WHERE Id IN :poIds]
      );
    }

    for (PO_Line__c line : oldRecords) {
      Purchase_Order__c parentPo = poById.get(line.Purchase_Order__c);
      if (parentPo != null) {
        if (
          parentPo.Status__c == 'Approved' ||
          parentPo.Status__c == 'Received' ||
          parentPo.Status__c == 'Closed'
        ) {
          line.addError(
            'Cannot delete PO Line Item when the parent Purchase Order has status: ' +
              parentPo.Status__c +
              '. Line items cannot be deleted from approved or received POs.'
          );
        }
      }
    }
  }

  private static String buildInventoryKey(Id productId, Id warehouseId) {
    if (productId == null || warehouseId == null) {
      return null;
    }
    return String.valueOf(productId) + '::' + String.valueOf(warehouseId);
  }
}
