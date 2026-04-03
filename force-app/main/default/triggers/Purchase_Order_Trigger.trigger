trigger Purchase_Order_Trigger on Purchase_Order__c (before insert, before update, before delete) {
    if (Trigger.isBefore && Trigger.isInsert) {
        ProcurementAutomationHandler.beforeInsertPurchaseOrders(Trigger.new);
    }

    if (Trigger.isBefore && Trigger.isUpdate) {
        ProcurementAutomationHandler.beforeUpdatePurchaseOrders(Trigger.new, Trigger.oldMap);
    }

    if (Trigger.isBefore && Trigger.isDelete) {
        ProcurementAutomationHandler.beforeDeletePurchaseOrders(Trigger.old);
    }
}