/**
 * @description Service class for handling order and shipping operations
 */
public with sharing class IMSOrderService {
    
    /**
     * @description Updates the shipped quantity for an order line item
     * Validates that shipped qty <= ordered qty and auto-fulfills when equal
     */
    @AuraEnabled(cacheable=false)
    public static IMSOrderService.ShippingUpdateResult updateShippedQuantity(Id lineItemId, Decimal newShippedQty) {
        ShippingUpdateResult result = new ShippingUpdateResult();
        
        try {
            Order_Line_Item__c lineItem = [
                SELECT Id, Quantity__c, Shipped_Qty__c, Is_Fulfilled__c, Order__c, Product__r.Name
                FROM Order_Line_Item__c
                WHERE Id = :lineItemId
                LIMIT 1
            ];
            
            if (lineItem == null) {
                result.success = false;
                result.message = 'Order Line Item not found.';
                return result;
            }
            
            if (newShippedQty < 0) {
                result.success = false;
                result.message = 'Shipped quantity cannot be negative.';
                return result;
            }
            
            if (lineItem.Quantity__c == null || newShippedQty > lineItem.Quantity__c) {
                result.success = false;
                result.message = 'Shipped quantity cannot exceed ordered quantity (' + lineItem.Quantity__c + ').';
                return result;
            }
            
            // Update the line item shipped quantity
            // Note: Is_Fulfilled__c is automatically calculated by formula: Shipped_Qty__c >= Quantity__c
            lineItem.Shipped_Qty__c = newShippedQty;
            
            update lineItem;
            
            result.success = true;
            result.message = 'Shipped quantity updated successfully.';
            result.lineItemId = lineItemId;
            result.newShippedQty = newShippedQty;
            result.isFulfilled = newShippedQty >= lineItem.Quantity__c;
            
        } catch (Exception e) {
            result.success = false;
            result.message = 'Error updating shipped quantity: ' + e.getMessage();
        }
        
        return result;
    }
    
    /**
     * @description Increments shipped quantity by 1
     */
    @AuraEnabled(cacheable=false)
    public static IMSOrderService.ShippingUpdateResult incrementShippedQuantity(Id lineItemId) {
        Order_Line_Item__c lineItem = [
            SELECT Id, Quantity__c, Shipped_Qty__c
            FROM Order_Line_Item__c
            WHERE Id = :lineItemId
            LIMIT 1
        ];
        
        Decimal currentQty = lineItem.Shipped_Qty__c == null ? 0 : lineItem.Shipped_Qty__c;
        return updateShippedQuantity(lineItemId, currentQty + 1);
    }
    
    /**
     * @description Decrements shipped quantity by 1
     */
    @AuraEnabled(cacheable=false)
    public static IMSOrderService.ShippingUpdateResult decrementShippedQuantity(Id lineItemId) {
        Order_Line_Item__c lineItem = [
            SELECT Id, Quantity__c, Shipped_Qty__c
            FROM Order_Line_Item__c
            WHERE Id = :lineItemId
            LIMIT 1
        ];
        
        Decimal currentQty = lineItem.Shipped_Qty__c == null ? 0 : lineItem.Shipped_Qty__c;
        if (currentQty > 0) {
            return updateShippedQuantity(lineItemId, currentQty - 1);
        }
        
        ShippingUpdateResult result = new ShippingUpdateResult();
        result.success = false;
        result.message = 'Shipped quantity is already 0 and cannot be decremented further.';
        return result;
    }
    
    /**
     * @description Fetches all order line items for a given order with shipping details
     */
    @AuraEnabled(cacheable=true)
    public static List<Order_Line_Item__c> getOrderLineItems(Id orderId) {
        return [
            SELECT Id, Name, Order__c, Product__c, Product__r.Name, Quantity__c, 
                   Shipped_Qty__c, Is_Fulfilled__c, Unit_Price_Live__c, Line_Total__c
            FROM Order_Line_Item__c
            WHERE Order__c = :orderId
            ORDER BY CreatedDate ASC
        ];
    }
    
    /**
     * @description Fetches open order line items (not yet fully fulfilled) across all orders
     */
    @AuraEnabled(cacheable=true)
    public static List<Order_Line_Item__c> getOpenOrderLineItems() {
        return [
            SELECT Id, Name, Order__c, Order__r.Name, Product__c, Product__r.Name, 
                   Quantity__c, Shipped_Qty__c, Is_Fulfilled__c
            FROM Order_Line_Item__c
            WHERE Is_Fulfilled__c = false
            ORDER BY Order__r.CreatedDate DESC, CreatedDate ASC
        ];
    }
    
    /**
     * @description Result wrapper class for shipping update operations
     */
    public class ShippingUpdateResult {
        @AuraEnabled public Boolean success { get; set; }
        @AuraEnabled public String message { get; set; }
        @AuraEnabled public Id lineItemId { get; set; }
        @AuraEnabled public Decimal newShippedQty { get; set; }
        @AuraEnabled public Boolean isFulfilled { get; set; }
    }
}