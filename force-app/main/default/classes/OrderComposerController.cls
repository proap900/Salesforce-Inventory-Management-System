public with sharing class OrderComposerController {
  @AuraEnabled(cacheable=true)
  public static OrderComposerData getOrderComposerData() {
    OrderComposerData response = new OrderComposerData();
    response.currencyCode = String.isBlank(UserInfo.getDefaultCurrency())
      ? 'USD'
      : UserInfo.getDefaultCurrency();
    response.defaultOrderDate = Date.today();
    response.defaultStatus = 'Draft';
    response.shippingMethods = buildShippingMethodOptions();
    response.warehouses = buildWarehouseOptions();
    response.products = buildProductOptions();
    Set<Id> productIds = new Set<Id>();
    for (OrderProductOption productOption : response.products) {
      if (productOption != null && productOption.id != null) {
        productIds.add(productOption.id);
      }
    }

    Set<Id> warehouseIds = new Set<Id>();
    for (OrderWarehouseOption warehouseOption : response.warehouses) {
      if (warehouseOption != null && warehouseOption.id != null) {
        warehouseIds.add(warehouseOption.id);
      }
    }

    response.inventoryLevels = buildInventoryLevels(productIds, warehouseIds);
    return response;
  }

  @AuraEnabled
  public static OrderSaveResponse createOrder(OrderSaveRequest request) {
    validateRequest(request);

    Date orderDate = request.orderDate == null ? Date.today() : request.orderDate;
    String status = String.isBlank(request.status) ? 'Draft' : request.status;
    if (!isAllowedInitialStatus(status)) {
      throw new AuraHandledException('Initial order status must be Draft or Confirmed.');
    }

    if (status == 'Fulfilled' && !isAddressComplete(request)) {
      throw new AuraHandledException(
        'Complete shipping address is required before an order can be marked Fulfilled.'
      );
    }

    String shippingMethod = String.isBlank(request.shippingMethod)
      ? 'Ground'
      : request.shippingMethod;
    Map<Id, Product__c> productById = loadProducts(request.lineItems);
    Map<Id, Inventory__c> inventoryByProductId = loadInventoryByProduct(
      request.warehouseId,
      productById.keySet()
    );

    try {
      Order__c orderRecord = new Order__c(
        Name = buildOrderName(request.customerName),
        Customer_Name__c = request.customerName,
        Customer_Email__c = request.customerEmail,
        Warehouse__c = request.warehouseId,
        Order_Date__c = orderDate,
        Shipping_Address__c = request.shippingAddress,
        Shipping_City__c = request.shippingCity,
        Shipping_State__c = request.shippingState,
        Shipping_Country__c = request.shippingCountry,
        Shipping_Postal_Code__c = request.shippingPostalCode,
        Shipping_Method__c = shippingMethod,
        Status__c = status
      );
      insert orderRecord;

      OrderLineBuildResult lineBuildResult = buildLineRecords(
        orderRecord.Id,
        request.lineItems,
        productById,
        inventoryByProductId
      );
      if (lineBuildResult.records.isEmpty()) {
        throw new AuraHandledException('At least one valid line item is required.');
      }

      insert lineBuildResult.records;

      return buildSaveResponse(
        orderRecord.Id,
        lineBuildResult.records.size(),
        lineBuildResult.totalQuantity,
        lineBuildResult.totalAmount,
        status
      );
    } catch (DmlException e) {
      throw new AuraHandledException(
        'Unable to create order. ' + extractDmlErrorMessage(e)
      );
    }
  }

  private static List<OrderShippingMethodOption> buildShippingMethodOptions() {
    return new List<OrderShippingMethodOption>{
      new OrderShippingMethodOption('Ground', 'Ground'),
      new OrderShippingMethodOption('Express', 'Express'),
      new OrderShippingMethodOption('Pickup', 'Pickup')
    };
  }

  private static List<OrderWarehouseOption> buildWarehouseOptions() {
    List<OrderWarehouseOption> warehouseOptions = new List<OrderWarehouseOption>();
    for (Warehouse__c warehouseRecord : [
      SELECT Id, Name, Location__c, Capacity__c, Utilization_Pct__c
      FROM Warehouse__c
      WHERE Is_Active__c = true
      WITH SECURITY_ENFORCED
      ORDER BY Name ASC
    ]) {
      OrderWarehouseOption warehouseOption = new OrderWarehouseOption();
      warehouseOption.id = warehouseRecord.Id;
      warehouseOption.label = warehouseRecord.Name;
      warehouseOption.description = buildWarehouseDescription(warehouseRecord);
      warehouseOption.location = warehouseRecord.Location__c;
      warehouseOption.capacity = warehouseRecord.Capacity__c;
      warehouseOption.utilizationPct = warehouseRecord.Utilization_Pct__c;
      warehouseOptions.add(warehouseOption);
    }
    return warehouseOptions;
  }

  private static List<OrderProductOption> buildProductOptions() {
    List<OrderProductOption> productOptions = new List<OrderProductOption>();
    for (Product__c productRecord : [
      SELECT
        Id,
        Name,
        SKU__c,
        Description__c,
        Selling_Price__c,
        Unit_of_Measure__c,
        Category__c
      FROM Product__c
      WHERE Is_Active__c = true
      WITH SECURITY_ENFORCED
      ORDER BY Name ASC
    ]) {
      OrderProductOption productOption = new OrderProductOption();
      productOption.id = productRecord.Id;
      productOption.label = productRecord.Name;
      productOption.sku = productRecord.SKU__c;
      productOption.description = productRecord.Description__c;
      productOption.sellingPrice = productRecord.Selling_Price__c;
      productOption.unitOfMeasure = productRecord.Unit_of_Measure__c;
      productOption.category = productRecord.Category__c;
      productOption.helperText = buildProductDescription(productRecord);
      productOptions.add(productOption);
    }
    return productOptions;
  }

  private static void validateRequest(OrderSaveRequest request) {
    if (request == null) {
      throw new AuraHandledException('Order data is required.');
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

  private static Boolean isAllowedInitialStatus(String statusValue) {
    return statusValue == 'Draft' || statusValue == 'Confirmed' || statusValue == 'Cancelled' || statusValue == 'Fulfilled';
  }

  private static Boolean isAddressComplete(OrderSaveRequest request) {
    return String.isNotBlank(request.shippingAddress) &&
      String.isNotBlank(request.shippingCity) &&
      String.isNotBlank(request.shippingState) &&
      String.isNotBlank(request.shippingCountry) &&
      String.isNotBlank(request.shippingPostalCode);
  }

  private static Map<Id, Product__c> loadProducts(List<OrderLineRequest> lineItems) {
    Set<Id> productIds = new Set<Id>();
    for (OrderLineRequest lineRequest : lineItems) {
      if (lineRequest != null && lineRequest.productId != null) {
        productIds.add(lineRequest.productId);
      }
    }

    if (productIds.isEmpty()) {
      throw new AuraHandledException('Select at least one product for the order lines.');
    }

    return new Map<Id, Product__c>([
      SELECT Id, Name, Selling_Price__c
      FROM Product__c
      WHERE Id IN :productIds
      WITH SECURITY_ENFORCED
    ]);
  }

  private static OrderLineBuildResult buildLineRecords(
    Id orderId,
    List<OrderLineRequest> lineItems,
    Map<Id, Product__c> productById,
    Map<Id, Inventory__c> inventoryByProductId
  ) {
    OrderLineBuildResult result = new OrderLineBuildResult();
    Map<Id, Decimal> requestedQtyByProductId = new Map<Id, Decimal>();
    Integer sequence = 1;
    for (OrderLineRequest lineRequest : lineItems) {
      if (lineRequest == null || lineRequest.productId == null) {
        continue;
      }

      Product__c selectedProduct = productById.get(lineRequest.productId);
      if (selectedProduct == null) {
        throw new AuraHandledException('One or more selected products are no longer available.');
      }
      if (selectedProduct.Selling_Price__c == null) {
        throw new AuraHandledException('Selected Product has no Selling Price. Update Product Selling Price before creating this order line.');
      }

      Decimal quantity = lineRequest.quantity == null ? 0 : lineRequest.quantity;
      if (quantity <= 0) {
        throw new AuraHandledException('Quantity must be greater than zero for every line item.');
      }

      Inventory__c inventoryRecord = inventoryByProductId.get(selectedProduct.Id);
      if (inventoryRecord == null) {
        throw new AuraHandledException(
          'No inventory record exists for product "' +
            selectedProduct.Name +
            '" in the selected warehouse.'
        );
      }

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

      Decimal alreadyRequestedQty = requestedQtyByProductId.containsKey(selectedProduct.Id)
        ? requestedQtyByProductId.get(selectedProduct.Id)
        : 0;
      Decimal remainingAvailable = availableQty - alreadyRequestedQty;
      if (quantity > remainingAvailable) {
        throw new AuraHandledException(
          'Insufficient stock for product "' +
            selectedProduct.Name +
            '". Requested: ' +
            String.valueOf(quantity) +
            ', Available: ' +
            String.valueOf(Math.max(remainingAvailable, 0)) +
            ' in the selected warehouse.'
        );
      }
      requestedQtyByProductId.put(selectedProduct.Id, alreadyRequestedQty + quantity);

      Decimal unitPrice = selectedProduct.Selling_Price__c;
      result.totalQuantity += quantity;
      result.totalAmount += quantity * unitPrice;

      Order_Line_Item__c lineRecord = new Order_Line_Item__c(
        Order__c = orderId,
        Product__c = selectedProduct.Id,
        Quantity__c = quantity,
        Unit_Price__c = unitPrice
      );
      if (!String.isBlank(lineRequest.name)) {
        lineRecord.Name = lineRequest.name;
      } else {
        lineRecord.Name = 'Order Line ' + String.valueOf(sequence);
      }
      result.records.add(lineRecord);
      sequence++;
    }

    return result;
  }

  private static OrderSaveResponse buildSaveResponse(
    Id orderId,
    Integer lineCount,
    Decimal totalQuantity,
    Decimal totalAmount,
    String status
  ) {
    Order__c savedOrder = [
      SELECT Id, Name, Order_Number__c, Total_Amount__c, Total_Ordered_Qty__c, Total_Shipped_Qty__c, Fulfillment_Status__c
      FROM Order__c
      WHERE Id = :orderId
      LIMIT 1
    ];

    OrderSaveResponse response = new OrderSaveResponse();
    response.orderId = savedOrder.Id;
    response.orderName = savedOrder.Name;
    response.orderNumber = savedOrder.Order_Number__c;
    response.lineCount = lineCount;
    response.totalQuantity = savedOrder.Total_Ordered_Qty__c == null
      ? totalQuantity
      : savedOrder.Total_Ordered_Qty__c;
    response.totalAmount = savedOrder.Total_Amount__c == null
      ? totalAmount
      : savedOrder.Total_Amount__c;
    response.status = status;
    response.fulfillmentStatus = savedOrder.Fulfillment_Status__c;
    return response;
  }

  private static String buildOrderName(String customerName) {
    String baseTs = DateTime.now().formatGMT('yyyyMMddHHmmss');
    String trimmedCustomer = String.isBlank(customerName) ? 'Order' : customerName.trim();
    if (trimmedCustomer.length() > 40) {
      trimmedCustomer = trimmedCustomer.substring(0, 40);
    }
    return 'Order - ' + trimmedCustomer + ' - ' + baseTs;
  }

  private static Map<Id, Inventory__c> loadInventoryByProduct(
    Id warehouseId,
    Set<Id> productIds
  ) {
    Map<Id, Inventory__c> inventoryByProductId = new Map<Id, Inventory__c>();
    if (warehouseId == null || productIds == null || productIds.isEmpty()) {
      return inventoryByProductId;
    }

    for (Inventory__c inventoryRecord : [
      SELECT Id, Product__c, Quantity__c, Reserved_Qty__c, Available_Qty__c
      FROM Inventory__c
      WHERE Warehouse__c = :warehouseId AND Product__c IN :productIds
      WITH SECURITY_ENFORCED
    ]) {
      inventoryByProductId.put(inventoryRecord.Product__c, inventoryRecord);
    }

    return inventoryByProductId;
  }

  private static String extractDmlErrorMessage(DmlException dmlException) {
    if (dmlException == null) {
      return 'Unknown data save error.';
    }

    List<String> messages = new List<String>();
    for (Integer index = 0; index < dmlException.getNumDml(); index++) {
      messages.add(dmlException.getDmlMessage(index));
    }

    if (messages.isEmpty()) {
      return String.isBlank(dmlException.getMessage())
        ? 'Unknown data save error.'
        : dmlException.getMessage();
    }

    return String.join(messages, ' ');
  }

  private static String buildWarehouseDescription(Warehouse__c warehouseRecord) {
    List<String> parts = new List<String>();
    if (!String.isBlank(warehouseRecord.Location__c)) {
      parts.add(warehouseRecord.Location__c);
    }
    if (warehouseRecord.Capacity__c != null) {
      parts.add('Capacity ' + String.valueOf(warehouseRecord.Capacity__c));
    }
    if (warehouseRecord.Utilization_Pct__c != null) {
      parts.add('Utilization ' + String.valueOf(warehouseRecord.Utilization_Pct__c) + '%');
    }
    return parts.isEmpty() ? null : String.join(parts, ' • ');
  }

  private static String buildProductDescription(Product__c productRecord) {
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

  private static List<OrderInventoryLevel> buildInventoryLevels(
    Set<Id> productIds,
    Set<Id> warehouseIds
  ) {
    List<OrderInventoryLevel> inventoryLevels = new List<OrderInventoryLevel>();
    if (productIds == null || productIds.isEmpty() || warehouseIds == null || warehouseIds.isEmpty()) {
      return inventoryLevels;
    }

    for (Inventory__c inventoryRecord : [
      SELECT Product__c, Warehouse__c, Quantity__c, Reserved_Qty__c, Available_Qty__c
      FROM Inventory__c
      WHERE Product__c IN :productIds AND Warehouse__c IN :warehouseIds
      WITH SECURITY_ENFORCED
    ]) {
      Decimal availableQty = inventoryRecord.Available_Qty__c;
      if (availableQty == null) {
        Decimal totalQty = inventoryRecord.Quantity__c == null ? 0 : inventoryRecord.Quantity__c;
        Decimal reservedQty = inventoryRecord.Reserved_Qty__c == null ? 0 : inventoryRecord.Reserved_Qty__c;
        availableQty = totalQty - reservedQty;
      }

      OrderInventoryLevel inventoryLevel = new OrderInventoryLevel();
      inventoryLevel.productId = inventoryRecord.Product__c;
      inventoryLevel.warehouseId = inventoryRecord.Warehouse__c;
      inventoryLevel.availableQty = availableQty;
      inventoryLevels.add(inventoryLevel);
    }

    return inventoryLevels;
  }

  public class OrderComposerData {
    @AuraEnabled public String currencyCode { get; set; }
    @AuraEnabled public Date defaultOrderDate { get; set; }
    @AuraEnabled public String defaultStatus { get; set; }
    @AuraEnabled public List<OrderShippingMethodOption> shippingMethods { get; set; }
    @AuraEnabled public List<OrderWarehouseOption> warehouses { get; set; }
    @AuraEnabled public List<OrderProductOption> products { get; set; }
    @AuraEnabled public List<OrderInventoryLevel> inventoryLevels { get; set; }

    public OrderComposerData() {
      shippingMethods = new List<OrderShippingMethodOption>();
      warehouses = new List<OrderWarehouseOption>();
      products = new List<OrderProductOption>();
      inventoryLevels = new List<OrderInventoryLevel>();
    }
  }

  public class OrderInventoryLevel {
    @AuraEnabled public Id productId { get; set; }
    @AuraEnabled public Id warehouseId { get; set; }
    @AuraEnabled public Decimal availableQty { get; set; }
  }

  public class OrderShippingMethodOption {
    @AuraEnabled public String value { get; set; }
    @AuraEnabled public String label { get; set; }

    public OrderShippingMethodOption(String value, String label) {
      this.value = value;
      this.label = label;
    }
  }

  public class OrderWarehouseOption {
    @AuraEnabled public Id id { get; set; }
    @AuraEnabled public String label { get; set; }
    @AuraEnabled public String description { get; set; }
    @AuraEnabled public String location { get; set; }
    @AuraEnabled public Decimal capacity { get; set; }
    @AuraEnabled public Decimal utilizationPct { get; set; }
  }

  public class OrderProductOption {
    @AuraEnabled public Id id { get; set; }
    @AuraEnabled public String label { get; set; }
    @AuraEnabled public String sku { get; set; }
    @AuraEnabled public String description { get; set; }
    @AuraEnabled public Decimal sellingPrice { get; set; }
    @AuraEnabled public String unitOfMeasure { get; set; }
    @AuraEnabled public String category { get; set; }
    @AuraEnabled public String helperText { get; set; }
  }

  public class OrderSaveRequest {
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
    @AuraEnabled public List<OrderLineRequest> lineItems { get; set; }
  }

  public class OrderLineRequest {
    @AuraEnabled public String name { get; set; }
    @AuraEnabled public Id productId { get; set; }
    @AuraEnabled public Decimal quantity { get; set; }
  }

  public class OrderSaveResponse {
    @AuraEnabled public Id orderId { get; set; }
    @AuraEnabled public String orderName { get; set; }
    @AuraEnabled public String orderNumber { get; set; }
    @AuraEnabled public Integer lineCount { get; set; }
    @AuraEnabled public Decimal totalQuantity { get; set; }
    @AuraEnabled public Decimal totalAmount { get; set; }
    @AuraEnabled public String status { get; set; }
    @AuraEnabled public String fulfillmentStatus { get; set; }
  }

  private class OrderLineBuildResult {
    public List<Order_Line_Item__c> records = new List<Order_Line_Item__c>();
    public Decimal totalQuantity = 0;
    public Decimal totalAmount = 0;
  }
}