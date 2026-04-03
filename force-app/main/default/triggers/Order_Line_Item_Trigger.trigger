trigger Order_Line_Item_Trigger on Order_Line_Item__c (before insert, before update, before delete, after insert, after update) {
    if (Trigger.isBefore && Trigger.isInsert) {
        OrderLineItemTriggerHandler.handleBeforeInsert(Trigger.new);
    }

    if (Trigger.isBefore && Trigger.isUpdate) {
        OrderLineItemTriggerHandler.handleBeforeUpdate(Trigger.new, Trigger.oldMap);
    }

    if (Trigger.isBefore && Trigger.isDelete) {
        OrderLineItemTriggerHandler.handleBeforeDelete(Trigger.old);
    }

    if (Trigger.isAfter && Trigger.isInsert) {
        OrderLineItemTriggerHandler.handleAfterInsert(Trigger.new);
    }

    if (Trigger.isAfter && Trigger.isUpdate) {
        OrderLineItemTriggerHandler.handleAfterUpdate(Trigger.new, Trigger.oldMap);
    }
}