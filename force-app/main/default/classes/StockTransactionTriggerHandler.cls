/**
 * @description Trigger handler entry point required by the system design.
 */
public with sharing class StockTransactionTriggerHandler {

    public static void handleAfterInsert(List<Stock_Transaction__c> newTransactions) {
        InventoryService.applyStockTransactions(newTransactions);
    }
}