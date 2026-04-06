public with sharing class PurchaseOrderComposerController {
  @AuraEnabled(cacheable=true)
  public static PurchaseOrderComposerData getPurchaseOrderComposerData() {
    PurchaseOrderComposerData response = new PurchaseOrderComposerData();
    response.currencyCode = String.isBlank(UserInfo.getDefaultCurrency())
      ? 'USD'
      : UserInfo.getDefaultCurrency();
    response.defaultOrderDate = Date.today();
    response.defaultExpectedDate = Date.today().addDays(7);
    response.defaultStatus = 'Draft';
    response.suppliers = buildSupplierOptions();
    response.warehouses = buildWarehouseOptions();
    response.products = buildProductOptions();
    return response;
  }

  @AuraEnabled
  public static PurchaseOrderProductOption createProductOption(
    NewProductRequest request
  ) {
    NewProductRequest normalizedRequest = validateNewProductRequest(request);

    if (!Schema.sObjectType.Product__c.isCreateable()) {
      throw new AuraHandledException('You do not have permission to create products.');
    }

    Product__c newProduct = new Product__c(
      Name = normalizedRequest.name,
      SKU__c = normalizedRequest.sku,
      Cost_Price__c = normalizedRequest.costPrice,
      Selling_Price__c = normalizedRequest.sellingPrice,
      Category__c = normalizedRequest.category,
      Unit_of_Measure__c = normalizedRequest.unitOfMeasure,
      Description__c = normalizedRequest.description,
      Is_Active__c = true
    );

    SObjectAccessDecision createDecision = Security.stripInaccessible(
      AccessType.CREATABLE,
      new List<SObject>{ newProduct }
    );

    if (hasRemovedFields(createDecision)) {
      throw new AuraHandledException('You do not have field access to create this product.');
    }

    Product__c insertedProduct;
    try {
      insertedProduct = (Product__c) createDecision.getRecords()[0];
      insert insertedProduct;
    } catch (DmlException e) {
      throw new AuraHandledException('Unable to create product. ' + extractDmlErrorMessage(e));
    }

    Product__c savedProduct = [
      SELECT
        Id,
        Name,
        SKU__c,
        Description__c,
        Cost_Price__c,
        Selling_Price__c,
        Unit_of_Measure__c,
        Category__c
      FROM Product__c
      WHERE Id = :insertedProduct.Id
      WITH SECURITY_ENFORCED
      LIMIT 1
    ];

    return toProductOption(savedProduct);
  }

  @AuraEnabled(cacheable=true)
  public static PurchaseOrderProductOption getProductOptionById(Id productId) {
    if (productId == null) {
      throw new AuraHandledException('Product id is required.');
    }

    Product__c productRecord = [
      SELECT
        Id,
        Name,
        SKU__c,
        Description__c,
        Cost_Price__c,
        Selling_Price__c,
        Unit_of_Measure__c,
        Category__c
      FROM Product__c
      WHERE Id = :productId
      WITH SECURITY_ENFORCED
      LIMIT 1
    ];

    return toProductOption(productRecord);
  }

  @AuraEnabled
  public static PurchaseOrderSaveResponse createPurchaseOrder(
    PurchaseOrderSaveRequest request
  ) {
    validateRequest(request);
    Date orderDate = request.orderDate == null ? Date.today() : request.orderDate;
    Date expectedDate = request.expectedDate == null
      ? orderDate.addDays(7)
      : request.expectedDate;
    String status = String.isBlank(request.status) ? 'Draft' : request.status;
    Map<Id, Product__c> productById = loadProducts(request.lineItems);

    Purchase_Order__c purchaseOrderRecord = new Purchase_Order__c(
      Supplier__c = request.supplierId,
      Warehouse__c = request.warehouseId,
      Order_Date__c = orderDate,
      Expected_Date__c = expectedDate,
      Status__c = status
    );
    insert purchaseOrderRecord;

    PurchaseOrderLineBuildResult lineBuildResult = buildLineRecords(
      purchaseOrderRecord.Id,
      request.lineItems,
      productById
    );
    if (lineBuildResult.records.isEmpty()) {
      throw new AuraHandledException('At least one valid line item is required.');
    }

    insert lineBuildResult.records;

    return buildSaveResponse(
      purchaseOrderRecord.Id,
      lineBuildResult.records.size(),
      lineBuildResult.totalQuantity,
      lineBuildResult.totalAmount,
      status
    );
  }

  private static List<PurchaseOrderSupplierOption> buildSupplierOptions() {
    List<PurchaseOrderSupplierOption> supplierOptions = new List<PurchaseOrderSupplierOption>();
    for (Supplier__c supplierRecord : [
      SELECT Id, Name, Rating__c, Lead_Time_Days__c
      FROM Supplier__c
      WHERE Is_Active__c = true
      WITH SECURITY_ENFORCED
      ORDER BY Name ASC
    ]) {
      PurchaseOrderSupplierOption supplierOption = new PurchaseOrderSupplierOption();
      supplierOption.id = supplierRecord.Id;
      supplierOption.label = supplierRecord.Name;
      supplierOption.description = buildSupplierDescription(supplierRecord);
      supplierOption.rating = supplierRecord.Rating__c;
      supplierOption.leadTimeDays = supplierRecord.Lead_Time_Days__c;
      supplierOptions.add(supplierOption);
    }
    return supplierOptions;
  }

  private static List<PurchaseOrderWarehouseOption> buildWarehouseOptions() {
    List<PurchaseOrderWarehouseOption> warehouseOptions = new List<PurchaseOrderWarehouseOption>();
    for (Warehouse__c warehouseRecord : [
      SELECT Id, Name, Location__c, Capacity__c, Utilization_Pct__c
      FROM Warehouse__c
      WHERE Is_Active__c = true
      WITH SECURITY_ENFORCED
      ORDER BY Name ASC
    ]) {
      PurchaseOrderWarehouseOption warehouseOption = new PurchaseOrderWarehouseOption();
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

  private static List<PurchaseOrderProductOption> buildProductOptions() {
    List<PurchaseOrderProductOption> productOptions = new List<PurchaseOrderProductOption>();
    for (Product__c productRecord : [
      SELECT
        Id,
        Name,
        SKU__c,
        Description__c,
        Cost_Price__c,
        Selling_Price__c,
        Unit_of_Measure__c,
        Category__c
      FROM Product__c
      WHERE Is_Active__c = true
      WITH SECURITY_ENFORCED
      ORDER BY Name ASC
    ]) {
      productOptions.add(toProductOption(productRecord));
    }
    return productOptions;
  }

  private static PurchaseOrderProductOption toProductOption(Product__c productRecord) {
    PurchaseOrderProductOption productOption = new PurchaseOrderProductOption();
    productOption.id = productRecord.Id;
    productOption.label = productRecord.Name;
    productOption.sku = productRecord.SKU__c;
    productOption.description = productRecord.Description__c;
    productOption.costPrice = productRecord.Cost_Price__c;
    productOption.sellingPrice = productRecord.Selling_Price__c;
    productOption.unitOfMeasure = productRecord.Unit_of_Measure__c;
    productOption.category = productRecord.Category__c;
    productOption.helperText = buildProductDescription(productRecord);
    return productOption;
  }

  private static NewProductRequest validateNewProductRequest(NewProductRequest request) {
    if (request == null) {
      throw new AuraHandledException('Product details are required.');
    }

    NewProductRequest normalizedRequest = new NewProductRequest();
    normalizedRequest.name = String.isBlank(request.name) ? null : request.name.trim();
    normalizedRequest.sku = String.isBlank(request.sku)
      ? null
      : request.sku.trim().toUpperCase();
    normalizedRequest.description = String.isBlank(request.description)
      ? null
      : request.description.trim();
    normalizedRequest.category = String.isBlank(request.category)
      ? null
      : request.category.trim();
    normalizedRequest.unitOfMeasure = String.isBlank(request.unitOfMeasure)
      ? null
      : request.unitOfMeasure.trim();
    normalizedRequest.costPrice = request.costPrice;
    normalizedRequest.sellingPrice = request.sellingPrice;

    if (String.isBlank(normalizedRequest.name)) {
      throw new AuraHandledException('Product name is required.');
    }
    if (String.isBlank(normalizedRequest.sku)) {
      throw new AuraHandledException('SKU is required.');
    }
    if (!Pattern.matches('^[A-Z]{3}-[0-9]{8}$', normalizedRequest.sku)) {
      throw new AuraHandledException(
        'Enter SKU in this format: ABC-12345678 (3 uppercase letters, hyphen, 8 digits).'
      );
    }
    if (normalizedRequest.costPrice == null || normalizedRequest.costPrice <= 0) {
      throw new AuraHandledException('Cost price must be greater than zero.');
    }
    if (normalizedRequest.sellingPrice == null) {
      throw new AuraHandledException('Selling price is required.');
    }
    if (normalizedRequest.sellingPrice <= normalizedRequest.costPrice) {
      throw new AuraHandledException('Selling price should be greater than cost price.');
    }
    if (String.isBlank(normalizedRequest.category)) {
      throw new AuraHandledException('Category is required.');
    }
    if (String.isBlank(normalizedRequest.unitOfMeasure)) {
      throw new AuraHandledException('Unit of measure is required.');
    }

    if (!isAllowedPicklistValue(Product__c.Category__c, normalizedRequest.category)) {
      throw new AuraHandledException('Category value is not valid.');
    }
    if (!isAllowedPicklistValue(Product__c.Unit_of_Measure__c, normalizedRequest.unitOfMeasure)) {
      throw new AuraHandledException('Unit of measure value is not valid.');
    }

    return normalizedRequest;
  }

  private static Boolean isAllowedPicklistValue(
    Schema.SObjectField fieldToken,
    String candidateValue
  ) {
    if (fieldToken == null || String.isBlank(candidateValue)) {
      return false;
    }

    for (Schema.PicklistEntry picklistEntry : fieldToken.getDescribe().getPicklistValues()) {
      if (picklistEntry.getValue() == candidateValue) {
        return true;
      }
    }

    return false;
  }

  private static Boolean hasRemovedFields(SObjectAccessDecision decision) {
    if (decision == null) {
      return false;
    }

    Map<String, Set<String>> removedFields = decision.getRemovedFields();
    if (removedFields == null || removedFields.isEmpty()) {
      return false;
    }

    for (Set<String> fieldsByType : removedFields.values()) {
      if (fieldsByType != null && !fieldsByType.isEmpty()) {
        return true;
      }
    }

    return false;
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

  private static void validateRequest(PurchaseOrderSaveRequest request) {
    if (request == null) {
      throw new AuraHandledException('Purchase order data is required.');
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

  private static Map<Id, Product__c> loadProducts(List<PurchaseOrderLineRequest> lineItems) {
    Set<Id> productIds = new Set<Id>();
    for (PurchaseOrderLineRequest lineRequest : lineItems) {
      if (lineRequest != null && lineRequest.productId != null) {
        productIds.add(lineRequest.productId);
      }
    }

    if (productIds.isEmpty()) {
      throw new AuraHandledException('Select at least one product for the purchase order lines.');
    }

    return new Map<Id, Product__c>(
      [
        SELECT Id, Name, Cost_Price__c, Selling_Price__c
        FROM Product__c
        WHERE Id IN :productIds
        WITH SECURITY_ENFORCED
      ]
    );
  }

  private static PurchaseOrderLineBuildResult buildLineRecords(
    Id purchaseOrderId,
    List<PurchaseOrderLineRequest> lineItems,
    Map<Id, Product__c> productById
  ) {
    PurchaseOrderLineBuildResult result = new PurchaseOrderLineBuildResult();
    for (PurchaseOrderLineRequest lineRequest : lineItems) {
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

      Decimal unitPrice = resolveUnitPrice(lineRequest.unitPrice, selectedProduct);
      result.totalQuantity += quantity;
      result.totalAmount += quantity * unitPrice;

      PO_Line__c lineRecord = new PO_Line__c(
        Purchase_Order__c = purchaseOrderId,
        Product__c = selectedProduct.Id,
        Quantity__c = quantity,
        Unit_Price__c = unitPrice
      );
      if (!String.isBlank(lineRequest.name)) {
        lineRecord.Name = lineRequest.name;
      }
      result.records.add(lineRecord);
    }

    return result;
  }

  private static Decimal resolveUnitPrice(Decimal requestedUnitPrice, Product__c selectedProduct) {
    if (requestedUnitPrice != null) {
      return requestedUnitPrice;
    }
    if (selectedProduct.Cost_Price__c != null) {
      return selectedProduct.Cost_Price__c;
    }
    if (selectedProduct.Selling_Price__c != null) {
      return selectedProduct.Selling_Price__c;
    }
    return 0;
  }

  private static PurchaseOrderSaveResponse buildSaveResponse(
    Id purchaseOrderId,
    Integer lineCount,
    Decimal totalQuantity,
    Decimal totalAmount,
    String status
  ) {
    Purchase_Order__c savedPurchaseOrder = [
      SELECT Id, Name, PO_Number__c, Total_Amount__c, Total_Ordered_Qty__c
      FROM Purchase_Order__c
      WHERE Id = :purchaseOrderId
      LIMIT 1
    ];

    PurchaseOrderSaveResponse response = new PurchaseOrderSaveResponse();
    response.purchaseOrderId = savedPurchaseOrder.Id;
    response.purchaseOrderName = savedPurchaseOrder.Name;
    response.purchaseOrderNumber = savedPurchaseOrder.PO_Number__c;
    response.lineCount = lineCount;
    response.totalQuantity = savedPurchaseOrder.Total_Ordered_Qty__c == null
      ? totalQuantity
      : savedPurchaseOrder.Total_Ordered_Qty__c;
    response.totalAmount = savedPurchaseOrder.Total_Amount__c == null
      ? totalAmount
      : savedPurchaseOrder.Total_Amount__c;
    response.status = status;
    return response;
  }

  private static String buildSupplierDescription(Supplier__c supplierRecord) {
    List<String> parts = new List<String>();
    if (!String.isBlank(supplierRecord.Rating__c)) {
      parts.add(supplierRecord.Rating__c);
    }
    if (supplierRecord.Lead_Time_Days__c != null) {
      parts.add(String.valueOf(supplierRecord.Lead_Time_Days__c) + ' day lead time');
    }
    return parts.isEmpty() ? null : String.join(parts, ' • ');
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
    if (productRecord.Cost_Price__c != null) {
      parts.add('Cost ' + String.valueOf(productRecord.Cost_Price__c));
    } else if (productRecord.Selling_Price__c != null) {
      parts.add('Price ' + String.valueOf(productRecord.Selling_Price__c));
    }
    return parts.isEmpty() ? null : String.join(parts, ' • ');
  }

  public class PurchaseOrderComposerData {
    @AuraEnabled public String currencyCode { get; set; }
    @AuraEnabled public Date defaultOrderDate { get; set; }
    @AuraEnabled public Date defaultExpectedDate { get; set; }
    @AuraEnabled public String defaultStatus { get; set; }
    @AuraEnabled public List<PurchaseOrderSupplierOption> suppliers { get; set; }
    @AuraEnabled public List<PurchaseOrderWarehouseOption> warehouses { get; set; }
    @AuraEnabled public List<PurchaseOrderProductOption> products { get; set; }

    public PurchaseOrderComposerData() {
      suppliers = new List<PurchaseOrderSupplierOption>();
      warehouses = new List<PurchaseOrderWarehouseOption>();
      products = new List<PurchaseOrderProductOption>();
    }
  }

  public class PurchaseOrderSupplierOption {
    @AuraEnabled public Id id { get; set; }
    @AuraEnabled public String label { get; set; }
    @AuraEnabled public String description { get; set; }
    @AuraEnabled public String rating { get; set; }
    @AuraEnabled public Decimal leadTimeDays { get; set; }
  }

  public class PurchaseOrderWarehouseOption {
    @AuraEnabled public Id id { get; set; }
    @AuraEnabled public String label { get; set; }
    @AuraEnabled public String description { get; set; }
    @AuraEnabled public String location { get; set; }
    @AuraEnabled public Decimal capacity { get; set; }
    @AuraEnabled public Decimal utilizationPct { get; set; }
  }

  public class PurchaseOrderProductOption {
    @AuraEnabled public Id id { get; set; }
    @AuraEnabled public String label { get; set; }
    @AuraEnabled public String sku { get; set; }
    @AuraEnabled public String description { get; set; }
    @AuraEnabled public Decimal costPrice { get; set; }
    @AuraEnabled public Decimal sellingPrice { get; set; }
    @AuraEnabled public String unitOfMeasure { get; set; }
    @AuraEnabled public String category { get; set; }
    @AuraEnabled public String helperText { get; set; }
  }

  public class PurchaseOrderSaveRequest {
    @AuraEnabled public Id supplierId { get; set; }
    @AuraEnabled public Id warehouseId { get; set; }
    @AuraEnabled public Date orderDate { get; set; }
    @AuraEnabled public Date expectedDate { get; set; }
    @AuraEnabled public String status { get; set; }
    @AuraEnabled public List<PurchaseOrderLineRequest> lineItems { get; set; }
  }

  public class NewProductRequest {
    @AuraEnabled public String name { get; set; }
    @AuraEnabled public String sku { get; set; }
    @AuraEnabled public Decimal costPrice { get; set; }
    @AuraEnabled public Decimal sellingPrice { get; set; }
    @AuraEnabled public String category { get; set; }
    @AuraEnabled public String unitOfMeasure { get; set; }
    @AuraEnabled public String description { get; set; }
  }

  public class PurchaseOrderLineRequest {
    @AuraEnabled public String name { get; set; }
    @AuraEnabled public Id productId { get; set; }
    @AuraEnabled public Decimal quantity { get; set; }
    @AuraEnabled public Decimal unitPrice { get; set; }
  }

  public class PurchaseOrderSaveResponse {
    @AuraEnabled public Id purchaseOrderId { get; set; }
    @AuraEnabled public String purchaseOrderName { get; set; }
    @AuraEnabled public String purchaseOrderNumber { get; set; }
    @AuraEnabled public Integer lineCount { get; set; }
    @AuraEnabled public Decimal totalQuantity { get; set; }
    @AuraEnabled public Decimal totalAmount { get; set; }
    @AuraEnabled public String status { get; set; }
  }

  private class PurchaseOrderLineBuildResult {
    private PurchaseOrderLineBuildResult() {
      records = new List<PO_Line__c>();
      totalQuantity = 0;
      totalAmount = 0;
    }

    public List<PO_Line__c> records { get; set; }
    public Decimal totalQuantity { get; set; }
    public Decimal totalAmount { get; set; }
  }
}
