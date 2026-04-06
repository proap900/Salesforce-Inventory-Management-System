public with sharing class PurchaseOrderWorkspaceController {
  @AuraEnabled(cacheable=true)
  public static PurchaseOrderWorkspaceData getPurchaseOrderWorkspaceData(Id purchaseOrderId) {
    if (purchaseOrderId == null) {
      throw new AuraHandledException('Purchase order id is required.');
    }

    Purchase_Order__c purchaseOrderRecord = [
      SELECT
        Id,
        Name,
        PO_Number__c,
        Supplier__c,
        Supplier__r.Name,
        Warehouse__c,
        Warehouse__r.Name,
        Order_Date__c,
        Expected_Date__c,
        Status__c,
        Total_Ordered_Qty__c,
        Total_Amount__c,
        Total_Received_Qty__c,
        Approved_By__c,
        Approved_Date__c,
        CreatedDate,
        LastModifiedDate
      FROM Purchase_Order__c
      WHERE Id = :purchaseOrderId
      LIMIT 1
    ];

    List<PO_Line__c> lineRecords = [
      SELECT
        Id,
        Name,
        Product__c,
        Product__r.Name,
        Product__r.SKU__c,
        Quantity__c,
        Unit_Price__c,
        Line_Total__c,
        Received_Qty__c,
        Is_Fully_Received__c
      FROM PO_Line__c
      WHERE Purchase_Order__c = :purchaseOrderId
      ORDER BY CreatedDate ASC
    ];

    PurchaseOrderWorkspaceData response = new PurchaseOrderWorkspaceData();
    response.purchaseOrderId = purchaseOrderRecord.Id;
    response.purchaseOrderName = purchaseOrderRecord.Name;
    response.poNumber = purchaseOrderRecord.PO_Number__c;
    response.supplierId = purchaseOrderRecord.Supplier__c;
    response.supplierName = purchaseOrderRecord.Supplier__r == null ? null : purchaseOrderRecord.Supplier__r.Name;
    response.warehouseId = purchaseOrderRecord.Warehouse__c;
    response.warehouseName = purchaseOrderRecord.Warehouse__r == null ? null : purchaseOrderRecord.Warehouse__r.Name;
    response.orderDate = purchaseOrderRecord.Order_Date__c;
    response.expectedDate = purchaseOrderRecord.Expected_Date__c;
    response.status = purchaseOrderRecord.Status__c;
    response.totalOrderedQty = purchaseOrderRecord.Total_Ordered_Qty__c;
    response.totalAmount = purchaseOrderRecord.Total_Amount__c;
    response.totalReceivedQty = purchaseOrderRecord.Total_Received_Qty__c;
    response.approvedById = purchaseOrderRecord.Approved_By__c;
    response.approvedDate = purchaseOrderRecord.Approved_Date__c;
    response.createdDate = purchaseOrderRecord.CreatedDate;
    response.lastModifiedDate = purchaseOrderRecord.LastModifiedDate;
    response.canEditHeader = isHeaderEditableStatus(purchaseOrderRecord.Status__c);
    response.canReceive = isReceiptEditableStatus(purchaseOrderRecord.Status__c);
    response.canCancel = response.canEditHeader;
    response.allLinesReceived = areAllLinesFullyReceived(lineRecords);
    response.canMarkReceived = response.canReceive && response.allLinesReceived;
    response.editable = isWorkspaceEditableStatus(purchaseOrderRecord.Status__c);
    response.lockedMessage = buildWorkspaceLockedMessage(
      purchaseOrderRecord.Status__c,
      response.allLinesReceived
    );
    response.lineItems = new List<PurchaseOrderWorkspaceLineItem>();

    Set<Id> productIds = new Set<Id>();
    for (PO_Line__c lineRecord : lineRecords) {
      if (lineRecord.Product__c != null) {
        productIds.add(lineRecord.Product__c);
      }
    }

    Map<Id, Product__c> productById = new Map<Id, Product__c>();
    if (!productIds.isEmpty()) {
      productById = new Map<Id, Product__c>([
        SELECT Id, Name, SKU__c, Cost_Price__c, Unit_of_Measure__c, Category__c
        FROM Product__c
        WHERE Id IN :productIds
      ]);
    }

    Integer lineNumber = 1;
    for (PO_Line__c lineRecord : lineRecords) {
      PurchaseOrderWorkspaceLineItem lineItem = new PurchaseOrderWorkspaceLineItem();
      lineItem.id = lineRecord.Id;
      lineItem.lineKey = String.valueOf(lineRecord.Id);
      lineItem.lineNumber = lineNumber++;
      lineItem.name = lineRecord.Name;
      lineItem.productId = lineRecord.Product__c;
      lineItem.productName = lineRecord.Product__r == null ? null : lineRecord.Product__r.Name;
      lineItem.productSku = lineRecord.Product__r == null ? null : lineRecord.Product__r.SKU__c;
      lineItem.quantity = lineRecord.Quantity__c;
      lineItem.unitPrice = lineRecord.Unit_Price__c;
      lineItem.lineTotal = lineRecord.Line_Total__c;
      lineItem.receivedQty = lineRecord.Received_Qty__c;
      lineItem.isFullyReceived = lineRecord.Is_Fully_Received__c;
      if (lineRecord.Product__c != null && productById.containsKey(lineRecord.Product__c)) {
        Product__c productRecord = productById.get(lineRecord.Product__c);
        lineItem.unitOfMeasure = productRecord.Unit_of_Measure__c;
        lineItem.category = productRecord.Category__c;
        lineItem.helperText = buildProductHelperText(productRecord);
      }
      response.lineItems.add(lineItem);
    }

    response.referenceData = PurchaseOrderComposerController.getPurchaseOrderComposerData();
    return response;
  }

  @AuraEnabled
  public static PurchaseOrderWorkspaceSaveResponse savePurchaseOrderWorkspace(
    PurchaseOrderWorkspaceSaveRequest request
  ) {
    validateRequest(request);

    Purchase_Order__c purchaseOrderRecord = [
      SELECT Id, Status__c, Order_Date__c, Expected_Date__c, Supplier__c, Warehouse__c
      FROM Purchase_Order__c
      WHERE Id = :request.purchaseOrderId
      LIMIT 1
      FOR UPDATE
    ];

    if (isHeaderEditableStatus(purchaseOrderRecord.Status__c)) {
      return saveEditablePurchaseOrder(purchaseOrderRecord, request);
    }

    if (isReceiptEditableStatus(purchaseOrderRecord.Status__c)) {
      return saveReceivingPurchaseOrder(purchaseOrderRecord, request);
    }

    throw new AuraHandledException('This purchase order is locked and cannot be edited.');
  }

  private static PurchaseOrderWorkspaceSaveResponse saveEditablePurchaseOrder(
    Purchase_Order__c purchaseOrderRecord,
    PurchaseOrderWorkspaceSaveRequest request
  ) {
    Date orderDate = request.orderDate == null ? purchaseOrderRecord.Order_Date__c : request.orderDate;
    Date expectedDate = request.expectedDate == null ? purchaseOrderRecord.Expected_Date__c : request.expectedDate;
    if (orderDate != null && expectedDate != null && expectedDate < orderDate) {
      throw new AuraHandledException('Expected date cannot be before the order date.');
    }

    purchaseOrderRecord.Supplier__c = request.supplierId;
    purchaseOrderRecord.Warehouse__c = request.warehouseId;
    purchaseOrderRecord.Order_Date__c = orderDate;
    purchaseOrderRecord.Expected_Date__c = expectedDate;
    if (!String.isBlank(request.status)) {
      purchaseOrderRecord.Status__c = request.status;
    }
    update purchaseOrderRecord;

    List<PO_Line__c> existingLines = [
      SELECT Id, Purchase_Order__c, Product__c, Quantity__c, Unit_Price__c
      FROM PO_Line__c
      WHERE Purchase_Order__c = :purchaseOrderRecord.Id
      FOR UPDATE
    ];

    Set<Id> retainedLineIds = new Set<Id>();
    List<PO_Line__c> linesToInsert = new List<PO_Line__c>();
    List<PO_Line__c> linesToUpdate = new List<PO_Line__c>();
    Map<Id, Product__c> productById = loadProducts(request.lineItems);

    Integer sequence = 1;
    for (PurchaseOrderWorkspaceLineItemRequest lineRequest : request.lineItems) {
      if (lineRequest == null || lineRequest.productId == null) {
        continue;
      }

      Product__c selectedProduct = productById.get(lineRequest.productId);
      if (selectedProduct == null) {
        throw new AuraHandledException('One or more selected products are no longer available.');
      }

      Decimal quantity = lineRequest.quantity == null ? 0 : lineRequest.quantity;
      if (quantity <= 0) {
        throw new AuraHandledException('Quantity must be greater than zero for every line item.');
      }

      Decimal unitPrice = lineRequest.unitPrice;
      if (unitPrice == null) {
        unitPrice = selectedProduct.Cost_Price__c;
      }
      if (unitPrice == null) {
        unitPrice = 0;
      }

      PO_Line__c lineRecord = new PO_Line__c();
      if (lineRequest.id != null) {
        lineRecord.Id = lineRequest.id;
        retainedLineIds.add(lineRequest.id);
      } else {
        lineRecord.Purchase_Order__c = purchaseOrderRecord.Id;
      }
      lineRecord.Product__c = selectedProduct.Id;
      lineRecord.Quantity__c = quantity;
      lineRecord.Unit_Price__c = unitPrice;
      if (!String.isBlank(lineRequest.name)) {
        lineRecord.Name = lineRequest.name;
      } else if (lineRequest.id == null) {
        lineRecord.Name = 'PO Line ' + String.valueOf(sequence);
      }
      if (lineRequest.id == null) {
        linesToInsert.add(lineRecord);
      } else {
        linesToUpdate.add(lineRecord);
      }
      sequence++;
    }

    if (linesToInsert.isEmpty() && linesToUpdate.isEmpty()) {
      throw new AuraHandledException('At least one valid line item is required.');
    }

    List<PO_Line__c> linesToDelete = new List<PO_Line__c>();
    for (PO_Line__c existingLine : existingLines) {
      if (!retainedLineIds.contains(existingLine.Id)) {
        linesToDelete.add(existingLine);
      }
    }

    if (!linesToUpdate.isEmpty()) {
      update linesToUpdate;
    }
    if (!linesToInsert.isEmpty()) {
      insert linesToInsert;
    }
    if (!linesToDelete.isEmpty()) {
      delete linesToDelete;
    }

    Purchase_Order__c refreshedPurchaseOrder = [
      SELECT Id, Name, PO_Number__c, Status__c, Total_Ordered_Qty__c, Total_Amount__c, Total_Received_Qty__c
      FROM Purchase_Order__c
      WHERE Id = :purchaseOrderRecord.Id
      LIMIT 1
    ];

    return buildWorkspaceSaveResponse(
      refreshedPurchaseOrder,
      linesToInsert.size() + linesToUpdate.size(),
      isWorkspaceEditableStatus(refreshedPurchaseOrder.Status__c),
      buildWorkspaceLockedMessage(refreshedPurchaseOrder.Status__c, false)
    );
  }

  private static PurchaseOrderWorkspaceSaveResponse saveReceivingPurchaseOrder(
    Purchase_Order__c purchaseOrderRecord,
    PurchaseOrderWorkspaceSaveRequest request
  ) {
    List<PO_Line__c> existingLines = [
      SELECT Id, Purchase_Order__c, Quantity__c, Received_Qty__c, Product__c, Unit_Price__c, Name
      FROM PO_Line__c
      WHERE Purchase_Order__c = :purchaseOrderRecord.Id
      FOR UPDATE
    ];

    if (existingLines.isEmpty()) {
      throw new AuraHandledException('At least one line item is required before receiving a purchase order.');
    }

    Map<Id, PO_Line__c> existingById = new Map<Id, PO_Line__c>(existingLines);
    Set<Id> retainedLineIds = new Set<Id>();
    List<PO_Line__c> linesToUpdate = new List<PO_Line__c>();

    for (PurchaseOrderWorkspaceLineItemRequest lineRequest : request.lineItems) {
      if (lineRequest == null || lineRequest.id == null) {
        throw new AuraHandledException('Receipt mode can only update existing purchase order line items.');
      }

      PO_Line__c existingLine = existingById.get(lineRequest.id);
      if (existingLine == null) {
        throw new AuraHandledException('One or more line items no longer exist on this purchase order.');
      }

      if (lineRequest.productId != null && lineRequest.productId != existingLine.Product__c) {
        throw new AuraHandledException('Product cannot be changed while receiving a purchase order.');
      }
      if (lineRequest.quantity != null && lineRequest.quantity != existingLine.Quantity__c) {
        throw new AuraHandledException('Quantity cannot be changed while receiving a purchase order.');
      }
      if (lineRequest.unitPrice != null && lineRequest.unitPrice != existingLine.Unit_Price__c) {
        throw new AuraHandledException('Unit price cannot be changed while receiving a purchase order.');
      }

      Decimal currentReceivedQty = existingLine.Received_Qty__c == null ? 0 : existingLine.Received_Qty__c;
      Decimal requestedReceivedQty = lineRequest.receivedQty == null
        ? currentReceivedQty
        : lineRequest.receivedQty;

      if (requestedReceivedQty < currentReceivedQty) {
        throw new AuraHandledException('Received quantity cannot be reduced.');
      }
      if (requestedReceivedQty < 0) {
        throw new AuraHandledException('Received quantity cannot be negative.');
      }
      if (existingLine.Quantity__c != null && requestedReceivedQty > existingLine.Quantity__c) {
        throw new AuraHandledException('Received quantity cannot be greater than ordered quantity.');
      }

      retainedLineIds.add(existingLine.Id);
      if (requestedReceivedQty != currentReceivedQty) {
        linesToUpdate.add(new PO_Line__c(
          Id = existingLine.Id,
          Received_Qty__c = requestedReceivedQty
        ));
      }
    }

    if (retainedLineIds.size() != existingLines.size()) {
      throw new AuraHandledException('Receipt mode must include every purchase order line item.');
    }

    if (!linesToUpdate.isEmpty()) {
      update linesToUpdate;
    }

    List<PO_Line__c> refreshedLines = [
      SELECT Id, Quantity__c, Received_Qty__c, Is_Fully_Received__c
      FROM PO_Line__c
      WHERE Purchase_Order__c = :purchaseOrderRecord.Id
      ORDER BY CreatedDate ASC
    ];

    Boolean allLinesReceived = areAllLinesFullyReceived(refreshedLines);
    if (request.status == 'Received' && !allLinesReceived) {
      throw new AuraHandledException('PO can be marked as Received only when all line quantities are fully received.');
    }

    if (allLinesReceived) {
      update new Purchase_Order__c(
        Id = purchaseOrderRecord.Id,
        Status__c = 'Received'
      );
    }

    Purchase_Order__c refreshedPurchaseOrder = [
      SELECT Id, Name, PO_Number__c, Status__c, Total_Ordered_Qty__c, Total_Amount__c, Total_Received_Qty__c
      FROM Purchase_Order__c
      WHERE Id = :purchaseOrderRecord.Id
      LIMIT 1
    ];

    return buildWorkspaceSaveResponse(
      refreshedPurchaseOrder,
      linesToUpdate.size(),
      isWorkspaceEditableStatus(refreshedPurchaseOrder.Status__c),
      buildWorkspaceLockedMessage(refreshedPurchaseOrder.Status__c, allLinesReceived)
    );
  }

  private static PurchaseOrderWorkspaceSaveResponse buildWorkspaceSaveResponse(
    Purchase_Order__c refreshedPurchaseOrder,
    Integer lineCount,
    Boolean editable,
    String lockedMessage
  ) {
    PurchaseOrderWorkspaceSaveResponse response = new PurchaseOrderWorkspaceSaveResponse();
    response.purchaseOrderId = refreshedPurchaseOrder.Id;
    response.purchaseOrderName = refreshedPurchaseOrder.Name;
    response.purchaseOrderNumber = refreshedPurchaseOrder.PO_Number__c;
    response.status = refreshedPurchaseOrder.Status__c;
    response.totalOrderedQty = refreshedPurchaseOrder.Total_Ordered_Qty__c;
    response.totalAmount = refreshedPurchaseOrder.Total_Amount__c;
    response.totalReceivedQty = refreshedPurchaseOrder.Total_Received_Qty__c;
    response.lineCount = lineCount;
    response.editable = editable;
    response.lockedMessage = lockedMessage;
    return response;
  }

  private static void validateRequest(PurchaseOrderWorkspaceSaveRequest request) {
    if (request == null) {
      throw new AuraHandledException('Purchase order data is required.');
    }
    if (request.purchaseOrderId == null) {
      throw new AuraHandledException('Purchase order id is required.');
    }
    if (request.supplierId == null) {
      throw new AuraHandledException('Supplier is required.');
    }
    if (request.warehouseId == null) {
      throw new AuraHandledException('Warehouse is required.');
    }
    if (request.lineItems == null || request.lineItems.isEmpty()) {
      throw new AuraHandledException('Add at least one purchase order line item.');
    }
  }

  private static Map<Id, Product__c> loadProducts(List<PurchaseOrderWorkspaceLineItemRequest> lineItems) {
    Set<Id> productIds = new Set<Id>();
    for (PurchaseOrderWorkspaceLineItemRequest lineRequest : lineItems) {
      if (lineRequest != null && lineRequest.productId != null) {
        productIds.add(lineRequest.productId);
      }
    }

    if (productIds.isEmpty()) {
      throw new AuraHandledException('Select at least one product for the purchase order lines.');
    }

    return new Map<Id, Product__c>([
      SELECT Id, Name, SKU__c, Cost_Price__c, Unit_of_Measure__c, Category__c
      FROM Product__c
      WHERE Id IN :productIds
    ]);
  }

  private static Boolean isHeaderEditableStatus(String statusValue) {
    return statusValue == 'Draft' || statusValue == 'Submitted';
  }

  private static Boolean isReceiptEditableStatus(String statusValue) {
    return statusValue == 'Approved';
  }

  private static Boolean isWorkspaceEditableStatus(String statusValue) {
    return isHeaderEditableStatus(statusValue) || isReceiptEditableStatus(statusValue);
  }

  private static Boolean areAllLinesFullyReceived(List<PO_Line__c> lineRecords) {
    if (lineRecords == null || lineRecords.isEmpty()) {
      return false;
    }

    for (PO_Line__c lineRecord : lineRecords) {
      Decimal orderedQty = lineRecord.Quantity__c == null ? 0 : lineRecord.Quantity__c;
      Decimal receivedQty = lineRecord.Received_Qty__c == null ? 0 : lineRecord.Received_Qty__c;
      if (orderedQty <= 0 || receivedQty < orderedQty) {
        return false;
      }
    }

    return true;
  }

  private static String buildWorkspaceLockedMessage(String statusValue, Boolean allLinesReceived) {
    if (statusValue == 'Draft' || statusValue == 'Submitted') {
      return 'Draft and submitted purchase orders can be edited in this workspace.';
    }
    if (statusValue == 'Approved') {
      return allLinesReceived
        ? 'All line quantities are received. Save once more to lock the purchase order as Received.'
        : 'Approved purchase orders are receipt-only. Update Received Qty on the line items to continue.';
    }
    if (statusValue == 'Received') {
      return 'This purchase order is fully received and locked for editing.';
    }
    if (statusValue == 'Cancelled') {
      return 'This purchase order is cancelled and locked for editing.';
    }
    return 'This purchase order is locked. The record is read-only in its current state.';
  }

  private static String buildProductHelperText(Product__c productRecord) {
    List<String> parts = new List<String>();
    if (!String.isBlank(productRecord.SKU__c)) {
      parts.add(productRecord.SKU__c);
    }
    if (!String.isBlank(productRecord.Category__c)) {
      parts.add(productRecord.Category__c);
    }
    if (!String.isBlank(productRecord.Unit_of_Measure__c)) {
      parts.add(productRecord.Unit_of_Measure__c);
    }
    return parts.isEmpty() ? null : String.join(parts, ' • ');
  }

  public class PurchaseOrderWorkspaceData {
    @AuraEnabled public Id purchaseOrderId { get; set; }
    @AuraEnabled public String purchaseOrderName { get; set; }
    @AuraEnabled public String poNumber { get; set; }
    @AuraEnabled public Id supplierId { get; set; }
    @AuraEnabled public String supplierName { get; set; }
    @AuraEnabled public Id warehouseId { get; set; }
    @AuraEnabled public String warehouseName { get; set; }
    @AuraEnabled public Date orderDate { get; set; }
    @AuraEnabled public Date expectedDate { get; set; }
    @AuraEnabled public String status { get; set; }
    @AuraEnabled public Decimal totalOrderedQty { get; set; }
    @AuraEnabled public Decimal totalAmount { get; set; }
    @AuraEnabled public Decimal totalReceivedQty { get; set; }
    @AuraEnabled public Id approvedById { get; set; }
    @AuraEnabled public Datetime approvedDate { get; set; }
    @AuraEnabled public Datetime createdDate { get; set; }
    @AuraEnabled public Datetime lastModifiedDate { get; set; }
    @AuraEnabled public Boolean editable { get; set; }
    @AuraEnabled public Boolean canEditHeader { get; set; }
    @AuraEnabled public Boolean canReceive { get; set; }
    @AuraEnabled public Boolean canCancel { get; set; }
    @AuraEnabled public Boolean allLinesReceived { get; set; }
    @AuraEnabled public Boolean canMarkReceived { get; set; }
    @AuraEnabled public String lockedMessage { get; set; }
    @AuraEnabled public List<PurchaseOrderWorkspaceLineItem> lineItems { get; set; }
    @AuraEnabled public PurchaseOrderComposerController.PurchaseOrderComposerData referenceData { get; set; }

    public PurchaseOrderWorkspaceData() {
      lineItems = new List<PurchaseOrderWorkspaceLineItem>();
    }
  }

  public class PurchaseOrderWorkspaceLineItem {
    @AuraEnabled public Id id { get; set; }
    @AuraEnabled public String lineKey { get; set; }
    @AuraEnabled public Integer lineNumber { get; set; }
    @AuraEnabled public String name { get; set; }
    @AuraEnabled public Id productId { get; set; }
    @AuraEnabled public String productName { get; set; }
    @AuraEnabled public String productSku { get; set; }
    @AuraEnabled public Decimal quantity { get; set; }
    @AuraEnabled public Decimal unitPrice { get; set; }
    @AuraEnabled public Decimal lineTotal { get; set; }
    @AuraEnabled public Decimal receivedQty { get; set; }
    @AuraEnabled public Boolean isFullyReceived { get; set; }
    @AuraEnabled public String unitOfMeasure { get; set; }
    @AuraEnabled public String category { get; set; }
    @AuraEnabled public String helperText { get; set; }
  }

  public class PurchaseOrderWorkspaceSaveRequest {
    @AuraEnabled public Id purchaseOrderId { get; set; }
    @AuraEnabled public Id supplierId { get; set; }
    @AuraEnabled public Id warehouseId { get; set; }
    @AuraEnabled public Date orderDate { get; set; }
    @AuraEnabled public Date expectedDate { get; set; }
    @AuraEnabled public String status { get; set; }
    @AuraEnabled public List<PurchaseOrderWorkspaceLineItemRequest> lineItems { get; set; }
  }

  public class PurchaseOrderWorkspaceLineItemRequest {
    @AuraEnabled public Id id { get; set; }
    @AuraEnabled public String name { get; set; }
    @AuraEnabled public Id productId { get; set; }
    @AuraEnabled public Decimal quantity { get; set; }
    @AuraEnabled public Decimal unitPrice { get; set; }
    @AuraEnabled public Decimal receivedQty { get; set; }
  }

  public class PurchaseOrderWorkspaceSaveResponse {
    @AuraEnabled public Id purchaseOrderId { get; set; }
    @AuraEnabled public String purchaseOrderName { get; set; }
    @AuraEnabled public String purchaseOrderNumber { get; set; }
    @AuraEnabled public String status { get; set; }
    @AuraEnabled public Decimal totalOrderedQty { get; set; }
    @AuraEnabled public Decimal totalAmount { get; set; }
    @AuraEnabled public Decimal totalReceivedQty { get; set; }
    @AuraEnabled public Integer lineCount { get; set; }
    @AuraEnabled public Boolean editable { get; set; }
    @AuraEnabled public String lockedMessage { get; set; }
  }
}
