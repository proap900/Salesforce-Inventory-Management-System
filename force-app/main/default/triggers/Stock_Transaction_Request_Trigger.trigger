/**
 * @description Trigger on Stock_Transaction_Request__c object.
 * Controls manager-only approvals and creates final Stock_Transaction__c when approved.
 */
trigger Stock_Transaction_Request_Trigger on Stock_Transaction_Request__c (before insert, before update, after update) {
    if (Trigger.isBefore && Trigger.isInsert) {
        StockTransactionRequestTriggerHandler.handleBeforeInsert(Trigger.new);
    }

    if (Trigger.isBefore && Trigger.isUpdate) {
        StockTransactionRequestTriggerHandler.handleBeforeUpdate(Trigger.new, Trigger.oldMap);
    }

    if (Trigger.isAfter && Trigger.isUpdate) {
        StockTransactionRequestTriggerHandler.handleAfterUpdate(Trigger.new, Trigger.oldMap);
    }
}