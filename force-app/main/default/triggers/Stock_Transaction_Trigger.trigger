/**
 * @description Trigger on Stock_Transaction__c object
 * Fires before insert to validate transfer logic
 * Fires after insert to process inventory quantity updates
 */
trigger Stock_Transaction_Trigger on Stock_Transaction__c (before insert, after insert) {
    
    if (Trigger.isBefore && Trigger.isInsert) {
        StockTransactionTriggerHandler.handleBeforeInsert(Trigger.new);
    }

    if (Trigger.isAfter && Trigger.isInsert) {
        StockTransactionTriggerHandler.handleAfterInsert(Trigger.new);
    }
}