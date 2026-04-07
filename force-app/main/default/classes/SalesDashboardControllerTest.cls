@isTest
private class SalesDashboardControllerTest {
  private static Warehouse__c createWarehouse(String name) {
    Warehouse__c warehouseRecord = new Warehouse__c(
      Name = name,
      Is_Active__c = true,
      Capacity__c = 1000,
      Location__c = 'Pune'
    );
    insert warehouseRecord;
    return warehouseRecord;
  }

  private static Product__c createProduct(String name, String sku, Decimal sellingPrice) {
    Product__c productRecord = new Product__c(
      Name = name,
      SKU__c = sku,
      Selling_Price__c = sellingPrice,
      Cost_Price__c = sellingPrice / 2,
      Category__c = 'Finished',
      Unit_of_Measure__c = 'Each',
      Is_Active__c = true
    );
    insert productRecord;
    return productRecord;
  }

  private static Inventory__c createInventory(
    Id productId,
    Id warehouseId,
    Decimal quantityValue,
    Decimal reservedQtyValue,
    Decimal reorderLevelValue,
    Decimal maxLevelValue
  ) {
    Inventory__c inventoryRecord = new Inventory__c(
      Product__c = productId,
      Warehouse__c = warehouseId,
      Quantity__c = quantityValue,
      Reserved_Qty__c = reservedQtyValue,
      Reorder_Level__c = reorderLevelValue,
      Max_Level__c = maxLevelValue,
      Last_Count_Date__c = Date.today()
    );
    insert inventoryRecord;
    return inventoryRecord;
  }

  private static Order__c createOrder(
    Id warehouseId,
    String customerName,
    Date orderDate,
    String statusValue,
    Boolean invoiceGenerated
  ) {
    Order__c orderRecord = new Order__c(
      Customer_Name__c = customerName,
      Customer_Email__c = customerName.toLowerCase().replace(' ', '.') + '@example.com',
      Warehouse__c = warehouseId,
      Order_Date__c = orderDate,
      Shipping_Address__c = '12 Market Road',
      Shipping_City__c = 'Pune',
      Shipping_State__c = 'MH',
      Shipping_Country__c = 'India',
      Shipping_Postal_Code__c = '411001',
      Shipping_Method__c = 'Ground',
      Status__c = statusValue,
      Invoice_Generated__c = invoiceGenerated
    );
    insert orderRecord;
    return orderRecord;
  }

  private static void createOrderLine(
    Id orderId,
    Id productId,
    Decimal quantity,
    Decimal unitPrice,
    Decimal shippedQty
  ) {
    insert new Order_Line_Item__c(
      Order__c = orderId,
      Product__c = productId,
      Quantity__c = quantity,
      Unit_Price__c = unitPrice,
      Shipped_Qty__c = shippedQty
    );
  }

  private static Invoice__c createInvoice(
    Id orderId,
    String name,
    String statusValue,
    Decimal amount,
    Decimal tax,
    Date dueDate,
    Date paidDate
  ) {
    Invoice__c invoiceRecord = new Invoice__c(
      Name = name,
      Order__c = orderId,
      Customer_Name__c = 'Invoice Customer',
      Status__c = statusValue == 'Paid' ? 'Sent' : statusValue,
      Amount__c = amount,
      Tax__c = tax,
      Due_Date__c = dueDate,
      Shipping_Address__c = '12 Market Road',
      Shipping_City__c = 'Pune',
      Shipping_State__c = 'MH',
      Shipping_Country__c = 'India',
      Shipping_Postal_Code__c = '411001'
    );
    insert invoiceRecord;

    if (statusValue == 'Paid') {
      invoiceRecord.Status__c = 'Paid';
      invoiceRecord.Paid_Date__c = paidDate;
      update invoiceRecord;
    } else if (paidDate != null) {
      invoiceRecord.Paid_Date__c = paidDate;
      update invoiceRecord;
    }

    return invoiceRecord;
  }

  @isTest
  static void testDashboardReturnsConsistentMetricsAndSections() {
    Warehouse__c warehouseOne = createWarehouse('Sales Dashboard WH A');
    Warehouse__c warehouseTwo = createWarehouse('Sales Dashboard WH B');
    Product__c productOne = createProduct('Sales Product A', 'SDP-12345678', 100);
    Product__c productTwo = createProduct('Sales Product B', 'SDP-22345678', 150);

    createInventory(productOne.Id, warehouseOne.Id, 120, 0, 20, 200);
    createInventory(productTwo.Id, warehouseOne.Id, 80, 0, 20, 200);
    createInventory(productTwo.Id, warehouseTwo.Id, 60, 0, 20, 200);

    Order__c draftOrder = createOrder(warehouseOne.Id, 'Alpha Retail', Date.today(), 'Draft', false);
    createOrderLine(draftOrder.Id, productOne.Id, 5, 100, 0);

    Order__c partialOrder = createOrder(warehouseOne.Id, 'Beta Stores', Date.today(), 'Confirmed', false);
    createOrderLine(partialOrder.Id, productTwo.Id, 2, 150, 2);
    createOrderLine(partialOrder.Id, productTwo.Id, 2, 150, 0);

    Order__c paidOrder = createOrder(warehouseOne.Id, 'Alpha Retail', Date.today(), 'Confirmed', true);
    createOrderLine(paidOrder.Id, productOne.Id, 6, 100, 6);

    Order__c invoicedOrder = createOrder(warehouseOne.Id, 'Gamma Wholesale', Date.today(), 'Confirmed', true);
    createOrderLine(invoicedOrder.Id, productTwo.Id, 2, 150, 2);

    Order__c oldOrder = createOrder(warehouseTwo.Id, 'Legacy Customer', Date.today().addMonths(-2), 'Confirmed', true);
    createOrderLine(oldOrder.Id, productTwo.Id, 3, 150, 3);

    createInvoice(
      paidOrder.Id,
      'INV-001',
      'Paid',
      600,
      60,
      Date.today().addDays(10),
      Date.today()
    );

    createInvoice(
      invoicedOrder.Id,
      'INV-002',
      'Sent',
      300,
      30,
      Date.today().addDays(-5),
      null
    );

    Invoice__c oldPaidInvoice = createInvoice(
      oldOrder.Id,
      'INV-003',
      'Paid',
      450,
      45,
      Date.today().addMonths(-2),
      Date.today().addMonths(-2)
    );
    Test.setCreatedDate(
      oldPaidInvoice.Id,
      DateTime.newInstance(Date.today().addMonths(-2), Time.newInstance(10, 0, 0, 0))
    );

    Test.startTest();
    SalesDashboardController.SalesDashboardData data = SalesDashboardController.getDashboardData(
      'thisMonth',
      String.valueOf(warehouseOne.Id)
    );
    Test.stopTest();

    System.assertNotEquals(null, data, 'Dashboard data should be returned.');
    System.assertEquals('This Month', data.periodLabel, 'Period label should resolve from the key.');
    System.assertEquals(4, data.summary.orderCount, 'Current month orders for the selected warehouse should be counted.');
    System.assertEquals(2000, data.summary.orderValue, 'Order value should sum current month order totals.');
    System.assertEquals(17, data.summary.orderedQty, 'Ordered quantity should aggregate from line items.');
    System.assertEquals(10, data.summary.shippedQty, 'Shipped quantity should aggregate from line items.');
    System.assertEquals(58.8, data.summary.fulfillmentRate.setScale(1), 'Fulfillment rate should be derived from shipped and ordered qty.');
    System.assertEquals(2, data.summary.invoiceCount, 'Only current month invoices should be counted.');
    System.assertEquals(990, data.summary.invoicedValue, 'Invoice value should sum current month invoice totals.');
    System.assertEquals(660, data.summary.collectedValue, 'Collected value should sum paid invoices in the period.');
    System.assertEquals(1, data.summary.overdueInvoiceCount, 'One invoice should be overdue.');
    System.assertEquals(1, data.summary.awaitingInvoiceCount, 'One order should still be awaiting invoice creation.');
    System.assertEquals(1, data.summary.partialFulfillmentCount, 'One order should be partially fulfilled.');
    System.assertEquals(3, data.warehouseOptions.size(), 'Warehouse options should include the all warehouses option plus active warehouses.');
    System.assertEquals(5, data.orderStatusBuckets.size(), 'All order statuses should be represented.');
    System.assertEquals(3, data.fulfillmentStatusBuckets.size(), 'All fulfillment statuses should be represented.');
    System.assertEquals(4, data.invoiceStatusBuckets.size(), 'All invoice statuses should be represented.');
    System.assertEquals(3, data.topCustomers.size(), 'Top customers should be limited to current-period customers.');
    System.assertEquals(4, data.recentOrders.size(), 'Recent orders should include current-period orders only.');
    System.assertEquals(2, data.recentInvoices.size(), 'Recent invoices should include current-period invoices only.');
  }

  @isTest
  static void testDashboardWithAllTimeAndAllWarehousesIncludesHistoricalData() {
    Warehouse__c warehouseOne = createWarehouse('Sales Dashboard All Time WH');
    Product__c productOne = createProduct('Historical Product', 'HSP-12345678', 90);

    createInventory(productOne.Id, warehouseOne.Id, 90, 0, 10, 150);

    Order__c historicalOrder = createOrder(warehouseOne.Id, 'Historical Buyer', Date.today().addMonths(-3), 'Confirmed', true);
    createOrderLine(historicalOrder.Id, productOne.Id, 3, 90, 3);

    Invoice__c historicalInvoice = createInvoice(
      historicalOrder.Id,
      'INV-HIST',
      'Paid',
      270,
      27,
      Date.today().addMonths(-2),
      Date.today().addMonths(-2)
    );
    Test.setCreatedDate(
      historicalInvoice.Id,
      DateTime.newInstance(Date.today().addMonths(-2), Time.newInstance(10, 0, 0, 0))
    );

    Test.startTest();
    SalesDashboardController.SalesDashboardData data = SalesDashboardController.getDashboardData('allTime', '');
    Test.stopTest();

    System.assertEquals('All Time', data.periodLabel, 'All time should be resolved explicitly.');
    System.assert(data.summary.orderCount >= 1, 'Historical order should be included in all-time metrics.');
    System.assert(data.summary.invoiceCount >= 1, 'Historical invoice should be included in all-time metrics.');
    System.assert(data.recentOrders.size() >= 1, 'Recent orders should still return available rows.');
    System.assert(data.recentInvoices.size() >= 1, 'Recent invoices should still return available rows.');
    System.assertEquals(true, IMSExperienceController.isAvailable(), 'Stub controller should be callable for permission-set compatibility.');
    System.assertEquals(true, IMSUiController.isAvailable(), 'Stub UI controller should be callable for permission-set compatibility.');
  }
}