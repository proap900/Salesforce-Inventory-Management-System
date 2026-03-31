public with sharing class IMSUiProcurementDashboardService {
    public static IMSUiController.ProcurementDashboardDTO getProcurementDashboard(Integer limitSize) {
        Integer safeLimit = (limitSize == null || limitSize <= 0 || limitSize > 12) ? 8 : limitSize;
        IMSUiController.ProcurementDashboardDTO dashboard = new IMSUiController.ProcurementDashboardDTO();
        dashboard.capabilities = getProcurementCapabilities();
        dashboard.statusLanes = initStatusLanes();
        dashboard.urgentPurchaseOrders = new List<IMSUiController.ProcurementOrderDTO>();
        dashboard.recentPoLines = new List<IMSUiController.ProcurementLineDTO>();
        dashboard.criticalInventory = new List<IMSUiController.ProcurementInventoryDTO>();

        Map<String, IMSUiController.ProcurementStatusLaneDTO> lanesByKey = new Map<String, IMSUiController.ProcurementStatusLaneDTO>();
        for (IMSUiController.ProcurementStatusLaneDTO lane : dashboard.statusLanes) {
            lanesByKey.put(lane.key, lane);
        }

        List<Purchase_Order__c> purchaseOrders = [
            SELECT Id, Name, PO_Number__c, Status__c, Expected_Date__c, Total_Amount__c, Supplier__r.Name
            FROM Purchase_Order__c
            WHERE Status__c = 'Draft'
                OR Status__c = 'Submitted'
                OR Status__c = 'Approved'
                OR Status__c = 'Received'
                OR Status__c = null
            ORDER BY Expected_Date__c ASC NULLS LAST, LastModifiedDate DESC
            LIMIT 200
        ];

        Integer openOrderCount = 0;
        for (Purchase_Order__c po : purchaseOrders) {
            String status = normalizeProcurementStatus(po.Status__c);
            Boolean isOpen = status == null || status == 'Draft' || status == 'Submitted' || status == 'Approved';

            if (isOpen) {
                openOrderCount++;
                if (dashboard.urgentPurchaseOrders.size() < safeLimit) {
                    dashboard.urgentPurchaseOrders.add(toProcurementOrderDTO(po, status));
                }
            }

            if (lanesByKey.containsKey(status)) {
                IMSUiController.ProcurementStatusLaneDTO lane = lanesByKey.get(status);
                lane.count = lane.count + 1;
                if (lane.records.size() < safeLimit) {
                    lane.records.add(toProcurementOrderDTO(po, status));
                }
            }
        }
        dashboard.openPurchaseOrders = openOrderCount;

        dashboard.pendingApprovals = [SELECT count() FROM Stock_Transaction_Request__c WHERE Approval_Status__c = 'Submitted'];
        dashboard.activeSuppliers = [SELECT count() FROM Supplier__c WHERE Is_Active__c = true];

        List<Inventory__c> inventoryRows = [
            SELECT Id, Name, Product__r.Name, Warehouse__r.Name, Available_Qty__c, Reorder_Level__c, Stock_Status__c
            FROM Inventory__c
            WHERE Available_Qty__c != null AND Reorder_Level__c != null
            ORDER BY Available_Qty__c ASC
            LIMIT 200
        ];

        Integer lowStockCount = 0;
        for (Inventory__c inv : inventoryRows) {
            if (inv.Available_Qty__c <= inv.Reorder_Level__c) {
                lowStockCount++;
                if (dashboard.criticalInventory.size() < safeLimit) {
                    IMSUiController.ProcurementInventoryDTO row = new IMSUiController.ProcurementInventoryDTO();
                    row.id = inv.Id;
                    row.name = inv.Name;
                    row.productName = (inv.Product__r == null) ? null : inv.Product__r.Name;
                    row.warehouseName = (inv.Warehouse__r == null) ? null : inv.Warehouse__r.Name;
                    row.availableQty = inv.Available_Qty__c;
                    row.reorderLevel = inv.Reorder_Level__c;
                    row.stockStatus = inv.Stock_Status__c;
                    dashboard.criticalInventory.add(row);
                }
            }
        }
        dashboard.lowStockItems = lowStockCount;

        List<PO_Line__c> poLines = [
            SELECT Id, Name, Quantity__c, Received_Qty__c, Unit_Price__c,
                Purchase_Order__r.PO_Number__c, Product__r.Name
            FROM PO_Line__c
            ORDER BY LastModifiedDate DESC
            LIMIT :safeLimit
        ];

        for (PO_Line__c line : poLines) {
            IMSUiController.ProcurementLineDTO row = new IMSUiController.ProcurementLineDTO();
            row.id = line.Id;
            row.name = line.Name;
            row.poNumber = (line.Purchase_Order__r == null) ? null : line.Purchase_Order__r.PO_Number__c;
            row.productName = (line.Product__r == null) ? null : line.Product__r.Name;
            row.quantity = line.Quantity__c;
            row.receivedQty = line.Received_Qty__c;
            row.unitPrice = line.Unit_Price__c;
            dashboard.recentPoLines.add(row);
        }

        return dashboard;
    }

    public static Id updatePoLineReceivedQty(Id poLineId, Decimal receivedQty) {
        if (poLineId == null) {
            throw new AuraHandledException('PO line id is required.');
        }
        if (receivedQty == null || receivedQty < 0) {
            throw new AuraHandledException('Received quantity must be zero or greater.');
        }

        Schema.DescribeSObjectResult poLineDescribe = PO_Line__c.SObjectType.getDescribe();
        if (!poLineDescribe.isAccessible() || !poLineDescribe.isUpdateable()) {
            throw new AuraHandledException('You do not have permission to update PO lines.');
        }

        PO_Line__c line = [
            SELECT Id, Quantity__c, Received_Qty__c, Purchase_Order__c
            FROM PO_Line__c
            WHERE Id = :poLineId
            LIMIT 1
        ];

        if (line.Quantity__c != null && receivedQty > line.Quantity__c) {
            throw new AuraHandledException('Received quantity cannot be greater than ordered quantity.');
        }

        line.Received_Qty__c = receivedQty;
        try {
            update line;
        } catch (DmlException e) {
            throw new AuraHandledException('Validation Error: ' + e.getDmlMessage(0));
        }

        if (line.Purchase_Order__c != null) {
            List<PO_Line__c> allPoLines = [
                SELECT Id, Quantity__c, Received_Qty__c
                FROM PO_Line__c
                WHERE Purchase_Order__c = :line.Purchase_Order__c
            ];

            Boolean allLinesFullyReceived = true;
            for (PO_Line__c poLine : allPoLines) {
                if (poLine.Quantity__c == null || poLine.Received_Qty__c == null || poLine.Received_Qty__c < poLine.Quantity__c) {
                    allLinesFullyReceived = false;
                    break;
                }
            }

            if (allLinesFullyReceived && allPoLines.size() > 0) {
                Purchase_Order__c po = new Purchase_Order__c(Id = line.Purchase_Order__c, Status__c = 'received');
                try {
                    update po;
                } catch (DmlException e) {
                    System.debug('Info: Could not update parent PO status: ' + e.getMessage());
                }
            }
        }

        return line.Id;
    }

    private static IMSUiController.ProcurementCapabilitiesDTO getProcurementCapabilities() {
        IMSUiController.ProcurementCapabilitiesDTO c = new IMSUiController.ProcurementCapabilitiesDTO();
        Map<String, Schema.SObjectType> globalMap = Schema.getGlobalDescribe();

        Schema.DescribeSObjectResult poDesc = globalMap.get('Purchase_Order__c').getDescribe();
        c.canReadPurchaseOrders = poDesc.isAccessible();
        c.canCreatePurchaseOrders = poDesc.isCreateable();
        c.canEditPurchaseOrders = poDesc.isUpdateable();
        c.canDeletePurchaseOrders = poDesc.isDeletable();

        Schema.DescribeSObjectResult poLineDesc = globalMap.get('PO_Line__c').getDescribe();
        c.canReadPoLines = poLineDesc.isAccessible();
        c.canCreatePoLines = poLineDesc.isCreateable();
        c.canEditPoLines = poLineDesc.isUpdateable();

        Schema.DescribeSObjectResult supplierDesc = globalMap.get('Supplier__c').getDescribe();
        c.canReadSuppliers = supplierDesc.isAccessible();
        c.canCreateSuppliers = supplierDesc.isCreateable();
        c.canEditSuppliers = supplierDesc.isUpdateable();

        Schema.DescribeSObjectResult inventoryDesc = globalMap.get('Inventory__c').getDescribe();
        c.canReadInventory = inventoryDesc.isAccessible();
        return c;
    }

    private static List<IMSUiController.ProcurementStatusLaneDTO> initStatusLanes() {
        List<IMSUiController.ProcurementStatusLaneDTO> lanes = new List<IMSUiController.ProcurementStatusLaneDTO>();
        lanes.add(buildLane('Draft', 'Draft'));
        lanes.add(buildLane('Submitted', 'Submitted'));
        lanes.add(buildLane('Approved', 'Approved'));
        lanes.add(buildLane('Received', 'Received'));
        return lanes;
    }

    private static IMSUiController.ProcurementStatusLaneDTO buildLane(String key, String label) {
        IMSUiController.ProcurementStatusLaneDTO lane = new IMSUiController.ProcurementStatusLaneDTO();
        lane.key = key;
        lane.label = label;
        lane.count = 0;
        lane.records = new List<IMSUiController.ProcurementOrderDTO>();
        return lane;
    }

    private static String normalizeProcurementStatus(String status) {
        return String.isBlank(status) ? 'Draft' : status;
    }

    private static IMSUiController.ProcurementOrderDTO toProcurementOrderDTO(Purchase_Order__c po, String status) {
        IMSUiController.ProcurementOrderDTO row = new IMSUiController.ProcurementOrderDTO();
        row.id = po.Id;
        row.name = po.Name;
        row.poNumber = po.PO_Number__c;
        row.supplierName = (po.Supplier__r == null) ? null : po.Supplier__r.Name;
        row.status = status;
        row.expectedDate = po.Expected_Date__c;
        row.totalAmount = po.Total_Amount__c;
        return row;
    }
}