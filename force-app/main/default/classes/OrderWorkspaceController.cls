public with sharing class OrderWorkspaceController {
  @AuraEnabled(cacheable=true)
  public static OrderWorkspaceData getOrderWorkspaceData(Id orderId) {
    if (orderId == null) {
      throw new AuraHandledException('Order id is required.');
    }

    Order__c orderRecord = [
      SELECT
        Id,
        Name,
        Order_Number__c,
        Customer_Name__c,
        Customer_Email__c,
        Warehouse__c,
        Warehouse__r.Name,
        Order_Date__c,
        Shipping_Address__c,
        Shipping_City__c,
        Shipping_State__c,
        Shipping_Country__c,
        Shipping_Postal_Code__c,
        Shipping_Method__c,
        Status__c,
        Total_Ordered_Qty__c,
        Total_Amount__c,
        Total_Shipped_Qty__c,
        Line_Count__c,
        Fulfilled_Line_Count__c,
        Fulfillment_Status__c,
        Invoice_Generated__c,
        CreatedDate,
        LastModifiedDate
      FROM Order__c
      WHERE Id = :orderId
      LIMIT 1
    ];

    List<Order_Line_Item__c> lineRecords = [
      SELECT
        Id,
        Name,
        Product__c,
        Product__r.Name,
        Product__r.SKU__c,
        Quantity__c,
        Unit_Price__c,
        Line_Total__c,
        Shipped_Qty__c,
        Is_Fulfilled__c
      FROM Order_Line_Item__c
      WHERE Order__c = :orderId
      ORDER BY CreatedDate ASC
    ];

    OrderWorkspaceData response = new OrderWorkspaceData();
    response.orderId = orderRecord.Id;
    response.orderName = orderRecord.Name;
    response.orderNumber = orderRecord.Order_Number__c;
    response.customerName = orderRecord.Customer_Name__c;
    response.customerEmail = orderRecord.Customer_Email__c;
    response.warehouseId = orderRecord.Warehouse__c;
    response.warehouseName = orderRecord.Warehouse__r == null ? null : orderRecord.Warehouse__r.Name;
    response.orderDate = orderRecord.Order_Date__c;
    response.shippingAddress = orderRecord.Shipping_Address__c;
    response.shippingCity = orderRecord.Shipping_City__c;
    response.shippingState = orderRecord.Shipping_State__c;
    response.shippingCountry = orderRecord.Shipping_Country__c;
    response.shippingPostalCode = orderRecord.Shipping_Postal_Code__c;
    response.shippingMethod = orderRecord.Shipping_Method__c;
    response.status = orderRecord.Status__c;
    response.totalOrderedQty = orderRecord.Total_Ordered_Qty__c;
    response.totalAmount = orderRecord.Total_Amount__c;
    response.totalShippedQty = orderRecord.Total_Shipped_Qty__c;
    response.lineCount = orderRecord.Line_Count__c;
    response.fulfilledLineCount = orderRecord.Fulfilled_Line_Count__c;
    response.fulfillmentStatus = orderRecord.Fulfillment_Status__c;
    response.invoiceGenerated = orderRecord.Invoice_Generated__c;
    response.createdDate = orderRecord.CreatedDate;
    response.lastModifiedDate = orderRecord.LastModifiedDate;
    response.canEditHeader = isHeaderEditableStatus(orderRecord.Status__c);
    response.canFulfill = isFulfillmentEditableStatus(orderRecord.Status__c);
    response.canMarkFulfilled = response.canFulfill && areAllLinesFullyShipped(lineRecords);
    response.editable = isWorkspaceEditableStatus(orderRecord.Status__c);
    response.lockedMessage = buildWorkspaceLockedMessage(
      orderRecord.Status__c,
      areAllLinesFullyShipped(lineRecords)
    );
    response.lineItems = new List<OrderWorkspaceLineItem>();

    Set<Id> productIds = new Set<Id>();
    for (Order_Line_Item__c lineRecord : lineRecords) {
      if (lineRecord.Product__c != null) {
        productIds.add(lineRecord.Product__c);
      }
    }

    Map<Id, Product__c> productById = new Map<Id, Product__c>();
    if (!productIds.isEmpty()) {
      productById = new Map<Id, Product__c>([
        SELECT Id, Name, SKU__c, Selling_Price__c, Unit_of_Measure__c, Category__c
        FROM Product__c
        WHERE Id IN :productIds
      ]);
    }

    Integer lineNumber = 1;
    for (Order_Line_Item__c lineRecord : lineRecords) {
      OrderWorkspaceLineItem lineItem = new OrderWorkspaceLineItem();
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
      lineItem.shippedQty = lineRecord.Shipped_Qty__c;
      lineItem.isFulfilled = lineRecord.Is_Fulfilled__c;
      if (lineRecord.Product__c != null && productById.containsKey(lineRecord.Product__c)) {
        Product__c productRecord = productById.get(lineRecord.Product__c);
        lineItem.unitOfMeasure = productRecord.Unit_of_Measure__c;
        lineItem.category = productRecord.Category__c;
        lineItem.helperText = buildProductHelperText(productRecord);
      }
      response.lineItems.add(lineItem);
    }

    response.referenceData = OrderComposerController.getOrderComposerData();
    return response;
  }

  @AuraEnabled
  public static OrderWorkspaceSaveResponse saveOrderWorkspace(OrderWorkspaceSaveRequest request) {
    validateRequest(request);

    Order__c orderRecord = [
      SELECT Id, Status__c, Order_Date__c, Warehouse__c, Shipping_Address__c, Shipping_City__c, Shipping_State__c, Shipping_Country__c, Shipping_Postal_Code__c
      FROM Order__c
      WHERE Id = :request.orderId
      LIMIT 1
      FOR UPDATE
    ];

    if (isHeaderEditableStatus(orderRecord.Status__c)) {
      return saveEditableOrder(orderRecord, request);
    }

    if (isFulfillmentEditableStatus(orderRecord.Status__c)) {
      return saveFulfillmentOrder(orderRecord, request);
    }

    throw new AuraHandledException('This order is locked and cannot be edited.');
  }

  private static OrderWorkspaceSaveResponse saveEditableOrder(Order__c orderRecord, OrderWorkspaceSaveRequest request) {
    Date orderDate = request.orderDate == null ? orderRecord.Order_Date__c : request.orderDate;
    orderRecord.Customer_Name__c = request.customerName;
    orderRecord.Customer_Email__c = request.customerEmail;
    orderRecord.Warehouse__c = request.warehouseId;
    orderRecord.Order_Date__c = orderDate;
    orderRecord.Shipping_Address__c = request.shippingAddress;
    orderRecord.Shipping_City__c = request.shippingCity;
    orderRecord.Shipping_State__c = request.shippingState;
    orderRecord.Shipping_Country__c = request.shippingCountry;
    orderRecord.Shipping_Postal_Code__c = request.shippingPostalCode;
    if (!String.isBlank(request.shippingMethod)) {
      orderRecord.Shipping_Method__c = request.shippingMethod;
    }
    if (!String.isBlank(request.status)) {
      orderRecord.Status__c = request.status;
    }

    if (orderRecord.Status__c == 'Fulfilled' && !OrderAddressUtility.isAddressComplete(orderRecord)) {
      throw new AuraHandledException(
        'Complete shipping address is required before an order can be marked Fulfilled.'
      );
    }

    update orderRecord;

    List<Order_Line_Item__c> existingLines = [
      SELECT Id, Order__c, Product__c, Quantity__c, Unit_Price__c
      FROM Order_Line_Item__c
      WHERE Order__c = :orderRecord.Id
      FOR UPDATE
    ];

    Set<Id> retainedLineIds = new Set<Id>();
    List<Order_Line_Item__c> linesToInsert = new List<Order_Line_Item__c>();
    List<Order_Line_Item__c> linesToUpdate = new List<Order_Line_Item__c>();
    Map<Id, Order_Line_Item__c> existingLineById = new Map<Id, Order_Line_Item__c>(existingLines);

    Integer sequence = 1;
    for (OrderWorkspaceLineItemRequest lineRequest : request.lineItems) {
      if (lineRequest == null || lineRequest.productId == null) {
        continue;
      }

      Decimal quantity = lineRequest.quantity == null ? 0 : lineRequest.quantity;
      if (quantity <= 0) {
        throw new AuraHandledException('Quantity must be greater than zero for every line item.');
      }

      Decimal unitPrice = lineRequest.unitPrice;

      if (unitPrice == null) {
        Order_Line_Item__c existingLine = lineRequest.id == null ? null : existingLineById.get(lineRequest.id);
        unitPrice = existingLine != null && existingLine.Unit_Price__c != null
          ? existingLine.Unit_Price__c
          : 0;
      }

      Order_Line_Item__c lineRecord = new Order_Line_Item__c();
      if (lineRequest.id != null) {
        lineRecord.Id = lineRequest.id;
        retainedLineIds.add(lineRequest.id);
      } else {
        lineRecord.Order__c = orderRecord.Id;
      }
      lineRecord.Product__c = lineRequest.productId;
      lineRecord.Quantity__c = quantity;
      lineRecord.Unit_Price__c = unitPrice;
      if (!String.isBlank(lineRequest.name)) {
        lineRecord.Name = lineRequest.name;
      } else if (lineRequest.id == null) {
        lineRecord.Name = 'Order Line ' + String.valueOf(sequence);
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

    List<Order_Line_Item__c> linesToDelete = new List<Order_Line_Item__c>();
    for (Order_Line_Item__c existingLine : existingLines) {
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

    Order__c refreshedOrder = [
      SELECT Id, Name, Order_Number__c, Status__c, Total_Ordered_Qty__c, Total_Amount__c, Total_Shipped_Qty__c, Fulfillment_Status__c
      FROM Order__c
      WHERE Id = :orderRecord.Id
      LIMIT 1
    ];

    return buildWorkspaceSaveResponse(
      refreshedOrder,
      linesToInsert.size() + linesToUpdate.size(),
      isWorkspaceEditableStatus(refreshedOrder.Status__c),
      buildWorkspaceLockedMessage(refreshedOrder.Status__c, false)
    );
  }

  private static OrderWorkspaceSaveResponse saveFulfillmentOrder(Order__c orderRecord, OrderWorkspaceSaveRequest request) {
    List<Order_Line_Item__c> existingLines = [
      SELECT Id, Order__c, Quantity__c, Shipped_Qty__c, Product__c, Unit_Price__c, Name
      FROM Order_Line_Item__c
      WHERE Order__c = :orderRecord.Id
      FOR UPDATE
    ];

    if (existingLines.isEmpty()) {
      throw new AuraHandledException('At least one line item is required before fulfilling an order.');
    }

    Map<Id, Order_Line_Item__c> existingById = new Map<Id, Order_Line_Item__c>(existingLines);
    Set<Id> retainedLineIds = new Set<Id>();
    List<Order_Line_Item__c> linesToUpdate = new List<Order_Line_Item__c>();

    for (OrderWorkspaceLineItemRequest lineRequest : request.lineItems) {
      if (lineRequest == null || lineRequest.id == null) {
        throw new AuraHandledException('Fulfillment mode can only update existing order line items.');
      }

      Order_Line_Item__c existingLine = existingById.get(lineRequest.id);
      if (existingLine == null) {
        throw new AuraHandledException('One or more line items no longer exist on this order.');
      }

      if (lineRequest.productId != null && lineRequest.productId != existingLine.Product__c) {
        throw new AuraHandledException('Product cannot be changed while fulfilling an order.');
      }
      if (lineRequest.quantity != null && lineRequest.quantity != existingLine.Quantity__c) {
        throw new AuraHandledException('Quantity cannot be changed while fulfilling an order.');
      }
      if (lineRequest.unitPrice != null && lineRequest.unitPrice != existingLine.Unit_Price__c) {
        throw new AuraHandledException('Unit price cannot be changed while fulfilling an order.');
      }

      Decimal currentShippedQty = existingLine.Shipped_Qty__c == null ? 0 : existingLine.Shipped_Qty__c;
      Decimal requestedShippedQty = lineRequest.shippedQty == null
        ? currentShippedQty
        : lineRequest.shippedQty;

      if (requestedShippedQty < currentShippedQty) {
        throw new AuraHandledException('Shipped quantity cannot be reduced.');
      }
      if (requestedShippedQty < 0) {
        throw new AuraHandledException('Shipped quantity cannot be negative.');
      }
      if (existingLine.Quantity__c != null && requestedShippedQty > existingLine.Quantity__c) {
        throw new AuraHandledException('Shipped quantity cannot be greater than ordered quantity.');
      }

      retainedLineIds.add(existingLine.Id);
      if (requestedShippedQty != currentShippedQty) {
        linesToUpdate.add(new Order_Line_Item__c(
          Id = existingLine.Id,
          Shipped_Qty__c = requestedShippedQty
        ));
      }
    }

    if (retainedLineIds.size() != existingLines.size()) {
      throw new AuraHandledException('Fulfillment mode must include every order line item.');
    }

    if (!linesToUpdate.isEmpty()) {
      update linesToUpdate;
    }

    List<Order_Line_Item__c> refreshedLines = [
      SELECT Id, Quantity__c, Shipped_Qty__c, Is_Fulfilled__c
      FROM Order_Line_Item__c
      WHERE Order__c = :orderRecord.Id
      ORDER BY CreatedDate ASC
    ];

    Boolean allLinesFulfilled = areAllLinesFullyShipped(refreshedLines);
    if (request.status == 'Fulfilled' && !allLinesFulfilled) {
      throw new AuraHandledException('Order can be marked as Fulfilled only when all line quantities are fully shipped.');
    }

    if (allLinesFulfilled) {
      update new Order__c(
        Id = orderRecord.Id,
        Status__c = 'Fulfilled'
      );
    } else {
      Boolean hasAnyShipment = false;
      for (Order_Line_Item__c refreshedLine : refreshedLines) {
        if ((refreshedLine.Shipped_Qty__c == null ? 0 : refreshedLine.Shipped_Qty__c) > 0) {
          hasAnyShipment = true;
          break;
        }
      }

      if (hasAnyShipment && orderRecord.Status__c != 'Partially Fulfilled') {
        update new Order__c(
          Id = orderRecord.Id,
          Status__c = 'Partially Fulfilled'
        );
      }
    }

    Order__c refreshedOrder = [
      SELECT Id, Name, Order_Number__c, Status__c, Total_Ordered_Qty__c, Total_Amount__c, Total_Shipped_Qty__c, Fulfillment_Status__c
      FROM Order__c
      WHERE Id = :orderRecord.Id
      LIMIT 1
    ];

    return buildWorkspaceSaveResponse(
      refreshedOrder,
      linesToUpdate.size(),
      isWorkspaceEditableStatus(refreshedOrder.Status__c),
      buildWorkspaceLockedMessage(refreshedOrder.Status__c, allLinesFulfilled)
    );
  }

  private static OrderWorkspaceSaveResponse buildWorkspaceSaveResponse(
    Order__c refreshedOrder,
    Integer lineCount,
    Boolean editable,
    String lockedMessage
  ) {
    OrderWorkspaceSaveResponse response = new OrderWorkspaceSaveResponse();
    response.orderId = refreshedOrder.Id;
    response.orderName = refreshedOrder.Name;
    response.orderNumber = refreshedOrder.Order_Number__c;
    response.status = refreshedOrder.Status__c;
    response.totalOrderedQty = refreshedOrder.Total_Ordered_Qty__c;
    response.totalAmount = refreshedOrder.Total_Amount__c;
    response.totalShippedQty = refreshedOrder.Total_Shipped_Qty__c;
    response.lineCount = lineCount;
    response.editable = editable;
    response.lockedMessage = lockedMessage;
    return response;
  }

  private static void validateRequest(OrderWorkspaceSaveRequest request) {
    if (request == null) {
      throw new AuraHandledException('Order data is required.');
    }
    if (request.orderId == null) {
      throw new AuraHandledException('Order id is required.');
    }
    if (String.isBlank(request.customerName)) {
      throw new AuraHandledException('Customer name is required.');
    }
    if (request.warehouseId == null) {
      throw new AuraHandledException('Warehouse is required.');
    }
    if (request.lineItems == null || request.lineItems.isEmpty()) {
      throw new AuraHandledException('Add at least one order line item.');
    }
  }

  private static Map<Id, Product__c> loadProducts(List<OrderWorkspaceLineItemRequest> lineItems) {
    Set<Id> productIds = new Set<Id>();
    for (OrderWorkspaceLineItemRequest lineRequest : lineItems) {
      if (lineRequest != null && lineRequest.productId != null) {
        productIds.add(lineRequest.productId);
      }
    }

    if (productIds.isEmpty()) {
      throw new AuraHandledException('Select at least one product for the order lines.');
    }

    return new Map<Id, Product__c>([
      SELECT Id, Name, SKU__c, Selling_Price__c, Unit_of_Measure__c, Category__c
      FROM Product__c
      WHERE Id IN :productIds
      WITH SECURITY_ENFORCED
    ]);
  }

  private static Boolean isHeaderEditableStatus(String statusValue) {
    return statusValue == 'Draft';
  }

  private static Boolean isFulfillmentEditableStatus(String statusValue) {
    return statusValue == 'Confirmed' || statusValue == 'Partially Fulfilled';
  }

  private static Boolean isWorkspaceEditableStatus(String statusValue) {
    return isHeaderEditableStatus(statusValue) || isFulfillmentEditableStatus(statusValue);
  }

  private static Boolean areAllLinesFullyShipped(List<Order_Line_Item__c> lineRecords) {
    if (lineRecords == null || lineRecords.isEmpty()) {
      return false;
    }

    for (Order_Line_Item__c lineRecord : lineRecords) {
      Decimal orderedQty = lineRecord.Quantity__c == null ? 0 : lineRecord.Quantity__c;
      Decimal shippedQty = lineRecord.Shipped_Qty__c == null ? 0 : lineRecord.Shipped_Qty__c;
      if (orderedQty <= 0 || shippedQty < orderedQty) {
        return false;
      }
    }

    return true;
  }

  private static String buildWorkspaceLockedMessage(String statusValue, Boolean allLinesFulfilled) {
    if (statusValue == 'Draft' || statusValue == 'Confirmed') {
      return 'Draft and confirmed orders can be edited in this workspace.';
    }
    if (statusValue == 'Partially Fulfilled') {
      return allLinesFulfilled
        ? 'All line quantities are shipped. Save once more to lock the order as Fulfilled.'
        : 'Partially fulfilled orders are fulfillment-only. Update shipped quantities on the line items to continue.';
    }
    if (statusValue == 'Fulfilled') {
      return 'This order is fully shipped and locked.';
    }
    if (statusValue == 'Cancelled') {
      return 'Cancelled orders are terminal.';
    }
    return allLinesFulfilled
      ? 'All line quantities are shipped. Save once more to lock the order as Fulfilled.'
      : 'Confirmed and partially fulfilled orders are fulfillment-only. Update shipped quantities on the line items to continue.';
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
    if (productRecord.Selling_Price__c != null) {
      parts.add('Price ' + String.valueOf(productRecord.Selling_Price__c));
    }
    return parts.isEmpty() ? null : String.join(parts, ' • ');
  }

  public class OrderWorkspaceData {
    @AuraEnabled public Id orderId { get; set; }
    @AuraEnabled public String orderName { get; set; }
    @AuraEnabled public String orderNumber { get; set; }
    @AuraEnabled public String customerName { get; set; }
    @AuraEnabled public String customerEmail { get; set; }
    @AuraEnabled public Id warehouseId { get; set; }
    @AuraEnabled public String warehouseName { get; set; }
    @AuraEnabled public Date orderDate { get; set; }
    @AuraEnabled public String shippingAddress { get; set; }
    @AuraEnabled public String shippingCity { get; set; }
    @AuraEnabled public String shippingState { get; set; }
    @AuraEnabled public String shippingCountry { get; set; }
    @AuraEnabled public String shippingPostalCode { get; set; }
    @AuraEnabled public String shippingMethod { get; set; }
    @AuraEnabled public String status { get; set; }
    @AuraEnabled public Decimal totalOrderedQty { get; set; }
    @AuraEnabled public Decimal totalAmount { get; set; }
    @AuraEnabled public Decimal totalShippedQty { get; set; }
    @AuraEnabled public Decimal lineCount { get; set; }
    @AuraEnabled public Decimal fulfilledLineCount { get; set; }
    @AuraEnabled public String fulfillmentStatus { get; set; }
    @AuraEnabled public Boolean invoiceGenerated { get; set; }
    @AuraEnabled public DateTime createdDate { get; set; }
    @AuraEnabled public DateTime lastModifiedDate { get; set; }
    @AuraEnabled public Boolean canEditHeader { get; set; }
    @AuraEnabled public Boolean canFulfill { get; set; }
    @AuraEnabled public Boolean canMarkFulfilled { get; set; }
    @AuraEnabled public Boolean editable { get; set; }
    @AuraEnabled public String lockedMessage { get; set; }
    @AuraEnabled public List<OrderWorkspaceLineItem> lineItems { get; set; }
    @AuraEnabled public OrderComposerController.OrderComposerData referenceData { get; set; }

    public OrderWorkspaceData() {
      lineItems = new List<OrderWorkspaceLineItem>();
    }
  }

  public class OrderWorkspaceLineItem {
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
    @AuraEnabled public Decimal shippedQty { get; set; }
    @AuraEnabled public Boolean isFulfilled { get; set; }
    @AuraEnabled public String unitOfMeasure { get; set; }
    @AuraEnabled public String category { get; set; }
    @AuraEnabled public String helperText { get; set; }
  }

  public class OrderWorkspaceSaveRequest {
    @AuraEnabled public Id orderId { get; set; }
    @AuraEnabled public String customerName { get; set; }
    @AuraEnabled public String customerEmail { get; set; }
    @AuraEnabled public Id warehouseId { get; set; }
    @AuraEnabled public Date orderDate { get; set; }
    @AuraEnabled public String shippingAddress { get; set; }
    @AuraEnabled public String shippingCity { get; set; }
    @AuraEnabled public String shippingState { get; set; }
    @AuraEnabled public String shippingCountry { get; set; }
    @AuraEnabled public String shippingPostalCode { get; set; }
    @AuraEnabled public String shippingMethod { get; set; }
    @AuraEnabled public String status { get; set; }
    @AuraEnabled public List<OrderWorkspaceLineItemRequest> lineItems { get; set; }
  }

  public class OrderWorkspaceLineItemRequest {
    @AuraEnabled public String name { get; set; }
    @AuraEnabled public Id id { get; set; }
    @AuraEnabled public Id productId { get; set; }
    @AuraEnabled public Decimal quantity { get; set; }
    @AuraEnabled public Decimal unitPrice { get; set; }
    @AuraEnabled public Decimal shippedQty { get; set; }
  }

  public class OrderWorkspaceSaveResponse {
    @AuraEnabled public Id orderId { get; set; }
    @AuraEnabled public String orderName { get; set; }
    @AuraEnabled public String orderNumber { get; set; }
    @AuraEnabled public String status { get; set; }
    @AuraEnabled public Decimal totalOrderedQty { get; set; }
    @AuraEnabled public Decimal totalAmount { get; set; }
    @AuraEnabled public Decimal totalShippedQty { get; set; }
    @AuraEnabled public Integer lineCount { get; set; }
    @AuraEnabled public Boolean editable { get; set; }
    @AuraEnabled public String lockedMessage { get; set; }
  }
}