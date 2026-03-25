trigger Order_Line_Item_Trigger on Order_Line_Item__c (after insert) {
    OrderLineItemTriggerHandler.handleAfterInsert(Trigger.new);
}