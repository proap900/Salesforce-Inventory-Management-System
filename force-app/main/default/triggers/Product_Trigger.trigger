trigger Product_Trigger on Product__c (before insert, before update) {
    ProductImageFieldHandler.normalizeImageField(Trigger.new);
}