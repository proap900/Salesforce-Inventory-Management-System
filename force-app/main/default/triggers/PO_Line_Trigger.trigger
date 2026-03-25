trigger PO_Line_Trigger on PO_Line__c (before insert, before update, after update) {
    if (Trigger.isBefore && Trigger.isInsert) {
        ProcurementAutomationHandler.beforeInsertPoLines(Trigger.new);
    }

    if (Trigger.isBefore && Trigger.isUpdate) {
        ProcurementAutomationHandler.beforeUpdatePoLines(Trigger.new, Trigger.oldMap);
    }

    if (Trigger.isAfter && Trigger.isUpdate) {
        ProcurementAutomationHandler.afterUpdatePoLines(Trigger.new, Trigger.oldMap);
    }
}
