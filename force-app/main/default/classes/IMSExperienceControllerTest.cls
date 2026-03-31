@IsTest
private class IMSExperienceControllerTest {

    @TestSetup
    static void setupData() {
        Warehouse__c warehouse = new Warehouse__c(Name = 'Dashboard Warehouse');
        insert warehouse;

        Product__c productRecord = new Product__c(
            Name = 'Grid Product',
            SKU__c = 'GRD-12345',
            Category__c = 'Finished',
            Unit_of_Measure__c = 'Each',
            Cost_Price__c = 50,
            Selling_Price__c = 90,
            Is_Active__c = true,
            Description__c = 'Sample product for UI tests.'
        );
        insert productRecord;

        Inventory__c inventoryRecord = new Inventory__c(
            Name = 'INV-GRID-1',
            Product__c = productRecord.Id,
            Warehouse__c = warehouse.Id,
            Quantity__c = 5,
            Reserved_Qty__c = 0,
            Reorder_Level__c = 10,
            Max_Level__c = 100
        );
        insert inventoryRecord;

        Stock_Transaction__c stockTransaction = new Stock_Transaction__c(
            Name = 'TXN-GRID-1',
            Inventory__c = inventoryRecord.Id,
            Quantity__c = 3,
            Type__c = 'In',
            Transaction_Date__c = Datetime.now(),
            Source_Warehouse__c = warehouse.Id
        );
        insert stockTransaction;

        Order__c orderRecord = new Order__c(
            Name = 'ORD-UI-1',
            Customer_Name__c = 'Apex Customer',
            Customer_Email__c = 'apex@example.com',
            Status__c = 'Draft',
            Order_Date__c = Date.today(),
            Warehouse__c = warehouse.Id
        );
        insert orderRecord;

        Invoice__c invoiceRecord = new Invoice__c(
            Name = 'INV-UI-1',
            Order__c = orderRecord.Id,
            Status__c = 'Draft',
            Amount__c = 120,
            Tax__c = 12,
            Due_Date__c = Date.today().addDays(15)
        );
        insert invoiceRecord;

        Purchase_Order__c purchaseOrder = new Purchase_Order__c(
            Name = 'PO-UI-1',
            Status__c = 'Draft',
            Warehouse__c = warehouse.Id,
            Order_Date__c = Date.today(),
            Expected_Date__c = Date.today().addDays(7)
        );
        insert purchaseOrder;
    }

    @IsTest
    static void testGetDashboardData() {
        Test.startTest();
        IMSExperienceController.DashboardData data = IMSExperienceController.getDashboardData();
        Test.stopTest();

        System.assertNotEquals(null, data, 'Dashboard data should be returned.');
        System.assert(data.activeProductCount > 0, 'Should show active products.');
        System.assert(data.warehouseCount > 0, 'Should show warehouses.');
        System.assert(data.lowStockCount > 0, 'Should detect low stock records.');
        System.assert(!data.recentTransactions.isEmpty(), 'Should include recent transactions.');
    }

    @IsTest
    static void testGetProductGridData() {
        Test.startTest();
        List<IMSExperienceController.ProductGridItem> products = IMSExperienceController.getProductGridData();
        Test.stopTest();

        System.assert(!products.isEmpty(), 'Product grid data should return rows.');
        System.assertEquals('GRD-12345', products[0].sku, 'Product SKU should match setup data.');
    }

    @IsTest
    static void testGetCustomerInteractionDataWithAndWithoutSearch() {
        Test.startTest();
        IMSExperienceController.CustomerInteractionData allData = IMSExperienceController.getCustomerInteractionData(null);
        IMSExperienceController.CustomerInteractionData filteredData = IMSExperienceController.getCustomerInteractionData('Apex');
        Test.stopTest();

        System.assert(!allData.orders.isEmpty(), 'Orders should be returned without search.');
        System.assert(!allData.invoices.isEmpty(), 'Invoices should be returned without search.');
        System.assert(!filteredData.orders.isEmpty(), 'Search should return matching customer orders.');
    }
}