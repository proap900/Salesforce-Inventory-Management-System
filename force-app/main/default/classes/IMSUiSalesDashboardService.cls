public with sharing class IMSUiSalesDashboardService {
    public static IMSUiController.SalesOfficerDashboardDTO getSalesOfficerDashboard(Integer limitSize) {
        Integer safeLimit = (limitSize == null || limitSize <= 0 || limitSize > 25) ? 10 : limitSize;
        IMSUiController.SalesOfficerDashboardDTO dashboard = new IMSUiController.SalesOfficerDashboardDTO();
        dashboard.capabilities = getSalesOfficerCapabilities();
        dashboard.orderPipeline = new List<IMSUiController.SalesOrderDTO>();
        dashboard.invoiceWorklist = new List<IMSUiController.SalesInvoiceDTO>();
        dashboard.lowStockRisk = new List<IMSUiController.SalesRiskInventoryDTO>();

        List<Order__c> activeOrders = [
            SELECT Id, Order_Number__c, Customer_Name__c, Status__c, Order_Date__c, Total_Amount__c
            FROM Order__c
            WHERE Status__c = 'Draft' OR Status__c = 'Confirmed' OR Status__c = 'Partially Fulfilled'
            ORDER BY Order_Date__c DESC NULLS LAST, LastModifiedDate DESC
            LIMIT 250
        ];

        Integer partialCount = 0;
        Decimal pipelineTotal = 0;
        for (Order__c o : activeOrders) {
            if (o.Status__c == 'Partially Fulfilled') {
                partialCount++;
            }
            pipelineTotal += (o.Total_Amount__c == null) ? 0 : o.Total_Amount__c;

            if (dashboard.orderPipeline.size() < safeLimit) {
                IMSUiController.SalesOrderDTO row = new IMSUiController.SalesOrderDTO();
                row.id = o.Id;
                row.orderNumber = o.Order_Number__c;
                row.customerName = o.Customer_Name__c;
                row.status = String.isBlank(o.Status__c) ? 'Draft' : o.Status__c;
                row.orderDate = o.Order_Date__c;
                row.totalAmount = o.Total_Amount__c;
                dashboard.orderPipeline.add(row);
            }
        }
        dashboard.openOrders = activeOrders.size();
        dashboard.partiallyFulfilledOrders = partialCount;
        dashboard.pipelineAmount = pipelineTotal;

        Date todayDate = Date.today();
        Date fromDate = todayDate.addDays(-30);

        List<Invoice__c> invoices = [
            SELECT Id, Invoice_Number__c, Status__c, Due_Date__c, Total__c, Order__r.Order_Number__c, Order__r.Order_Date__c, CreatedDate, Paid_Date__c
            FROM Invoice__c
            ORDER BY Due_Date__c ASC NULLS LAST, LastModifiedDate DESC
            LIMIT 300
        ];

        Integer draftInvoiceCount = 0;
        Integer overdueInvoiceCount = 0;
        Decimal invoicedPaid30d = 0;
        Decimal invoicedTotal30d = 0;
        Decimal totalPaymentDays = 0;
        Integer paidInvoiceCount = 0;

        for (Invoice__c inv : invoices) {
            if (inv.Status__c == 'Draft') {
                draftInvoiceCount++;
            }

            Boolean isOverdue = inv.Status__c != 'Paid' && inv.Status__c != 'Void' && inv.Due_Date__c != null && inv.Due_Date__c < todayDate;
            if (isOverdue) {
                overdueInvoiceCount++;
            }

            // Changed: Use Order Date instead of Invoice Created Date to align with Sales Value window
            if (inv.Order__r != null && inv.Order__r.Order_Date__c != null && inv.Order__r.Order_Date__c >= fromDate) {
                Decimal total = (inv.Total__c == null) ? 0 : inv.Total__c;
                invoicedTotal30d += total;
                if (inv.Status__c == 'Paid' && inv.Paid_Date__c != null) {
                    invoicedPaid30d += total;
                    // Calculate payment days (Paid Date - Invoice Created Date)
                    totalPaymentDays += inv.Paid_Date__c.daysBetween(inv.CreatedDate.date());
                    paidInvoiceCount++;
                }
            }

            if (dashboard.invoiceWorklist.size() < safeLimit && (inv.Status__c == 'Draft' || inv.Status__c == 'Sent' || isOverdue)) {
                IMSUiController.SalesInvoiceDTO row = new IMSUiController.SalesInvoiceDTO();
                row.id = inv.Id;
                row.invoiceNumber = inv.Invoice_Number__c;
                row.status = inv.Status__c;
                row.dueDate = inv.Due_Date__c;
                row.total = inv.Total__c;
                row.orderNumber = (inv.Order__r == null) ? null : inv.Order__r.Order_Number__c;
                dashboard.invoiceWorklist.add(row);
            }
        }

        dashboard.draftInvoices = draftInvoiceCount;
        dashboard.overdueInvoices = overdueInvoiceCount;
        dashboard.invoicedValue30d = invoicedTotal30d;
        dashboard.invoiceCollectionPct = (invoicedTotal30d > 0) ? (invoicedPaid30d / invoicedTotal30d) * 100 : 0;
        dashboard.avgPaymentDays = (paidInvoiceCount > 0) ? (totalPaymentDays / paidInvoiceCount) : 0;

        Decimal salesTotal30d = 0;
        Integer totalOrders30d = 0;
        for (AggregateResult ar : [
            SELECT SUM(Total_Amount__c) total, COUNT(Id) cnt
            FROM Order__c
            WHERE Order_Date__c >= :fromDate AND Status__c != 'Cancelled'
        ]) {
            salesTotal30d = (Decimal) ar.get('total');
            totalOrders30d = (Integer) ar.get('cnt');
        }
        dashboard.salesValue30d = (salesTotal30d == null) ? 0 : salesTotal30d;
        dashboard.totalOrders30d = totalOrders30d;
        dashboard.avgOrderValue = (totalOrders30d > 0) ? (salesTotal30d / totalOrders30d) : 0;
        dashboard.revenueRecognitionPct = (salesTotal30d > 0) ? (invoicedTotal30d / salesTotal30d) * 100 : 0;

        Decimal openDemand = 0;
        Decimal totalLines = 0;
        Decimal fulfilledLines = 0;
        for (Order_Line_Item__c line : [
            SELECT Quantity__c, Shipped_Qty__c, Is_Fulfilled__c, Order__r.Status__c
            FROM Order_Line_Item__c
            WHERE Order__r.Status__c = 'Draft'
                OR Order__r.Status__c = 'Confirmed'
                OR Order__r.Status__c = 'Partially Fulfilled'
        ]) {
            Decimal qty = (line.Quantity__c == null) ? 0 : line.Quantity__c;
            Decimal shipped = (line.Shipped_Qty__c == null) ? 0 : line.Shipped_Qty__c;
            Decimal unfilled = qty - shipped;
            if (unfilled > 0) {
                openDemand += unfilled;
            }

            totalLines += 1;
            if (line.Is_Fulfilled__c) {
                fulfilledLines += 1;
            }
        }
        dashboard.openDemandQty = openDemand;
        dashboard.fulfillmentRatePct = (totalLines > 0) ? (fulfilledLines / totalLines) * 100 : 0;

        Decimal availableTotal = 0;
        Integer lowRiskCount = 0;
        for (Inventory__c inv : [
            SELECT Id, Product__r.Name, Warehouse__r.Name, Available_Qty__c, Reorder_Level__c, Stock_Status__c
            FROM Inventory__c
            WHERE Available_Qty__c != null
            ORDER BY Available_Qty__c ASC
            LIMIT 300
        ]) {
            availableTotal += (inv.Available_Qty__c == null) ? 0 : inv.Available_Qty__c;

            Boolean lowRisk = inv.Reorder_Level__c != null && inv.Available_Qty__c <= inv.Reorder_Level__c;
            if (lowRisk) {
                lowRiskCount++;
                if (dashboard.lowStockRisk.size() < safeLimit) {
                    IMSUiController.SalesRiskInventoryDTO row = new IMSUiController.SalesRiskInventoryDTO();
                    row.id = inv.Id;
                    row.productName = (inv.Product__r == null) ? null : inv.Product__r.Name;
                    row.warehouseName = (inv.Warehouse__r == null) ? null : inv.Warehouse__r.Name;
                    row.availableQty = inv.Available_Qty__c;
                    row.reorderLevel = inv.Reorder_Level__c;
                    row.stockStatus = inv.Stock_Status__c;
                    dashboard.lowStockRisk.add(row);
                }
            }
        }

        dashboard.lowStockRiskItems = lowRiskCount;
        dashboard.availableStockQty = availableTotal;

        return dashboard;
    }

    private static IMSUiController.SalesOfficerCapabilitiesDTO getSalesOfficerCapabilities() {
        IMSUiController.SalesOfficerCapabilitiesDTO c = new IMSUiController.SalesOfficerCapabilitiesDTO();
        Map<String, Schema.SObjectType> globalMap = Schema.getGlobalDescribe();

        Schema.DescribeSObjectResult orderDesc = globalMap.get('Order__c').getDescribe();
        c.canReadOrders = orderDesc.isAccessible();
        c.canCreateOrders = orderDesc.isCreateable();
        c.canEditOrders = orderDesc.isUpdateable();

        Schema.DescribeSObjectResult lineDesc = globalMap.get('Order_Line_Item__c').getDescribe();
        c.canReadOrderLines = lineDesc.isAccessible();
        c.canCreateOrderLines = lineDesc.isCreateable();

        Schema.DescribeSObjectResult invoiceDesc = globalMap.get('Invoice__c').getDescribe();
        c.canReadInvoices = invoiceDesc.isAccessible();
        c.canCreateInvoices = invoiceDesc.isCreateable();
        c.canEditInvoices = invoiceDesc.isUpdateable();

        Schema.DescribeSObjectResult inventoryDesc = globalMap.get('Inventory__c').getDescribe();
        c.canReadInventory = inventoryDesc.isAccessible();

        return c;
    }
}