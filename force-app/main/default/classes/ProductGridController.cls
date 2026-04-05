public with sharing class ProductGridController {
  @AuraEnabled(cacheable=true)
  public static List<ProductGridWrapper> getOrderProducts(
    Id recordId,
    String objectApiName
  ) {
    List<ProductGridWrapper> products = new List<ProductGridWrapper>();

    if (recordId == null || String.isBlank(objectApiName)) {
      return products;
    }

    try {
      if (objectApiName == 'Purchase_Order__c') {
        // Get all PO Lines and their associated Products
        List<PO_Line__c> poLines = [
          SELECT
            Id,
            Product__c,
            Product__r.Id,
            Product__r.Name,
            Product__r.SKU__c,
            Product__r.Description__c,
            Product__r.Selling_Price__c,
            Product__r.Cost_Price__c,
            Product__r.Margin__c,
            Product__r.Category__c,
            Product__r.Unit_of_Measure__c,
            Product__r.Image__c,
            Product__r.Is_Active__c,
            Quantity__c,
            Unit_Price__c,
            Received_Qty__c
          FROM PO_Line__c
          WHERE Purchase_Order__c = :recordId AND Product__c != NULL
          WITH SECURITY_ENFORCED
          ORDER BY Product__r.Name ASC
        ];

        for (PO_Line__c poLine : poLines) {
          if (poLine.Product__c != null) {
            ProductGridWrapper wrapper = new ProductGridWrapper();
            wrapper.productId = poLine.Product__r.Id;
            wrapper.name = poLine.Product__r.Name;
            wrapper.sku = poLine.Product__r.SKU__c;
            wrapper.description = poLine.Product__r.Description__c;
            wrapper.price = poLine.Product__r.Selling_Price__c;
            wrapper.costPrice = poLine.Product__r.Cost_Price__c;
            wrapper.margin = poLine.Product__r.Margin__c;
            wrapper.category = poLine.Product__r.Category__c;
            wrapper.unitOfMeasure = poLine.Product__r.Unit_of_Measure__c;
            wrapper.imageHtml = poLine.Product__r.Image__c;
            wrapper.imageUrl = extractImageUrl(poLine.Product__r.Image__c);
            wrapper.isActive = poLine.Product__r.Is_Active__c;
            wrapper.quantity = poLine.Quantity__c;
            wrapper.unitPrice = poLine.Unit_Price__c;
            wrapper.receivedQty = poLine.Received_Qty__c;
            wrapper.lineItemId = poLine.Id;
            wrapper.lineType = 'PO_Line';

            products.add(wrapper);
          }
        }
      } else if (objectApiName == 'Warehouse__c') {
        // Get all Inventory records for this warehouse and their associated Products
        List<Inventory__c> inventoryRecords = [
          SELECT
            Id,
            Product__c,
            Product__r.Id,
            Product__r.Name,
            Product__r.SKU__c,
            Product__r.Description__c,
            Product__r.Selling_Price__c,
            Product__r.Cost_Price__c,
            Product__r.Margin__c,
            Product__r.Category__c,
            Product__r.Unit_of_Measure__c,
            Product__r.Image__c,
            Product__r.Is_Active__c,
            Quantity__c,
            Available_Qty__c,
            Reserved_Qty__c,
            Stock_Status__c
          FROM Inventory__c
          WHERE Warehouse__c = :recordId AND Product__c != NULL
          WITH SECURITY_ENFORCED
          ORDER BY Product__r.Name ASC
        ];

        for (Inventory__c invRecord : inventoryRecords) {
          if (invRecord.Product__c != null) {
            ProductGridWrapper wrapper = new ProductGridWrapper();
            wrapper.productId = invRecord.Product__r.Id;
            wrapper.name = invRecord.Product__r.Name;
            wrapper.sku = invRecord.Product__r.SKU__c;
            wrapper.description = invRecord.Product__r.Description__c;
            wrapper.price = invRecord.Product__r.Selling_Price__c;
            wrapper.costPrice = invRecord.Product__r.Cost_Price__c;
            wrapper.margin = invRecord.Product__r.Margin__c;
            wrapper.category = invRecord.Product__r.Category__c;
            wrapper.unitOfMeasure = invRecord.Product__r.Unit_of_Measure__c;
            wrapper.imageHtml = invRecord.Product__r.Image__c;
            wrapper.imageUrl = extractImageUrl(invRecord.Product__r.Image__c);
            wrapper.isActive = invRecord.Product__r.Is_Active__c;
            wrapper.quantity = invRecord.Quantity__c;
            wrapper.availableQty = invRecord.Available_Qty__c;
            wrapper.reservedQty = invRecord.Reserved_Qty__c;
            wrapper.stockStatus = invRecord.Stock_Status__c;
            wrapper.lineItemId = invRecord.Id;
            wrapper.lineType = 'Inventory';

            products.add(wrapper);
          }
        }
      } else if (objectApiName == 'Order__c') {
        // Get all Order Line Items and their associated Products
        List<Order_Line_Item__c> orderLines = [
          SELECT
            Id,
            Product__c,
            Product__r.Id,
            Product__r.Name,
            Product__r.SKU__c,
            Product__r.Description__c,
            Product__r.Selling_Price__c,
            Product__r.Cost_Price__c,
            Product__r.Margin__c,
            Product__r.Category__c,
            Product__r.Unit_of_Measure__c,
            Product__r.Image__c,
            Product__r.Is_Active__c,
            Quantity__c,
            Unit_Price_Live__c,
            Shipped_Qty__c
          FROM Order_Line_Item__c
          WHERE Order__c = :recordId AND Product__c != NULL
          WITH SECURITY_ENFORCED
          ORDER BY Product__r.Name ASC
        ];

        for (Order_Line_Item__c orderLine : orderLines) {
          if (orderLine.Product__c != null) {
            ProductGridWrapper wrapper = new ProductGridWrapper();
            wrapper.productId = orderLine.Product__r.Id;
            wrapper.name = orderLine.Product__r.Name;
            wrapper.sku = orderLine.Product__r.SKU__c;
            wrapper.description = orderLine.Product__r.Description__c;
            wrapper.price = orderLine.Product__r.Selling_Price__c;
            wrapper.costPrice = orderLine.Product__r.Cost_Price__c;
            wrapper.margin = orderLine.Product__r.Margin__c;
            wrapper.category = orderLine.Product__r.Category__c;
            wrapper.unitOfMeasure = orderLine.Product__r.Unit_of_Measure__c;
            wrapper.imageHtml = orderLine.Product__r.Image__c;
            wrapper.imageUrl = extractImageUrl(orderLine.Product__r.Image__c);
            wrapper.isActive = orderLine.Product__r.Is_Active__c;
            wrapper.quantity = orderLine.Quantity__c;
            wrapper.unitPrice = orderLine.Unit_Price_Live__c;
            wrapper.shippedQty = orderLine.Shipped_Qty__c;
            wrapper.lineItemId = orderLine.Id;
            wrapper.lineType = 'Order_Line_Item';

            products.add(wrapper);
          }
        }
      }
    } catch (Exception e) {
      throw new AuraHandledException(
        'Unable to load product data. Please contact your administrator if the issue persists.'
      );
    }

    // Handle deduplication based on context
    Map<Id, ProductGridWrapper> uniqueProducts = new Map<Id, ProductGridWrapper>();
    
    if (objectApiName == 'Warehouse__c') {
      // For warehouse: aggregate quantities across all inventory locations
      Map<Id, List<ProductGridWrapper>> productMap = new Map<Id, List<ProductGridWrapper>>();
      for (ProductGridWrapper product : products) {
        if (!productMap.containsKey(product.productId)) {
          productMap.put(product.productId, new List<ProductGridWrapper>());
        }
        productMap.get(product.productId).add(product);
      }
      
      // Aggregate quantities for each product
      for (Id prodId : productMap.keySet()) {
        List<ProductGridWrapper> productInventories = productMap.get(prodId);
        ProductGridWrapper aggregated = productInventories.get(0); // Base wrapper
        
        Decimal totalQuantity = 0;
        Decimal totalAvailableQty = 0;
        Decimal totalReservedQty = 0;
        
        for (ProductGridWrapper inv : productInventories) {
          totalQuantity += (inv.quantity != null ? inv.quantity : 0);
          totalAvailableQty += (inv.availableQty != null ? inv.availableQty : 0);
          totalReservedQty += (inv.reservedQty != null ? inv.reservedQty : 0);
        }
        
        aggregated.quantity = totalQuantity;
        aggregated.availableQty = totalAvailableQty;
        aggregated.reservedQty = totalReservedQty;
        aggregated.lineItemId = null; // Null since it's an aggregation
        
        uniqueProducts.put(prodId, aggregated);
      }
    } else {
      // For Purchase Orders & Orders: keep first occurrence only
      for (ProductGridWrapper product : products) {
        if (!uniqueProducts.containsKey(product.productId)) {
          uniqueProducts.put(product.productId, product);
        }
      }
    }

    return new List<ProductGridWrapper>(uniqueProducts.values());
  }

  private static String extractImageUrl(String imageHtml) {
    if (String.isBlank(imageHtml)) {
      return null;
    }

    imageHtml = imageHtml.trim();

    // Check for direct URLs
    if (
      imageHtml.startsWith('http://') ||
      imageHtml.startsWith('https://') ||
      imageHtml.startsWith('/sfc/') ||
      imageHtml.startsWith('/servlet/') ||
      imageHtml.startsWith('/file/')
    ) {
      return imageHtml.replace('&amp;', '&');
    }

    // Try to extract from img tag
    Integer startIdx = imageHtml.indexOf('src="');
    if (startIdx != -1) {
      startIdx += 5;
      Integer endIdx = imageHtml.indexOf('"', startIdx);
      if (endIdx != -1) {
        String url = imageHtml.substring(startIdx, endIdx);
        return url.replace('&amp;', '&');
      }
    }

    // Try to extract URL from href attribute
    startIdx = imageHtml.indexOf('href="');
    if (startIdx != -1) {
      startIdx += 6;
      Integer endIdx = imageHtml.indexOf('"', startIdx);
      if (endIdx != -1) {
        String url = imageHtml.substring(startIdx, endIdx);
        return url.replace('&amp;', '&');
      }
    }

    return null;
  }

  public class ProductGridWrapper {
    @AuraEnabled
    public Id productId;

    @AuraEnabled
    public String name;

    @AuraEnabled
    public String sku;

    @AuraEnabled
    public String description;

    @AuraEnabled
    public Decimal price;

    @AuraEnabled
    public Decimal costPrice;

    @AuraEnabled
    public Decimal margin;

    @AuraEnabled
    public String category;

    @AuraEnabled
    public String unitOfMeasure;

    @AuraEnabled
    public String imageHtml;

    @AuraEnabled
    public String imageUrl;

    @AuraEnabled
    public Boolean isActive;

    @AuraEnabled
    public Decimal quantity;

    @AuraEnabled
    public Decimal unitPrice;

    @AuraEnabled
    public Decimal receivedQty;

    @AuraEnabled
    public Decimal shippedQty;

    @AuraEnabled
    public Decimal availableQty;

    @AuraEnabled
    public Decimal reservedQty;

    @AuraEnabled
    public String stockStatus;

    @AuraEnabled
    public Id lineItemId;

    @AuraEnabled
    public String lineType;
  }
}
