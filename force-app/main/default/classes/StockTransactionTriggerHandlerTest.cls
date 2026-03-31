/**
 * @description Test class for StockTransactionTriggerHandler
 */
@isTest
public class StockTransactionTriggerHandlerTest {
    
    @testSetup
    static void setupTestData() {
        // Create test warehouse
        Warehouse__c warehouse = new Warehouse__c(
            Name = 'Test Warehouse',
            Location__c = 'Test Location'
        );
        insert warehouse;

        // Create test product
        Product__c product = new Product__c(
            Name = 'Test Product',
            SKU__c = 'SKU001',
            Category__c = 'Electronics',
            Selling_Price__c = 100,
            Cost_Price__c = 50
        );
        insert product;

        // Create test inventory
        Inventory__c inventory = new Inventory__c(
            Name = 'INV-001',
            Product__c = product.Id,
            Warehouse__c = warehouse.Id,
            Quantity__c = 100,
            Reorder_Level__c = 10
        );
        insert inventory;
    }

    @isTest
    static void testCreateStockTransaction() {
        Inventory__c inventory = [SELECT Id FROM Inventory__c LIMIT 1];

        Stock_Transaction__c txn = new Stock_Transaction__c(
            Name = 'TXN-001',
            Type__c = 'In',
            Inventory__c = inventory.Id,
            Quantity__c = 50,
            Performed_By__c = UserInfo.getUserId()
        );

        Test.startTest();
        insert txn;
        Test.stopTest();

        Stock_Transaction__c insertedTxn = [SELECT Id, Type__c FROM Stock_Transaction__c WHERE Id = :txn.Id];
        System.assertNotEquals(null, insertedTxn.Id);
        System.assertEquals('In', insertedTxn.Type__c);
    }

    @isTest
    static void testStockTransactionTriggersInventoryUpdate() {
        Inventory__c inventory = [SELECT Id, Quantity__c FROM Inventory__c LIMIT 1];
        Decimal initialQty = inventory.Quantity__c;

        Stock_Transaction__c txn = new Stock_Transaction__c(
            Name = 'TXN-INVENTORY-001',
            Type__c = 'In',
            Inventory__c = inventory.Id,
            Quantity__c = 50,
            Performed_By__c = UserInfo.getUserId()
        );

        Test.startTest();
        insert txn;
        Test.stopTest();

        Inventory__c updatedInv = [SELECT Quantity__c FROM Inventory__c WHERE Id = :inventory.Id];
        System.assertEquals(initialQty + 50, updatedInv.Quantity__c);
    }

    @isTest
    static void testMultipleTransactionsSequential() {
        Inventory__c inventory = [SELECT Id, Quantity__c FROM Inventory__c LIMIT 1];

        List<Stock_Transaction__c> transactions = new List<Stock_Transaction__c>();
        transactions.add(new Stock_Transaction__c(
            Name = 'TXN-SEQ-1',
            Type__c = 'In',
            Inventory__c = inventory.Id,
            Quantity__c = 30,
            Performed_By__c = UserInfo.getUserId()
        ));
        transactions.add(new Stock_Transaction__c(
            Name = 'TXN-SEQ-2',
            Type__c = 'Out',
            Inventory__c = inventory.Id,
            Quantity__c = 20,
            Performed_By__c = UserInfo.getUserId()
        ));

        Test.startTest();
        insert transactions;
        Test.stopTest();

        Inventory__c updatedInv = [SELECT Quantity__c FROM Inventory__c WHERE Id = :inventory.Id];
        System.assertEquals(110, updatedInv.Quantity__c); // 100 + 30 - 20
    }

    @isTest
    static void testTransferTransaction() {
        Warehouse__c warehouse2 = new Warehouse__c(Name = 'Warehouse 2');
        insert warehouse2;

        Inventory__c sourceInv = [SELECT Id, Product__c, Quantity__c FROM Inventory__c LIMIT 1];
        
        Inventory__c destInv = new Inventory__c(
            Name = 'INV-DEST',
            Product__c = sourceInv.Product__c,
            Warehouse__c = warehouse2.Id,
            Quantity__c = 50,
            Reorder_Level__c = 10
        );
        insert destInv;

        Stock_Transaction__c txn = new Stock_Transaction__c(
            Name = 'TXN-TRANSFER-001',
            Type__c = 'Transfer',
            Inventory__c = sourceInv.Id,
            Dest_Warehouse__c = warehouse2.Id,
            Quantity__c = 25,
            Performed_By__c = UserInfo.getUserId()
        );

        Test.startTest();
        insert txn;
        Test.stopTest();

        Inventory__c updatedSource = [SELECT Quantity__c FROM Inventory__c WHERE Id = :sourceInv.Id];
        System.assertEquals(75, updatedSource.Quantity__c);
    }

    @isTest
    static void testTransactionAuditTrail() {
        Inventory__c inventory = [SELECT Id FROM Inventory__c LIMIT 1];

        Stock_Transaction__c txn = new Stock_Transaction__c(
            Name = 'TXN-AUDIT-001',
            Type__c = 'In',
            Inventory__c = inventory.Id,
            Quantity__c = 50,
            Performed_By__c = UserInfo.getUserId()
        );

        Test.startTest();
        insert txn;
        Test.stopTest();

        Stock_Transaction__c result = [
            SELECT Performed_By__c, CreatedDate 
            FROM Stock_Transaction__c 
            WHERE Id = :txn.Id
        ];
        
        System.assertEquals(UserInfo.getUserId(), result.Performed_By__c);
        System.assertNotEquals(null, result.CreatedDate);
    }

    @isTest
    static void testNullQuantityHandling() {
        Inventory__c inventory = [SELECT Id, Quantity__c FROM Inventory__c LIMIT 1];
        Decimal initialQty = inventory.Quantity__c;

        Stock_Transaction__c txn = new Stock_Transaction__c(
            Name = 'TXN-NULL-001',
            Type__c = 'In',
            Inventory__c = inventory.Id,
            Quantity__c = null,
            Performed_By__c = UserInfo.getUserId()
        );

        Test.startTest();
        insert txn;
        Test.stopTest();

        Inventory__c updatedInv = [SELECT Quantity__c FROM Inventory__c WHERE Id = :inventory.Id];
        System.assertEquals(initialQty, updatedInv.Quantity__c);
    }

    @isTest
    static void testBatchTransactions() {
        Inventory__c inventory = [SELECT Id, Quantity__c FROM Inventory__c LIMIT 1];

        List<Stock_Transaction__c> transactions = new List<Stock_Transaction__c>();
        for (Integer i = 0; i < 10; i++) {
            transactions.add(new Stock_Transaction__c(
                Name = 'TXN-BATCH-' + i,
                Type__c = (Math.mod(i, 2) == 0) ? 'In' : 'Out',
                Inventory__c = inventory.Id,
                Quantity__c = 10,
                Performed_By__c = UserInfo.getUserId()
            ));
        }

        Test.startTest();
        insert transactions;
        Test.stopTest();

        List<Stock_Transaction__c> result = [SELECT Id FROM Stock_Transaction__c];
        System.assertEquals(10, result.size());
    }

    @isTest
    static void testNegativeQtyPrevention() {
        Inventory__c inventory = [SELECT Id, Quantity__c FROM Inventory__c LIMIT 1];

        Stock_Transaction__c txn = new Stock_Transaction__c(
            Name = 'TXN-NEG-001',
            Type__c = 'Out',
            Inventory__c = inventory.Id,
            Quantity__c = 500,
            Performed_By__c = UserInfo.getUserId()
        );

        Test.startTest();
        insert txn;
        Test.stopTest();

        Inventory__c updatedInv = [SELECT Quantity__c FROM Inventory__c WHERE Id = :inventory.Id];
        System.assert(updatedInv.Quantity__c >= 0, 'Quantity should never be negative');
    }
}
