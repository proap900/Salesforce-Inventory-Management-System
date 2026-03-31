public with sharing class IMSUiManagerDashboardService {
    public static IMSUiController.ManagerDashboardDTO getManagerDashboard(Integer limitSize) {
        Integer safeLimit = (limitSize == null || limitSize <= 0 || limitSize > 25) ? 10 : limitSize;
        IMSUiController.ManagerDashboardDTO dashboard = new IMSUiController.ManagerDashboardDTO();
        dashboard.capabilities = getManagerCapabilities();
        dashboard.procurementApprovalQueue = new List<IMSUiController.ManagerRequestDTO>();
        dashboard.salesApprovalQueue = new List<IMSUiController.ManagerRequestDTO>();
        dashboard.salesPipeline = new List<IMSUiController.ManagerOrderDTO>();
        dashboard.procurementPipeline = new List<IMSUiController.ManagerPurchaseOrderDTO>();

        List<Stock_Transaction_Request__c> submittedRequests = [
            SELECT Id, Name, Type__c, Approval_Status__c, Quantity__c,
                Inventory__r.Name, Source_Type__c, Out_Reason__c,
                Requested_By__r.Name, Requested_Date__c, Reference__c
            FROM Stock_Transaction_Request__c
            WHERE Approval_Status__c = 'Submitted'
            ORDER BY Requested_Date__c ASC NULLS LAST, LastModifiedDate ASC
            LIMIT 200
        ];

        Integer procurementApprovals = 0;
        Integer salesApprovals = 0;

        for (Stock_Transaction_Request__c req : submittedRequests) {
            IMSUiController.ManagerRequestDTO row = new IMSUiController.ManagerRequestDTO();
            row.id = req.Id;
            row.name = req.Name;
            row.type = req.Type__c;
            row.status = req.Approval_Status__c;
            row.quantity = req.Quantity__c;
            row.inventoryName = (req.Inventory__r == null) ? null : req.Inventory__r.Name;
            row.sourceType = req.Source_Type__c;
            row.outReason = req.Out_Reason__c;
            row.requestedByName = (req.Requested_By__r == null) ? null : req.Requested_By__r.Name;
            row.requestedDate = req.Requested_Date__c;
            row.reference = req.Reference__c;

            if (req.Type__c == 'In') {
                procurementApprovals++;
                if (dashboard.procurementApprovalQueue.size() < safeLimit) {
                    dashboard.procurementApprovalQueue.add(row);
                }
            } else if (req.Type__c == 'Out') {
                salesApprovals++;
                if (dashboard.salesApprovalQueue.size() < safeLimit) {
                    dashboard.salesApprovalQueue.add(row);
                }
            }
        }

        dashboard.pendingProcurementApprovals = procurementApprovals;
        dashboard.pendingSalesApprovals = salesApprovals;
        dashboard.pendingApprovals = procurementApprovals + salesApprovals;

        List<Purchase_Order__c> purchaseOrders = [
            SELECT Id, PO_Number__c, Status__c, Expected_Date__c, Total_Amount__c, Supplier__r.Name
            FROM Purchase_Order__c
            WHERE Status__c = 'Draft' OR Status__c = 'Submitted' OR Status__c = 'Approved'
            ORDER BY Expected_Date__c ASC NULLS LAST, LastModifiedDate DESC
            LIMIT 200
        ];

        dashboard.openPurchaseOrders = purchaseOrders.size();
        for (Purchase_Order__c po : purchaseOrders) {
            if (dashboard.procurementPipeline.size() >= safeLimit) {
                break;
            }
            IMSUiController.ManagerPurchaseOrderDTO row = new IMSUiController.ManagerPurchaseOrderDTO();
            row.id = po.Id;
            row.poNumber = po.PO_Number__c;
            row.supplierName = (po.Supplier__r == null) ? null : po.Supplier__r.Name;
            row.status = normalizeProcurementStatus(po.Status__c);
            row.expectedDate = po.Expected_Date__c;
            row.totalAmount = po.Total_Amount__c;
            dashboard.procurementPipeline.add(row);
        }

        List<Order__c> salesOrders = [
            SELECT Id, Order_Number__c, Customer_Name__c, Status__c, Order_Date__c, Total_Amount__c
            FROM Order__c
            WHERE Status__c = 'Draft' OR Status__c = 'Confirmed' OR Status__c = 'Partially Fulfilled'
            ORDER BY Order_Date__c DESC NULLS LAST, LastModifiedDate DESC
            LIMIT 200
        ];

        dashboard.openSalesOrders = salesOrders.size();
        for (Order__c orderRow : salesOrders) {
            if (dashboard.salesPipeline.size() >= safeLimit) {
                break;
            }
            IMSUiController.ManagerOrderDTO row = new IMSUiController.ManagerOrderDTO();
            row.id = orderRow.Id;
            row.orderNumber = orderRow.Order_Number__c;
            row.customerName = orderRow.Customer_Name__c;
            row.status = String.isBlank(orderRow.Status__c) ? 'Draft' : orderRow.Status__c;
            row.orderDate = orderRow.Order_Date__c;
            row.totalAmount = orderRow.Total_Amount__c;
            dashboard.salesPipeline.add(row);
        }

        Integer lowStockCount = 0;
        for (Inventory__c inv : [
            SELECT Available_Qty__c, Reorder_Level__c
            FROM Inventory__c
            WHERE Available_Qty__c != null AND Reorder_Level__c != null
            LIMIT 500
        ]) {
            if (inv.Available_Qty__c <= inv.Reorder_Level__c) {
                lowStockCount++;
            }
        }
        dashboard.lowStockItems = lowStockCount;

        Date fromDate = Date.today().addDays(-30);

        Decimal purchaseTotal30d = 0;
        for (AggregateResult ar : [
            SELECT SUM(Total_Amount__c) total
            FROM Purchase_Order__c
            WHERE Order_Date__c >= :fromDate AND Status__c != 'Cancelled'
        ]) {
            purchaseTotal30d = (Decimal) ar.get('total');
        }
        dashboard.purchaseValue30d = (purchaseTotal30d == null) ? 0 : purchaseTotal30d;

        Decimal salesTotal30d = 0;
        for (AggregateResult ar : [
            SELECT SUM(Total_Amount__c) total
            FROM Order__c
            WHERE Order_Date__c >= :fromDate AND Status__c != 'Cancelled'
        ]) {
            salesTotal30d = (Decimal) ar.get('total');
        }
        dashboard.salesValue30d = (salesTotal30d == null) ? 0 : salesTotal30d;

        Decimal supplyOpenQty = 0;
        for (PO_Line__c line : [
            SELECT Quantity__c, Received_Qty__c, Purchase_Order__r.Status__c
            FROM PO_Line__c
            WHERE Purchase_Order__r.Status__c = 'Draft'
                OR Purchase_Order__r.Status__c = 'Submitted'
                OR Purchase_Order__r.Status__c = 'Approved'
        ]) {
            Decimal qty = (line.Quantity__c == null) ? 0 : line.Quantity__c;
            Decimal received = (line.Received_Qty__c == null) ? 0 : line.Received_Qty__c;
            Decimal openQty = qty - received;
            if (openQty > 0) {
                supplyOpenQty += openQty;
            }
        }
        dashboard.supplyOpenQty = supplyOpenQty;

        Decimal demandOpenQty = 0;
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
            Decimal openQty = qty - shipped;
            if (openQty > 0) {
                demandOpenQty += openQty;
            }
            totalLines += 1;
            if (line.Is_Fulfilled__c) {
                fulfilledLines += 1;
            }
        }
        dashboard.demandOpenQty = demandOpenQty;
        dashboard.fulfillmentRatePct = (totalLines > 0) ? (fulfilledLines / totalLines) * 100 : 0;

        Decimal purchasePlusSales = dashboard.purchaseValue30d + dashboard.salesValue30d;
        dashboard.purchaseVsSalesPct = (purchasePlusSales > 0) ? (dashboard.purchaseValue30d / purchasePlusSales) * 100 : 0;

        Decimal supplyPlusDemand = dashboard.supplyOpenQty + dashboard.demandOpenQty;
        dashboard.supplyVsDemandPct = (supplyPlusDemand > 0) ? (dashboard.supplyOpenQty / supplyPlusDemand) * 100 : 0;

        return dashboard;
    }

    private static IMSUiController.ManagerCapabilitiesDTO getManagerCapabilities() {
        IMSUiController.ManagerCapabilitiesDTO c = new IMSUiController.ManagerCapabilitiesDTO();
        Map<String, Schema.SObjectType> globalMap = Schema.getGlobalDescribe();

        Schema.DescribeSObjectResult orderDesc = globalMap.get('Order__c').getDescribe();
        c.canReadOrders = orderDesc.isAccessible();

        Schema.DescribeSObjectResult poDesc = globalMap.get('Purchase_Order__c').getDescribe();
        c.canReadPurchaseOrders = poDesc.isAccessible();

        Schema.DescribeSObjectResult requestDesc = globalMap.get('Stock_Transaction_Request__c').getDescribe();
        c.canReadStockRequests = requestDesc.isAccessible();
        c.canApproveStockRequests = requestDesc.isUpdateable();

        Schema.DescribeSObjectResult transactionDesc = globalMap.get('Stock_Transaction__c').getDescribe();
        c.canCreateStockTransactions = transactionDesc.isCreateable();

        return c;
    }

    private static String normalizeProcurementStatus(String status) {
        return String.isBlank(status) ? 'Draft' : status;
    }
}