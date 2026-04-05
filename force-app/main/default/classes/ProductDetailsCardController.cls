public with sharing class ProductDetailsCardController {
  @AuraEnabled(cacheable=true)
  public static ProductDetailsWrapper getProductDetails(
    Id recordId,
    String objectApiName
  ) {
    if (recordId == null || String.isBlank(objectApiName)) {
      return null;
    }

    ProductDetailsWrapper result = new ProductDetailsWrapper();

    try {
      if (objectApiName == 'PO_Line__c') {
        // Handle Purchase Order Line Item
        List<PO_Line__c> poLines = [
          SELECT
            Id,
            Name,
            Product__c,
            Product__r.Name,
            Product__r.Description__c,
            Product__r.Selling_Price__c,
            Product__r.Cost_Price__c,
            Product__r.Image__c,
            Quantity__c,
            Unit_Price__c,
            Received_Qty__c,
            Purchase_Order__c,
            Purchase_Order__r.Name
          FROM PO_Line__c
          WHERE Id = :recordId
          WITH SECURITY_ENFORCED
          LIMIT 1
        ];

        if (!poLines.isEmpty()) {
          PO_Line__c poLine = poLines[0];
          result.recordName = poLine.Name;
          result.parentRecordName =
            poLine.Purchase_Order__r.Name != null
              ? poLine.Purchase_Order__r.Name
              : 'N/A';
          result.parentRecordId = poLine.Purchase_Order__c;
          result.quantity = poLine.Quantity__c;
          result.unitPrice = poLine.Unit_Price__c;
          result.receivedQty = poLine.Received_Qty__c;

          // Product details
          if (poLine.Product__c != null) {
            result.productId = poLine.Product__c;
            result.productName = poLine.Product__r.Name;
            result.productDescription = poLine.Product__r.Description__c;
            result.productPrice = poLine.Product__r.Selling_Price__c;
            result.productCost = poLine.Product__r.Cost_Price__c;

            // Handle image
            String imageHtml = poLine.Product__r.Image__c;
            if (String.isNotBlank(imageHtml)) {
              result.productImage = extractImageUrl(imageHtml);
            }
          }
        }
      } else if (objectApiName == 'Order_Line_Item__c') {
        // Handle Order Line Item
        List<Order_Line_Item__c> orderLines = [
          SELECT
            Id,
            Name,
            Product__c,
            Product__r.Name,
            Product__r.Description__c,
            Product__r.Selling_Price__c,
            Product__r.Cost_Price__c,
            Product__r.Image__c,
            Quantity__c,
            Shipped_Qty__c,
            Unit_Price__c,
            Order__c,
            Order__r.Order_Number__c
          FROM Order_Line_Item__c
          WHERE Id = :recordId
          WITH SECURITY_ENFORCED
          LIMIT 1
        ];

        if (!orderLines.isEmpty()) {
          Order_Line_Item__c orderLine = orderLines[0];
          result.recordName = orderLine.Name;
          result.parentRecordName =
            orderLine.Order__r.Order_Number__c != null
              ? orderLine.Order__r.Order_Number__c
              : 'N/A';
          result.parentRecordId = orderLine.Order__c;
          result.quantity = orderLine.Quantity__c;
          result.shippedQty = orderLine.Shipped_Qty__c;
          result.unitPrice = orderLine.Unit_Price__c;

          // Product details
          if (orderLine.Product__c != null) {
            result.productId = orderLine.Product__c;
            result.productName = orderLine.Product__r.Name;
            result.productDescription = orderLine.Product__r.Description__c;
            result.productPrice = orderLine.Product__r.Selling_Price__c;
            result.productCost = orderLine.Product__r.Cost_Price__c;

            // Handle image
            String imageHtml = orderLine.Product__r.Image__c;
            if (String.isNotBlank(imageHtml)) {
              result.productImage = extractImageUrl(imageHtml);
            }
          }
        }
      }
    } catch (Exception e) {
      result.error =
        'Unable to load product details. Please contact your administrator if the issue persists.';
    }

    return result;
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

    // Try to extract URL from within content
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

  public class ProductDetailsWrapper {
    @AuraEnabled
    public String recordName;

    @AuraEnabled
    public String parentRecordName;

    @AuraEnabled
    public Id parentRecordId;

    @AuraEnabled
    public Decimal quantity;

    @AuraEnabled
    public Decimal shippedQty;

    @AuraEnabled
    public Decimal receivedQty;

    @AuraEnabled
    public Decimal unitPrice;

    @AuraEnabled
    public Id productId;

    @AuraEnabled
    public String productName;

    @AuraEnabled
    public String productDescription;

    @AuraEnabled
    public Decimal productPrice;

    @AuraEnabled
    public Decimal productCost;

    @AuraEnabled
    public String productImage;

    @AuraEnabled
    public String error;
  }
}
