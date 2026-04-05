/**
 * @description Controller for imsInventoryDetailView LWC
 * Provides detailed inventory information including product images and warehouse data
 */
public with sharing class InventoryDetailController {
  /**
   * @description Gets detailed inventory information with product and warehouse data
   * @param inventoryId The inventory record ID
   * @return InventoryDetailWrapper containing inventory, product, and warehouse information
   */
  @AuraEnabled(cacheable=false)
  public static InventoryDetailWrapper getInventoryDetails(Id inventoryId) {
    if (inventoryId == null) {
      throw new AuraHandledException('Inventory ID must be provided');
    }

    InventoryDetailWrapper wrapper = new InventoryDetailWrapper();

    try {
      // Query inventory with related product and warehouse
      Inventory__c inventory = [
        SELECT
          Id,
          Product__c,
          Product__r.Name,
          Product__r.Image__c,
          Warehouse__c,
          Warehouse__r.Name,
          Warehouse__r.Location__c,
          Quantity__c,
          Reserved_Qty__c,
          Reorder_Level__c
        FROM Inventory__c
        WHERE Id = :inventoryId
        WITH SECURITY_ENFORCED
        LIMIT 1
      ];

      if (inventory == null) {
        throw new AuraHandledException('Inventory record not found');
      }

      // Build wrapper
      wrapper.inventory = new InventoryInfo();
      wrapper.inventory.id = inventory.Id;
      wrapper.inventory.quantity = inventory.Quantity__c;
      wrapper.inventory.reservedQty = inventory.Reserved_Qty__c;
      wrapper.inventory.reorderLevel = inventory.Reorder_Level__c;

      wrapper.product = new ProductInfo();
      wrapper.product.productId = inventory.Product__c;
      wrapper.product.productName = inventory.Product__r.Name;
      
      // Extract and process image
      String imageUrl = extractImageUrl(inventory.Product__r.Image__c);
      wrapper.product.productImage = imageUrl;

      wrapper.warehouse = new WarehouseInfo();
      wrapper.warehouse.warehouseId = inventory.Warehouse__c;
      wrapper.warehouse.warehouseName = inventory.Warehouse__r.Name;
      wrapper.warehouse.location = inventory.Warehouse__r.Location__c;
    } catch (QueryException e) {
      throw new AuraHandledException(
        'Unable to retrieve inventory details for this record.'
      );
    }

    return wrapper;
  }



  /**
   * @description Extracts image URL from HTML field
   * Handles direct URLs, img src attributes, and various HTML formats
   * @param htmlContent The HTML content containing image
   * @return Clean image URL or null
   */
  private static String extractImageUrl(String htmlContent) {
    if (String.isBlank(htmlContent)) {
      return null;
    }

    String content = htmlContent.trim();
    
    // Check for direct image URL (http, https, /, /sfc/, /servlet/)
    if (content.startsWithIgnoreCase('http://') || 
        content.startsWithIgnoreCase('https://') ||
        content.startsWithIgnoreCase('/sfc/') ||
        content.startsWithIgnoreCase('/servlet/') ||
        content.startsWithIgnoreCase('/file/')) {
      return content;
    }

    // Check if it's HTML content with img tag
    if (content.indexOfIgnoreCase('<img') > -1) {
      // Look for src attribute
      Integer srcIdx = content.indexOfIgnoreCase('src=');
      if (srcIdx > -1) {
        Integer startIdx = srcIdx + 4;
        
        // Skip whitespace
        while (startIdx < content.length() && content.substring(startIdx, startIdx + 1) == ' ') {
          startIdx++;
        }
        
        // Check for quote character
        if (startIdx < content.length()) {
          String firstChar = content.substring(startIdx, startIdx + 1);
          if (firstChar == '"' || firstChar == '\'') {
            Integer endIdx = content.indexOf(firstChar, startIdx + 1);
            if (endIdx > -1) {
              String url = content.substring(startIdx + 1, endIdx);
              if (String.isNotBlank(url)) {
                return url;
              }
            }
          }
        }
      }
    }

    // Last resort: if content contains http or / anywhere, try to extract it
    if (content.indexOfIgnoreCase('http') > -1 || content.indexOf('/') > -1) {
      // Extract the first URL-like pattern
      Integer httpIdx = content.indexOfIgnoreCase('http');
      Integer slashIdx = content.indexOf('/');
      Integer startIdx = -1;
      
      if (httpIdx > -1 && (slashIdx == -1 || httpIdx < slashIdx)) {
        startIdx = httpIdx;
      } else if (slashIdx > -1 && (content.substring(slashIdx, slashIdx + 1).equals('/'))) {
        startIdx = slashIdx;
      }
      
      if (startIdx > -1) {
        // Find the end of the URL (space, quote, or angle bracket)
        Integer endIdx = startIdx;
        while (endIdx < content.length()) {
          String ch = content.substring(endIdx, endIdx + 1);
          if (ch == ' ' || ch == '"' || ch == '\'' || ch == '<' || ch == '>') {
            break;
          }
          endIdx++;
        }
        
        if (endIdx > startIdx) {
          String extracted = content.substring(startIdx, endIdx);
          if (extracted.length() > 0) {
            return extracted;
          }
        }
      }
    }

    return null;
  }

  /**
   * @description Wrapper class for inventory details response
   */
  public class InventoryDetailWrapper {
    @AuraEnabled
    public InventoryInfo inventory;

    @AuraEnabled
    public ProductInfo product;

    @AuraEnabled
    public WarehouseInfo warehouse;
  }

  /**
   * @description Wrapper class for inventory information
   */
  public class InventoryInfo {
    @AuraEnabled
    public Id id;

    @AuraEnabled
    public Decimal quantity;

    @AuraEnabled
    public Decimal reservedQty;

    @AuraEnabled
    public Decimal reorderLevel;
  }

  /**
   * @description Wrapper class for product information
   */
  public class ProductInfo {
    @AuraEnabled
    public Id productId;

    @AuraEnabled
    public String productName;

    @AuraEnabled
    public String productImage;
  }

  /**
   * @description Wrapper class for warehouse information
   */
  public class WarehouseInfo {
    @AuraEnabled
    public Id warehouseId;

    @AuraEnabled
    public String warehouseName;

    @AuraEnabled
    public String location;
  }
}
