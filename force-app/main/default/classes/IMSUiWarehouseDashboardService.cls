public with sharing class IMSUiWarehouseDashboardService {
    public static IMSUiController.WarehouseStaffDashboardDTO getWarehouseStaffDashboard(Integer limitSize) {
        Integer safeLimit = (limitSize == null || limitSize <= 0 || limitSize > 25) ? 10 : limitSize;
        Integer monitorLimit = 250;
        Id currentUserId = UserInfo.getUserId();

        IMSUiController.WarehouseStaffDashboardDTO dashboard = new IMSUiController.WarehouseStaffDashboardDTO();
        dashboard.capabilities = getWarehouseCapabilities();
        dashboard.myPendingQueue = new List<IMSUiController.WarehouseRequestDTO>();
        dashboard.recentDecisions = new List<IMSUiController.WarehouseRequestDTO>();
        dashboard.criticalInventory = new List<IMSUiController.WarehouseInventoryDTO>();
        dashboard.inventoryMonitor = new List<IMSUiController.WarehouseInventoryDTO>();

        List<Stock_Transaction_Request__c> myRequests = [
            SELECT Id, Name, Type__c, Approval_Status__c, Quantity__c,
                Inventory__r.Name, Source_Type__c, Out_Reason__c,
                Requested_Date__c, Manager_Remarks__c, Reference__c
            FROM Stock_Transaction_Request__c
            WHERE Requested_By__c = :currentUserId
            ORDER BY Requested_Date__c DESC NULLS LAST, LastModifiedDate DESC
            LIMIT 300
        ];

        Integer draftCount = 0;
        Integer submittedCount = 0;
        Integer rejectedCount = 0;
        Integer decisionTotal = 0;
        Integer approvedCount = 0;

        for (Stock_Transaction_Request__c req : myRequests) {
            String status = req.Approval_Status__c;
            IMSUiController.WarehouseRequestDTO row = toWarehouseRequestDTO(req);

            if (status == 'Draft') {
                draftCount++;
            }
            if (status == 'Submitted') {
                submittedCount++;
                if (dashboard.myPendingQueue.size() < safeLimit) {
                    dashboard.myPendingQueue.add(row);
                }
            }
            if (status == 'Rejected') {
                rejectedCount++;
            }

            if (status == 'Approved' || status == 'Rejected') {
                decisionTotal++;
                if (status == 'Approved') {
                    approvedCount++;
                }
                if (dashboard.recentDecisions.size() < safeLimit) {
                    dashboard.recentDecisions.add(row);
                }
            }
        }

        dashboard.myDraftRequests = draftCount;
        dashboard.mySubmittedRequests = submittedCount;
        dashboard.myRejectedRequests = rejectedCount;
        dashboard.requestApprovalRatePct = (decisionTotal > 0)
            ? (Decimal.valueOf(approvedCount) / Decimal.valueOf(decisionTotal)) * 100
            : 0;

        Date fromDate = Date.today().addDays(-30);
        Decimal inReq30d = 0;
        Decimal outReq30d = 0;
        for (AggregateResult ar : [
            SELECT Type__c t, SUM(Quantity__c) qty
            FROM Stock_Transaction_Request__c
            WHERE Requested_By__c = :currentUserId
                AND Requested_Date__c >= :fromDate
            GROUP BY Type__c
        ]) {
            String reqType = (String) ar.get('t');
            Decimal qty = (Decimal) ar.get('qty');
            if (reqType == 'In') {
                inReq30d = (qty == null) ? 0 : qty;
            }
            if (reqType == 'Out') {
                outReq30d = (qty == null) ? 0 : qty;
            }
        }
        dashboard.inRequests30d = inReq30d;
        dashboard.outRequests30d = outReq30d;

        Integer lowStockCount = 0;
        for (Inventory__c inv : [
            SELECT Id, Name, Product__r.Name, Warehouse__r.Name, Quantity__c, Available_Qty__c,
                Reorder_Level__c, Max_Level__c, Last_Count_Date__c, Stock_Status__c
            FROM Inventory__c
            ORDER BY LastModifiedDate DESC
            LIMIT :monitorLimit
        ]) {
            IMSUiController.WarehouseInventoryDTO row = new IMSUiController.WarehouseInventoryDTO();
            row.id = inv.Id;
            row.name = inv.Name;
            row.productName = (inv.Product__r == null) ? null : inv.Product__r.Name;
            row.warehouseName = (inv.Warehouse__r == null) ? null : inv.Warehouse__r.Name;
            row.quantity = inv.Quantity__c;
            row.availableQty = inv.Available_Qty__c;
            row.reorderLevel = inv.Reorder_Level__c;
            row.maxLevel = inv.Max_Level__c;
            row.lastCountDate = inv.Last_Count_Date__c;
            row.stockStatus = inv.Stock_Status__c;

            if (dashboard.inventoryMonitor.size() < monitorLimit) {
                dashboard.inventoryMonitor.add(row);
            }

            if (inv.Available_Qty__c != null && inv.Reorder_Level__c != null && inv.Available_Qty__c <= inv.Reorder_Level__c) {
                lowStockCount++;
                if (dashboard.criticalInventory.size() < safeLimit) {
                    dashboard.criticalInventory.add(row);
                }
            }
        }
        dashboard.lowStockItems = lowStockCount;

        return dashboard;
    }

    private static IMSUiController.WarehouseCapabilitiesDTO getWarehouseCapabilities() {
        IMSUiController.WarehouseCapabilitiesDTO c = new IMSUiController.WarehouseCapabilitiesDTO();
        Map<String, Schema.SObjectType> globalMap = Schema.getGlobalDescribe();

        Schema.DescribeSObjectResult inventoryDesc = globalMap.get('Inventory__c').getDescribe();
        c.canReadInventory = inventoryDesc.isAccessible();
        c.canEditInventory = inventoryDesc.isUpdateable();

        Schema.DescribeSObjectResult requestDesc = globalMap.get('Stock_Transaction_Request__c').getDescribe();
        c.canReadRequests = requestDesc.isAccessible();
        c.canCreateRequests = requestDesc.isCreateable();
        c.canEditRequests = requestDesc.isUpdateable();

        return c;
    }

    private static IMSUiController.WarehouseRequestDTO toWarehouseRequestDTO(Stock_Transaction_Request__c req) {
        IMSUiController.WarehouseRequestDTO row = new IMSUiController.WarehouseRequestDTO();
        row.id = req.Id;
        row.name = req.Name;
        row.type = req.Type__c;
        row.status = req.Approval_Status__c;
        row.quantity = req.Quantity__c;
        row.inventoryName = (req.Inventory__r == null) ? null : req.Inventory__r.Name;
        row.sourceType = req.Source_Type__c;
        row.outReason = req.Out_Reason__c;
        row.requestedDate = req.Requested_Date__c;
        row.managerRemarks = req.Manager_Remarks__c;
        row.reference = req.Reference__c;
        return row;
    }
}