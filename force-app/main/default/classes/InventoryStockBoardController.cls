public with sharing class InventoryStockBoardController {
  @AuraEnabled(cacheable=true)
  public static InventoryStockBoardResponse getInventoryStockBoard(
    String warehouseId,
    String productId,
    String stockView,
    String searchTerm
  ) {
    String normalizedWarehouseId = String.isBlank(warehouseId) ? null : warehouseId.trim();
    String normalizedProductId = String.isBlank(productId) ? null : productId.trim();
    String normalizedStockView = String.isBlank(stockView) ? 'all' : stockView.trim().toLowerCase();
    String normalizedSearchTerm = String.isBlank(searchTerm) ? null : searchTerm.trim().toLowerCase();

    List<Product__c> productRecords = [
      SELECT Id, Name, SKU__c
      FROM Product__c
      WHERE Is_Active__c = true
      ORDER BY Name ASC
    ];

    List<Warehouse__c> warehouseRecords = [
      SELECT Id, Name, Location__c
      FROM Warehouse__c
      WHERE Is_Active__c = true
      ORDER BY Name ASC
    ];

    List<Inventory__c> inventoryRecords = normalizedWarehouseId == null
      ? [
          SELECT
            Id,
            Name,
            Quantity__c,
            Reserved_Qty__c,
            Available_Qty__c,
            Reorder_Level__c,
            Max_Level__c,
            Stock_Status__c,
            Product__c,
            Product__r.Name,
            Product__r.SKU__c,
            Warehouse__c,
            Warehouse__r.Name,
            Warehouse__r.Location__c
          FROM Inventory__c
          WHERE Product__c != null AND Product__r.Is_Active__c = true
          ORDER BY Product__r.Name ASC NULLS LAST, Warehouse__r.Name ASC NULLS LAST, Name ASC
        ]
      : [
          SELECT
            Id,
            Name,
            Quantity__c,
            Reserved_Qty__c,
            Available_Qty__c,
            Reorder_Level__c,
            Max_Level__c,
            Stock_Status__c,
            Product__c,
            Product__r.Name,
            Product__r.SKU__c,
            Warehouse__c,
            Warehouse__r.Name,
            Warehouse__r.Location__c
          FROM Inventory__c
          WHERE Warehouse__c = :normalizedWarehouseId AND Product__c != null AND Product__r.Is_Active__c = true
          ORDER BY Product__r.Name ASC NULLS LAST, Name ASC
        ];

    Map<Id, Product__c> productById = new Map<Id, Product__c>(productRecords);
    Map<Id, Warehouse__c> warehouseById = new Map<Id, Warehouse__c>(warehouseRecords);
    Map<Id, List<Inventory__c>> inventoriesByProductId = groupInventoriesByProduct(inventoryRecords);

    InventoryStockBoardResponse response = new InventoryStockBoardResponse();
    response.rows = new List<InventoryStockRow>();
    response.warehouseOptions = buildWarehouseOptions(warehouseRecords);
    response.productOptions = buildProductOptions(productRecords);
    response.summary = new InventoryStockSummary();
    response.refreshedAt = System.now();

    if (normalizedProductId != null && productById.containsKey((Id)normalizedProductId)) {
      Product__c selectedProduct = productById.get((Id)normalizedProductId);
      List<Inventory__c> matchingInventories = inventoriesByProductId.containsKey(selectedProduct.Id)
        ? inventoriesByProductId.get(selectedProduct.Id)
        : new List<Inventory__c>();

      if (matchingInventories.isEmpty()) {
        InventoryStockRow placeholderRow = buildNoInventoryRow(selectedProduct, normalizedWarehouseId, warehouseById);
        response.rows.add(placeholderRow);
        incrementSummary(response.summary, placeholderRow.stockBucket);
        return response;
      }

      for (Inventory__c inventoryRecord : matchingInventories) {
        if (!matchesInventoryFilters(inventoryRecord, normalizedStockView, normalizedSearchTerm)) {
          continue;
        }

        InventoryStockRow row = buildInventoryRow(inventoryRecord);
        response.rows.add(row);
        incrementSummary(response.summary, row.stockBucket);
      }

      return response;
    }

    for (Inventory__c inventoryRecord : inventoryRecords) {
      if (!matchesInventoryFilters(inventoryRecord, normalizedStockView, normalizedSearchTerm)) {
        continue;
      }

      InventoryStockRow row = buildInventoryRow(inventoryRecord);
      response.rows.add(row);
      incrementSummary(response.summary, row.stockBucket);
    }

    if (normalizedProductId == null) {
      response.summary.noStockCount += countProductsWithoutInventory(productRecords, inventoriesByProductId, normalizedWarehouseId);
    }

    return response;
  }

  private static Boolean matchesInventoryFilters(
    Inventory__c inventoryRecord,
    String stockView,
    String searchTerm
  ) {
    String stockBucket = deriveStockBucket(inventoryRecord).toLowerCase();

    if (stockView == 'no_stock' && stockBucket != 'no stock') {
      return false;
    }
    if (stockView == 'low_stock' && stockBucket != 'low stock') {
      return false;
    }
    if (stockView == 'full_stock' && stockBucket != 'full stock') {
      return false;
    }
    if (stockView == 'overstock' && stockBucket != 'overstock') {
      return false;
    }
    if (stockView == 'healthy' && stockBucket != 'healthy') {
      return false;
    }

    if (searchTerm != null) {
      String searchableText = buildSearchableText(inventoryRecord);
      if (!searchableText.contains(searchTerm)) {
        return false;
      }
    }

    return true;
  }

  private static String buildSearchableText(Inventory__c inventoryRecord) {
    List<String> values = new List<String>{
      inventoryRecord.Name,
      inventoryRecord.Product__r == null ? null : inventoryRecord.Product__r.Name,
      inventoryRecord.Product__r == null ? null : inventoryRecord.Product__r.SKU__c,
      inventoryRecord.Warehouse__r == null ? null : inventoryRecord.Warehouse__r.Name,
      inventoryRecord.Warehouse__r == null ? null : inventoryRecord.Warehouse__r.Location__c
    };

    List<String> normalizedValues = new List<String>();
    for (String value : values) {
      if (String.isNotBlank(value)) {
        normalizedValues.add(value.toLowerCase());
      }
    }

    return String.join(normalizedValues, ' ');
  }

  private static InventoryStockRow buildInventoryRow(Inventory__c inventoryRecord) {
    InventoryStockRow row = new InventoryStockRow();
    row.rowKey = String.valueOf(inventoryRecord.Id);
    row.productId = inventoryRecord.Product__c;
    row.productName = inventoryRecord.Product__r == null ? null : inventoryRecord.Product__r.Name;
    row.sku = inventoryRecord.Product__r == null ? null : inventoryRecord.Product__r.SKU__c;
    row.productUrl = inventoryRecord.Product__c == null ? null : '/' + inventoryRecord.Product__c;
    row.inventoryId = inventoryRecord.Id;
    row.inventoryName = inventoryRecord.Name;
    row.inventoryDisplayLabel = inventoryRecord.Name;
    row.inventoryUrl = '/' + inventoryRecord.Id;
    row.warehouseId = inventoryRecord.Warehouse__c;
    row.warehouseName = inventoryRecord.Warehouse__r == null ? null : inventoryRecord.Warehouse__r.Name;
    row.warehouseLocation = inventoryRecord.Warehouse__r == null ? null : inventoryRecord.Warehouse__r.Location__c;
    row.warehouseUrl = inventoryRecord.Warehouse__c == null ? null : '/' + inventoryRecord.Warehouse__c;
    row.quantity = inventoryRecord.Quantity__c;
    row.availableQty = inventoryRecord.Available_Qty__c;
    row.reservedQty = inventoryRecord.Reserved_Qty__c;
    row.reorderLevel = inventoryRecord.Reorder_Level__c;
    row.maxLevel = inventoryRecord.Max_Level__c;
    row.stockBucket = deriveStockBucket(inventoryRecord);
    row.stockStatus = row.stockBucket;
    row.stockTone = getStockTone(row.stockBucket);
    row.disableNavigation = false;
    row.isPlaceholder = false;
    return row;
  }

  private static InventoryStockRow buildNoInventoryRow(
    Product__c productRecord,
    String normalizedWarehouseId,
    Map<Id, Warehouse__c> warehouseById
  ) {
    InventoryStockRow row = new InventoryStockRow();
    row.rowKey = 'no-inventory-' + productRecord.Id + '-' + (normalizedWarehouseId == null ? 'all' : normalizedWarehouseId);
    row.productId = productRecord.Id;
    row.productName = productRecord.Name;
    row.sku = productRecord.SKU__c;
    row.productUrl = '/' + productRecord.Id;
    row.inventoryId = null;
    row.inventoryName = 'No inventory available';
    row.inventoryDisplayLabel = 'No inventory available';
    row.inventoryUrl = null;
    row.warehouseId = String.isBlank(normalizedWarehouseId) ? null : (Id)normalizedWarehouseId;
    row.warehouseName = warehouseLabel(normalizedWarehouseId, warehouseById);
    row.warehouseLocation = normalizedWarehouseId == null ? null : warehouseLocation(normalizedWarehouseId, warehouseById);
    row.warehouseUrl = String.isBlank(normalizedWarehouseId) ? null : '/' + normalizedWarehouseId;
    row.quantity = 0;
    row.availableQty = 0;
    row.reservedQty = 0;
    row.reorderLevel = 0;
    row.maxLevel = 0;
    row.stockBucket = 'No Stock';
    row.stockStatus = 'No Inventory';
    row.stockTone = 'warning';
    row.disableNavigation = true;
    row.isPlaceholder = true;
    return row;
  }

  private static void incrementSummary(InventoryStockSummary summary, String stockBucket) {
    summary.totalCount++;

    if (stockBucket == 'No Stock') {
      summary.noStockCount++;
    } else if (stockBucket == 'Low Stock') {
      summary.lowStockCount++;
    } else if (stockBucket == 'Full Stock') {
      summary.fullStockCount++;
    } else if (stockBucket == 'Overstock') {
      summary.overstockCount++;
    } else {
      summary.healthyCount++;
    }
  }

  private static Integer countProductsWithoutInventory(
    List<Product__c> productRecords,
    Map<Id, List<Inventory__c>> inventoriesByProductId,
    String normalizedWarehouseId
  ) {
    Integer missingCount = 0;

    for (Product__c productRecord : productRecords) {
      List<Inventory__c> productInventories = inventoriesByProductId.containsKey(productRecord.Id)
        ? inventoriesByProductId.get(productRecord.Id)
        : new List<Inventory__c>();

      if (normalizedWarehouseId == null) {
        if (productInventories.isEmpty()) {
          missingCount++;
        }
        continue;
      }

      Boolean hasInventoryInWarehouse = false;
      for (Inventory__c inventoryRecord : productInventories) {
        if (String.valueOf(inventoryRecord.Warehouse__c) == normalizedWarehouseId) {
          hasInventoryInWarehouse = true;
          break;
        }
      }

      if (!hasInventoryInWarehouse) {
        missingCount++;
      }
    }

    return missingCount;
  }

  private static String deriveStockBucket(Inventory__c inventoryRecord) {
    Decimal quantityValue = inventoryRecord.Quantity__c == null ? 0 : inventoryRecord.Quantity__c;
    Decimal reorderLevelValue = inventoryRecord.Reorder_Level__c == null ? 0 : inventoryRecord.Reorder_Level__c;
    Decimal maxLevelValue = inventoryRecord.Max_Level__c == null ? 0 : inventoryRecord.Max_Level__c;
    String stockStatusValue = inventoryRecord.Stock_Status__c;

    if (quantityValue <= 0) {
      return 'No Stock';
    }

    if (maxLevelValue > 0 && quantityValue == maxLevelValue) {
      return 'Full Stock';
    }

    if (String.isNotBlank(stockStatusValue) && stockStatusValue == 'Low') {
      return 'Low Stock';
    }

    if (quantityValue <= reorderLevelValue) {
      return 'Low Stock';
    }

    if (String.isNotBlank(stockStatusValue) && stockStatusValue == 'Over') {
      return 'Overstock';
    }

    if (maxLevelValue > 0 && quantityValue > maxLevelValue) {
      return 'Overstock';
    }

    return 'Healthy';
  }

  private static String getStockTone(String stockBucket) {
    if (stockBucket == 'No Stock' || stockBucket == 'Low Stock') {
      return 'warning';
    }

    if (stockBucket == 'Full Stock') {
      return 'success';
    }

    if (stockBucket == 'Overstock') {
      return 'info';
    }

    return 'neutral';
  }

  private static String warehouseLabel(String warehouseId, Map<Id, Warehouse__c> warehouseById) {
    if (String.isBlank(warehouseId)) {
      return 'All Warehouses';
    }

    Warehouse__c warehouseRecord = warehouseById.get((Id)warehouseId);
    return warehouseRecord == null ? 'Selected Warehouse' : warehouseRecord.Name;
  }

  private static String warehouseLocation(String warehouseId, Map<Id, Warehouse__c> warehouseById) {
    if (String.isBlank(warehouseId)) {
      return null;
    }

    Warehouse__c warehouseRecord = warehouseById.get((Id)warehouseId);
    return warehouseRecord == null ? null : warehouseRecord.Location__c;
  }

  private static Map<Id, List<Inventory__c>> groupInventoriesByProduct(List<Inventory__c> inventoryRecords) {
    Map<Id, List<Inventory__c>> groupedRecords = new Map<Id, List<Inventory__c>>();

    for (Inventory__c inventoryRecord : inventoryRecords) {
      if (inventoryRecord.Product__c == null) {
        continue;
      }

      if (!groupedRecords.containsKey(inventoryRecord.Product__c)) {
        groupedRecords.put(inventoryRecord.Product__c, new List<Inventory__c>());
      }

      groupedRecords.get(inventoryRecord.Product__c).add(inventoryRecord);
    }

    return groupedRecords;
  }

  private static List<FilterOption> buildProductOptions(List<Product__c> records) {
    List<FilterOption> options = new List<FilterOption>();

    for (Product__c productRecord : records) {
      options.add(new FilterOption(productRecord.Name, String.valueOf(productRecord.Id)));
    }

    options.sort();
    return options;
  }

  private static List<FilterOption> buildWarehouseOptions(List<Warehouse__c> records) {
    List<FilterOption> options = new List<FilterOption>();

    for (Warehouse__c warehouseRecord : records) {
      options.add(new FilterOption(warehouseRecord.Name, String.valueOf(warehouseRecord.Id)));
    }

    options.sort();
    return options;
  }

  public class InventoryStockBoardResponse {
    @AuraEnabled public List<InventoryStockRow> rows { get; set; }
    @AuraEnabled public List<FilterOption> warehouseOptions { get; set; }
    @AuraEnabled public List<FilterOption> productOptions { get; set; }
    @AuraEnabled public InventoryStockSummary summary { get; set; }
    @AuraEnabled public Datetime refreshedAt { get; set; }
  }

  public class InventoryStockSummary {
    @AuraEnabled public Integer totalCount { get; set; }
    @AuraEnabled public Integer noStockCount { get; set; }
    @AuraEnabled public Integer lowStockCount { get; set; }
    @AuraEnabled public Integer fullStockCount { get; set; }
    @AuraEnabled public Integer overstockCount { get; set; }
    @AuraEnabled public Integer healthyCount { get; set; }

    public InventoryStockSummary() {
      totalCount = 0;
      noStockCount = 0;
      lowStockCount = 0;
      fullStockCount = 0;
      overstockCount = 0;
      healthyCount = 0;
    }
  }

  public class InventoryStockRow {
    @AuraEnabled public String rowKey { get; set; }
    @AuraEnabled public Id productId { get; set; }
    @AuraEnabled public String productName { get; set; }
    @AuraEnabled public String sku { get; set; }
    @AuraEnabled public String productUrl { get; set; }
    @AuraEnabled public Id inventoryId { get; set; }
    @AuraEnabled public String inventoryName { get; set; }
    @AuraEnabled public String inventoryDisplayLabel { get; set; }
    @AuraEnabled public String inventoryUrl { get; set; }
    @AuraEnabled public Id warehouseId { get; set; }
    @AuraEnabled public String warehouseName { get; set; }
    @AuraEnabled public String warehouseLocation { get; set; }
    @AuraEnabled public String warehouseUrl { get; set; }
    @AuraEnabled public Decimal quantity { get; set; }
    @AuraEnabled public Decimal availableQty { get; set; }
    @AuraEnabled public Decimal reservedQty { get; set; }
    @AuraEnabled public Decimal reorderLevel { get; set; }
    @AuraEnabled public Decimal maxLevel { get; set; }
    @AuraEnabled public String stockStatus { get; set; }
    @AuraEnabled public String stockBucket { get; set; }
    @AuraEnabled public String stockTone { get; set; }
    @AuraEnabled public Boolean disableNavigation { get; set; }
    @AuraEnabled public Boolean isPlaceholder { get; set; }
  }

  public class FilterOption implements Comparable {
    @AuraEnabled public String label { get; set; }
    @AuraEnabled public String value { get; set; }

    public FilterOption(String labelValue, String valueValue) {
      label = labelValue;
      value = valueValue;
    }

    public Integer compareTo(Object other) {
      FilterOption otherOption = (FilterOption)other;
      return label == otherOption.label ? 0 : (label < otherOption.label ? -1 : 1);
    }
  }
}
