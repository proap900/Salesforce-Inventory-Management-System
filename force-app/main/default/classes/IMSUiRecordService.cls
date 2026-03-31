public with sharing class IMSUiRecordService {
  private static final Set<String> ALLOWED_OBJECTS = new Set<String>{
    'Product__c',
    'Inventory__c',
    'Warehouse__c',
    'Purchase_Order__c',
    'PO_Line__c',
    'Supplier__c',
    'Order__c',
    'Order_Line_Item__c',
    'Invoice__c',
    'Stock_Transaction_Request__c',
    'Stock_Transaction__c'
  };

  private static final Map<String, List<String>> OBJECT_FIELDS = new Map<String, List<String>>{
    'Product__c' => new List<String>{
      'Name',
      'SKU__c',
      'Category__c',
      'Selling_Price__c',
      'Cost_Price__c',
      'Margin__c',
      'Description__c',
      'Unit_of_Measure__c',
      'Is_Active__c',
      'Image__c'
    },
    'Inventory__c' => new List<String>{
      'Name',
      'Product__c',
      'Warehouse__c',
      'Available_Qty__c',
      'Reorder_Level__c',
      'Stock_Status__c'
    },
    'Warehouse__c' => new List<String>{
      'Name',
      'Location__c',
      'Contact_Details__c'
    },
    'Purchase_Order__c' => new List<String>{
      'Name',
      'PO_Number__c',
      'Supplier__c',
      'Status__c',
      'Order_Date__c',
      'Expected_Date__c',
      'Total_Amount__c'
    },
    'PO_Line__c' => new List<String>{
      'Name',
      'Purchase_Order__c',
      'Product__c',
      'Quantity__c',
      'Unit_Price__c',
      'Received_Qty__c'
    },
    'Supplier__c' => new List<String>{
      'Name',
      'Email__c',
      'Phone__c',
      'Is_Active__c'
    },
    'Order__c' => new List<String>{
      'Name',
      'Order_Number__c',
      'Customer_Name__c',
      'Status__c',
      'Order_Date__c',
      'Total_Amount__c'
    },
    'Order_Line_Item__c' => new List<String>{
      'Name',
      'Order__c',
      'Product__c',
      'Quantity__c',
      'Unit_Price__c',
      'Line_Total__c',
      'Is_Fulfilled__c'
    },
    'Invoice__c' => new List<String>{
      'Name',
      'Invoice_Number__c',
      'Order__c',
      'Status__c',
      'Due_Date__c',
      'Total__c'
    },
    'Stock_Transaction_Request__c' => new List<String>{
      'Name',
      'Type__c',
      'Inventory__c',
      'Quantity__c',
      'Approval_Status__c',
      'Requested_Date__c'
    },
    'Stock_Transaction__c' => new List<String>{
      'Name',
      'Type__c',
      'Inventory__c',
      'Quantity__c',
      'Transaction_Date__c'
    }
  };

  public static List<Map<String, Object>> getObjectRecords(
    String objectApiName,
    Integer limitSize
  ) {
    if (
      String.isBlank(objectApiName) || !ALLOWED_OBJECTS.contains(objectApiName)
    ) {
      throw new AuraHandledException('Unsupported object: ' + objectApiName);
    }

    Integer safeLimit = (limitSize == null ||
      limitSize <= 0 ||
      limitSize > 200)
      ? 80
      : limitSize;
    List<String> fieldCandidates = OBJECT_FIELDS.containsKey(objectApiName)
      ? OBJECT_FIELDS.get(objectApiName)
      : new List<String>{ 'Name' };

    Map<String, Schema.SObjectType> globalMap = Schema.getGlobalDescribe();
    Map<String, Schema.SObjectField> fieldsMap = globalMap.get(objectApiName)
      .getDescribe()
      .fields.getMap();

    List<String> selectedFields = new List<String>{ 'Id' };
    for (String f : fieldCandidates) {
      if (fieldsMap.containsKey(f)) {
        selectedFields.add(f);
      }
    }

    if (!selectedFields.contains('Name') && fieldsMap.containsKey('Name')) {
      selectedFields.add(1, 'Name');
    }

    String soql =
      'SELECT ' +
      String.join(selectedFields, ',') +
      ' FROM ' +
      objectApiName +
      ' ORDER BY LastModifiedDate DESC LIMIT ' +
      safeLimit;

    List<SObject> records = Database.query(soql);
    List<Map<String, Object>> rows = new List<Map<String, Object>>();

    for (SObject rec : records) {
      Map<String, Object> row = new Map<String, Object>();
      for (String f : selectedFields) {
        row.put(f, rec.get(f));
      }
      rows.add(row);
    }

    return rows;
  }

  public static List<IMSUiController.ProductCardDTO> getProducts(
    Integer limitSize
  ) {
    Integer safeLimit = (limitSize == null ||
      limitSize <= 0 ||
      limitSize > 300)
      ? 120
      : limitSize;

    List<Product__c> products = [
      SELECT
        Id,
        Name,
        SKU__c,
        Selling_Price__c,
        Cost_Price__c,
        Category__c,
        Is_Active__c,
        Description__c,
        Unit_of_Measure__c,
        Image__c
      FROM Product__c
      ORDER BY LastModifiedDate DESC
      LIMIT :safeLimit
    ];

    Map<Id, String> fileImageUrls = getLinkedProductImageUrls(
      new Set<Id>(new Map<Id, Product__c>(products).keySet())
    );

    List<IMSUiController.ProductCardDTO> cards = new List<IMSUiController.ProductCardDTO>();
    for (Product__c p : products) {
      IMSUiController.ProductCardDTO dto = new IMSUiController.ProductCardDTO();
      dto.id = p.Id;
      dto.name = p.Name;
      dto.sku = p.SKU__c;
      dto.sellingPrice = p.Selling_Price__c;
      dto.costPrice = p.Cost_Price__c;
      dto.category = p.Category__c;
      dto.isActive = p.Is_Active__c;
      dto.description = p.Description__c;
      dto.unitOfMeasure = p.Unit_of_Measure__c;
      dto.imageUrl = resolveImageUrl(p.Image__c, fileImageUrls.get(p.Id));
      cards.add(dto);
    }

    return cards;
  }

  private static Map<Id, String> getLinkedProductImageUrls(Set<Id> productIds) {
    Map<Id, String> results = new Map<Id, String>();
    if (productIds == null || productIds.isEmpty()) {
      return results;
    }

    List<ContentDocumentLink> links = [
      SELECT LinkedEntityId, ContentDocument.LatestPublishedVersionId
      FROM ContentDocumentLink
      WHERE LinkedEntityId IN :productIds
      ORDER BY SystemModstamp DESC
    ];

    for (ContentDocumentLink link : links) {
      if (
        !results.containsKey(link.LinkedEntityId) &&
        link.ContentDocument != null &&
        link.ContentDocument.LatestPublishedVersionId != null
      ) {
        results.put(
          link.LinkedEntityId,
          '/sfc/servlet.shepherd/version/download/' +
          link.ContentDocument.LatestPublishedVersionId
        );
      }
    }

    return results;
  }

  private static String resolveImageUrl(
    String imageFieldValue,
    String linkedFileUrl
  ) {
    if (!String.isBlank(imageFieldValue)) {
      String trimmed = imageFieldValue.trim();
      String extractedSrc = extractImageSrcFromHtml(trimmed);
      if (!String.isBlank(extractedSrc)) {
        trimmed = extractedSrc.trim();
      }

      if (
        trimmed.startsWith('http://') ||
        trimmed.startsWith('https://') ||
        trimmed.startsWith('/sfc/') ||
        trimmed.startsWith('/resource/') ||
        trimmed.startsWith('data:image/')
      ) {
        return trimmed;
      }

      String idBasedUrl = resolveIdBasedImageUrl(trimmed);
      if (!String.isBlank(idBasedUrl)) {
        return idBasedUrl;
      }
    }

    return String.isBlank(linkedFileUrl) ? null : linkedFileUrl;
  }

  private static String extractImageSrcFromHtml(String rawValue) {
    if (String.isBlank(rawValue)) {
      return null;
    }

    String lower = rawValue.toLowerCase();
    Integer srcIdx = lower.indexOf('src=');
    if (srcIdx < 0) {
      return null;
    }

    Integer valueStart = srcIdx + 4;
    if (valueStart >= rawValue.length()) {
      return null;
    }

    String quoteChar = rawValue.substring(valueStart, valueStart + 1);
    if (quoteChar == '"' || quoteChar == '\'') {
      Integer valueEnd = rawValue.indexOf(quoteChar, valueStart + 1);
      if (valueEnd > valueStart + 1) {
        return rawValue.substring(valueStart + 1, valueEnd);
      }
      return null;
    }

    Integer endSpace = rawValue.indexOf(' ', valueStart);
    Integer endTag = rawValue.indexOf('>', valueStart);
    Integer valueEndNoQuote;
    if (endSpace < 0) {
      valueEndNoQuote = endTag;
    } else if (endTag < 0) {
      valueEndNoQuote = endSpace;
    } else {
      valueEndNoQuote = Math.min(endSpace, endTag);
    }

    if (valueEndNoQuote > valueStart) {
      return rawValue.substring(valueStart, valueEndNoQuote);
    }

    return rawValue.substring(valueStart);
  }

  private static String resolveIdBasedImageUrl(String maybeId) {
    if (
      String.isBlank(maybeId) ||
      (maybeId.length() != 15 &&
      maybeId.length() != 18)
    ) {
      return null;
    }

    String prefix = maybeId.substring(0, 3);
    if (prefix == '068') {
      return '/sfc/servlet.shepherd/version/download/' + maybeId;
    }
    if (prefix == '069') {
      return '/sfc/servlet.shepherd/document/download/' + maybeId;
    }

    return '/sfc/servlet.shepherd/document/download/' + maybeId;
  }
}
