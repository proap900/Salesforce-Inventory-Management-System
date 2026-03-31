/**
 * @description Product trigger - Currently disabled as image handling is performed at UI layer by IMSUiRecordService
 */
trigger Product_Trigger on Product__c (before insert, before update) {
    // Image field normalization is handled by IMSUiRecordService.resolveImageUrl() at query time
    // No trigger logic needed
}