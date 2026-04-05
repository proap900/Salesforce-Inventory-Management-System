/**
 * @description Controller for imsProductInventoryView LWC
 * Provides inventory data for a product across all warehouses
 */
public with sharing class ProductInventoryController {
  /**
   * @description Gets all inventory records for a product across warehouses
   * @param productId The product ID to get inventory for
   * @return List of inventory records with warehouse information
   */
  @AuraEnabled(cacheable=true)
  public static List<InventoryWrapper> getProductInventories(Id productId) {
    if (productId == null) {
      throw new AuraHandledException('Product ID must be provided');
    }

    List<InventoryWrapper> inventoryWrappers = new List<InventoryWrapper>();

    try {
      // Query inventory records with related warehouse information
      List<Inventory__c> inventories = [
        SELECT
          Id,
          Product__c,
          Product__r.Name,
          Warehouse__c,
          Warehouse__r.Name,
          Quantity__c,
          Reserved_Qty__c,
          Available_Qty__c,
          Reorder_Level__c,
          Max_Level__c,
          Stock_Status__c
        FROM Inventory__c
        WHERE Product__c = :productId
        WITH SECURITY_ENFORCED
        ORDER BY Warehouse__r.Name ASC
      ];

      // Convert to wrapper objects
      for (Inventory__c inv : inventories) {
        InventoryWrapper wrapper = new InventoryWrapper();
        wrapper.Id = inv.Id;
        wrapper.productId = inv.Product__c;
        wrapper.productName = inv.Product__r.Name;
        wrapper.warehouseId = inv.Warehouse__c;
        wrapper.warehouseName = inv.Warehouse__r.Name;
        wrapper.quantity = inv.Quantity__c;
        wrapper.reservedQty = inv.Reserved_Qty__c;
        wrapper.availableQty = inv.Available_Qty__c;
        wrapper.reorderLevel = inv.Reorder_Level__c;
        wrapper.maxLevel = inv.Max_Level__c;
        wrapper.stockStatus = inv.Stock_Status__c;

        inventoryWrappers.add(wrapper);
      }
    } catch (QueryException e) {
      throw new AuraHandledException(
        'Unable to retrieve inventory details for this product.'
      );
    }

    return inventoryWrappers;
  }

  /**
   * @description Wrapper class for inventory data
   */
  public class InventoryWrapper {
    @AuraEnabled
    public Id Id;

    @AuraEnabled
    public Id productId;

    @AuraEnabled
    public String productName;

    @AuraEnabled
    public Id warehouseId;

    @AuraEnabled
    public String warehouseName;

    @AuraEnabled
    public Decimal quantity;

    @AuraEnabled
    public Decimal reservedQty;

    @AuraEnabled
    public Decimal availableQty;

    @AuraEnabled
    public Decimal reorderLevel;

    @AuraEnabled
    public Decimal maxLevel;

    @AuraEnabled
    public String stockStatus;
  }
}
