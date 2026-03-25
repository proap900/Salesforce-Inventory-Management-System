@IsTest(SeeAllData=true)
private class ProcurementAutomationHandlerTest {
    @IsTest
    static void testStatusTransitionAndApprovalStamp() {
        Supplier__c supplier = createSupplier();
        Warehouse__c warehouse = createWarehouse();

        Purchase_Order__c po = createPurchaseOrder(supplier.Id, warehouse.Id);

        Test.startTest();
        Purchase_Order__c invalidJump = new Purchase_Order__c(Id = po.Id, Status__c = 'Received');
        Database.SaveResult invalidResult = Database.update(invalidJump, false);
        Test.stopTest();

        System.assertEquals(false, invalidResult.isSuccess(), 'Draft -> Received must be blocked.');
        System.assert(
            invalidResult.getErrors()[0].getMessage().contains('Invalid status transition'),
            'Expected invalid transition error.'
        );

        update new Purchase_Order__c(Id = po.Id, Status__c = 'Submitted');
        update new Purchase_Order__c(Id = po.Id, Status__c = 'Approved');

        Purchase_Order__c approvedPo = [
            SELECT Status__c, Approved_By__c, Approved_Date__c
            FROM Purchase_Order__c
            WHERE Id = :po.Id
            LIMIT 1
        ];

        System.assertEquals('Approved', approvedPo.Status__c, 'PO should be Approved.');
        System.assertNotEquals(null, approvedPo.Approved_By__c, 'Approved By should be auto-stamped.');
        System.assertNotEquals(null, approvedPo.Approved_Date__c, 'Approved Date should be auto-stamped.');
    }

    @IsTest
    static void testReceivedRequiresAllLinesAndCreatesTransactions() {
        Supplier__c supplier = createSupplier();
        Inventory__c inventory = getInventoryFixture();

        Purchase_Order__c po = createPurchaseOrder(supplier.Id, inventory.Warehouse__c);
        update new Purchase_Order__c(Id = po.Id, Status__c = 'Submitted');
        update new Purchase_Order__c(Id = po.Id, Status__c = 'Approved');

        PO_Line__c line = createPoLine(po.Id, inventory.Product__c, 10, 25);
        DateTime marker = System.now();

        Test.startTest();
        update new PO_Line__c(Id = line.Id, Received_Qty__c = 5);
        Test.stopTest();

        Database.SaveResult blockedReceived = Database.update(
            new Purchase_Order__c(Id = po.Id, Status__c = 'Received'),
            false
        );
        System.assertEquals(false, blockedReceived.isSuccess(), 'PO should not be Received when lines are partial.');
        System.assert(
            blockedReceived.getErrors()[0].getMessage().contains('fully received'),
            'Expected full receipt guardrail error.'
        );

        update new PO_Line__c(Id = line.Id, Received_Qty__c = 10);
        update new Purchase_Order__c(Id = po.Id, Status__c = 'Received');

        Purchase_Order__c receivedPo = [
            SELECT Status__c, Total_Ordered_Qty__c, Total_Received_Qty__c
            FROM Purchase_Order__c
            WHERE Id = :po.Id
            LIMIT 1
        ];

        System.assertEquals('Received', receivedPo.Status__c, 'PO should move to Received when all lines are complete.');
        System.assertEquals(10, receivedPo.Total_Ordered_Qty__c, 'Ordered total should be 10.');
        System.assertEquals(10, receivedPo.Total_Received_Qty__c, 'Received total should be 10.');

        List<Stock_Transaction__c> txns = [
            SELECT Quantity__c, Type__c, Inventory__c
            FROM Stock_Transaction__c
            WHERE Inventory__c = :inventory.Id
                AND Type__c = 'In'
                AND CreatedDate >= :marker
            ORDER BY CreatedDate ASC
        ];

        System.assertEquals(2, txns.size(), 'Two receipt increments should create two transactions.');
        System.assertEquals('In', txns[0].Type__c, 'Transactions must be stock-in.');
        System.assertEquals(5, txns[0].Quantity__c, 'First delta should be 5.');
        System.assertEquals(5, txns[1].Quantity__c, 'Second delta should be 5.');
    }

    @IsTest
    static void testStockTransactionDeltaOnlyOnIncrease() {
        Supplier__c supplier = createSupplier();
        Inventory__c inventory = getInventoryFixture();

        Purchase_Order__c po = createPurchaseOrder(supplier.Id, inventory.Warehouse__c);
        update new Purchase_Order__c(Id = po.Id, Status__c = 'Submitted');
        update new Purchase_Order__c(Id = po.Id, Status__c = 'Approved');

        PO_Line__c line = createPoLine(po.Id, inventory.Product__c, 10, 20);
        DateTime marker = System.now();

        Test.startTest();
        update new PO_Line__c(Id = line.Id, Received_Qty__c = 4);
        update new PO_Line__c(Id = line.Id, Received_Qty__c = 7);
        update new PO_Line__c(Id = line.Id, Received_Qty__c = 7);
        Test.stopTest();

        List<Stock_Transaction__c> txns = [
            SELECT Quantity__c, Type__c
            FROM Stock_Transaction__c
            WHERE Inventory__c = :inventory.Id
                AND Type__c = 'In'
                AND CreatedDate >= :marker
            ORDER BY CreatedDate ASC
        ];

        System.assertEquals(2, txns.size(), 'Only increased received qty should create transactions.');
        System.assertEquals(4, txns[0].Quantity__c, 'First increase should post 4.');
        System.assertEquals(3, txns[1].Quantity__c, 'Second increase should post delta 3.');
    }

    @IsTest
    static void testReceivedQtyCannotBeReducedAfterPosting() {
        Supplier__c supplier = createSupplier();
        Inventory__c inventory = getInventoryFixture();

        Purchase_Order__c po = createPurchaseOrder(supplier.Id, inventory.Warehouse__c);
        update new Purchase_Order__c(Id = po.Id, Status__c = 'Submitted');
        update new Purchase_Order__c(Id = po.Id, Status__c = 'Approved');

        PO_Line__c line = createPoLine(po.Id, inventory.Product__c, 10, 20);
        update new PO_Line__c(Id = line.Id, Received_Qty__c = 6);

        Database.SaveResult rollbackResult = Database.update(
            new PO_Line__c(Id = line.Id, Received_Qty__c = 3),
            false
        );

        System.assertEquals(false, rollbackResult.isSuccess(), 'Received Qty rollback must be blocked.');
        System.assert(
            rollbackResult.getErrors()[0].getMessage().contains('cannot be reduced'),
            'Expected rollback prevention error message.'
        );
    }

    @IsTest
    static void testAutoCreatesInventoryForMultipleProductsOnReceipt() {
        Supplier__c supplier = createSupplier();
        Inventory__c fixtureInventory = getInventoryFixture();

        Product__c productA = createProduct('Auto Product A ' + String.valueOf(DateTime.now().getTime()));
        Product__c productB = createProduct('Auto Product B ' + String.valueOf(DateTime.now().getTime()));

        Purchase_Order__c po = createPurchaseOrder(supplier.Id, fixtureInventory.Warehouse__c);
        update new Purchase_Order__c(Id = po.Id, Status__c = 'Submitted');
        update new Purchase_Order__c(Id = po.Id, Status__c = 'Approved');

        PO_Line__c lineA = createPoLine(po.Id, productA.Id, 8, 15);
        PO_Line__c lineB = createPoLine(po.Id, productB.Id, 5, 20);
        DateTime marker = System.now();

        Test.startTest();
        update new PO_Line__c(Id = lineA.Id, Received_Qty__c = 8);
        update new PO_Line__c(Id = lineB.Id, Received_Qty__c = 5);
        Test.stopTest();

        List<Inventory__c> createdInventory = [
            SELECT Id, Product__c, Warehouse__c
            FROM Inventory__c
            WHERE Warehouse__c = :fixtureInventory.Warehouse__c
                AND Product__c IN :new Set<Id>{productA.Id, productB.Id}
        ];

        System.assertEquals(2, createdInventory.size(), 'One inventory row per product should be auto-created.');

        Set<Id> createdInventoryIds = new Set<Id>();
        for (Inventory__c inv : createdInventory) {
            createdInventoryIds.add(inv.Id);
        }

        List<Stock_Transaction__c> txns = [
            SELECT Quantity__c, Type__c, Inventory__c
            FROM Stock_Transaction__c
            WHERE Inventory__c IN :createdInventoryIds
                AND Type__c = 'In'
                AND CreatedDate >= :marker
        ];

        System.assertEquals(2, txns.size(), 'Each product receipt should create one stock-in transaction.');
    }

    @IsTest
    static void testReceiptRecalculatesProductCostAndSellingPrice() {
        Supplier__c supplier = createSupplier();
        Warehouse__c warehouse = createWarehouse();
        Product__c product = createProduct('Pricing Test Product ' + String.valueOf(DateTime.now().getTime()));

        insert new Inventory__c(
            Name = 'INV-BASE-' + String.valueOf(DateTime.now().getTime()),
            Product__c = product.Id,
            Warehouse__c = warehouse.Id,
            Quantity__c = 20,
            Reserved_Qty__c = 0
        );

        Purchase_Order__c po = createPurchaseOrder(supplier.Id, warehouse.Id);
        update new Purchase_Order__c(Id = po.Id, Status__c = 'Submitted');
        update new Purchase_Order__c(Id = po.Id, Status__c = 'Approved');

        PO_Line__c line = createPoLine(po.Id, product.Id, 10, 20);

        Test.startTest();
        update new PO_Line__c(Id = line.Id, Received_Qty__c = 10);
        Test.stopTest();

        Product__c refreshedProduct = [
            SELECT Cost_Price__c, Selling_Price__c
            FROM Product__c
            WHERE Id = :product.Id
            LIMIT 1
        ];

        // Weighted average: ((20 * 10) + (10 * 20)) / (20 + 10) = 13.33
        System.assertEquals(13.33, refreshedProduct.Cost_Price__c, 'Cost price should move to weighted average cost.');
        // Selling price with 30% gross margin target: 13.33 / 0.70 = 19.04
        System.assertEquals(19.04, refreshedProduct.Selling_Price__c, 'Selling price should reflect target gross-margin pricing.');
    }

    private static Supplier__c createSupplier() {
        Supplier__c supplier = new Supplier__c(
            Name = 'Test Supplier',
            Contact_Person__c = 'Test Contact',
            Email__c = 'supplier@example.com',
            Phone__c = '1234567890',
            Is_Active__c = true
        );
        insert supplier;
        return supplier;
    }

    private static Warehouse__c createWarehouse() {
        Warehouse__c warehouse = new Warehouse__c(
            Name = 'Test Warehouse',
            Is_Active__c = true
        );
        insert warehouse;
        return warehouse;
    }

    private static Purchase_Order__c createPurchaseOrder(Id supplierId, Id warehouseId) {
        Purchase_Order__c po = new Purchase_Order__c(
            Name = 'Test PO',
            Supplier__c = supplierId,
            Warehouse__c = warehouseId,
            Order_Date__c = Date.today(),
            Expected_Date__c = Date.today().addDays(3),
            Status__c = 'Draft'
        );
        insert po;
        return po;
    }

    private static Product__c createProduct(String nameValue) {
        Product__c product = new Product__c(
            Name = nameValue,
            Cost_Price__c = 10,
            Selling_Price__c = 15,
            Is_Active__c = true
        );
        insert product;
        return product;
    }

    private static PO_Line__c createPoLine(Id poId, Id productId, Decimal qty, Decimal unitPrice) {
        PO_Line__c line = new PO_Line__c(
            Name = 'Test PO Line ' + String.valueOf(DateTime.now().getTime()),
            Purchase_Order__c = poId,
            Product__c = productId,
            Quantity__c = qty,
            Unit_Price__c = unitPrice,
            Received_Qty__c = 0
        );
        insert line;
        return line;
    }

    private static Inventory__c getInventoryFixture() {
        List<Inventory__c> invRows = [
            SELECT Id, Product__c, Warehouse__c
            FROM Inventory__c
            WHERE Product__c != null
                AND Warehouse__c != null
            LIMIT 1
        ];

        System.assert(!invRows.isEmpty(), 'At least one Inventory record with Product and Warehouse is required in this org for SeeAllData tests.');
        return invRows[0];
    }
}
