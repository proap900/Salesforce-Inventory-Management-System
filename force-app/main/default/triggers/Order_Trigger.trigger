trigger Order_Trigger on Order__c (before delete) {
    if (Trigger.isBefore && Trigger.isDelete) {
        OrderTriggerHandler.handleBeforeDelete(Trigger.old);
    }
}
