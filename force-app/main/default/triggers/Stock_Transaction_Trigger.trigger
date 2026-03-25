/**
 * @description Trigger on Stock_Transaction__c object
 * Fires after insert to process inventory quantity updates
 */
trigger Stock_Transaction_Trigger on Stock_Transaction__c (after insert) {
    
    if (Trigger.isAfter && Trigger.isInsert) {
        StockTransactionTriggerHandler.handleAfterInsert(Trigger.new);
    }
}