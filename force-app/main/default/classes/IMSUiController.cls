public with sharing class IMSUiController {
    private static final Set<String> ALLOWED_OBJECTS = new Set<String>{
        'Product__c',
        'Inventory__c',
        'Warehouse__c',
        'Supplier__c',
        'Purchase_Order__c',
        'PO_Line__c',
        'Order__c',
        'Order_Line_Item__c',
        'Stock_Transaction_Request__c',
        'Stock_Transaction__c',
        'Invoice__c'
    };

    private static final Map<String, List<String>> OBJECT_FIELDS = new Map<String, List<String>>{
        'Product__c' => new List<String>{'Name', 'SKU__c', 'Category__c', 'Selling_Price__c', 'Cost_Price__c', 'Margin__c', 'Description__c', 'Unit_of_Measure__c', 'Is_Active__c', 'Image__c'},
        'Inventory__c' => new List<String>{'Name', 'Product__c', 'Warehouse__c', 'Quantity__c', 'Reserved_Qty__c', 'Available_Qty__c', 'Stock_Status__c', 'Reorder_Level__c', 'Max_Level__c', 'Last_Count_Date__c'},
        'Warehouse__c' => new List<String>{'Name', 'Location__c', 'Manager__c', 'Capacity__c', 'Current_Utilization__c', 'Utilization_Pct__c', 'Is_Active__c'},
        'Supplier__c' => new List<String>{'Name', 'Contact_Person__c', 'Email__c', 'Phone__c', 'Lead_Time_Days__c', 'Rating__c', 'Is_Active__c'},
        'Purchase_Order__c' => new List<String>{'Name', 'PO_Number__c', 'Supplier__c', 'Warehouse__c', 'Order_Date__c', 'Expected_Date__c', 'Status__c', 'Total_Amount__c', 'Approved_By__c', 'Approved_Date__c'},
        'PO_Line__c' => new List<String>{'Name', 'Purchase_Order__c', 'Product__c', 'Quantity__c', 'Received_Qty__c', 'Unit_Price__c', 'Line_Total__c', 'Is_Fully_Received__c'},
        'Order__c' => new List<String>{'Name', 'Order_Number__c', 'Customer_Name__c', 'Customer_Email__c', 'Order_Date__c', 'Status__c', 'Shipping_Method__c', 'Warehouse__c', 'Line_Count__c', 'Fulfilled_Line_Count__c', 'Fulfillment_Status__c', 'Total_Amount__c'},
        'Order_Line_Item__c' => new List<String>{'Name', 'Order__c', 'Product__c', 'Quantity__c', 'Shipped_Qty__c', 'Unit_Price__c', 'Line_Total__c', 'Reserved__c', 'Is_Fulfilled__c'},
        'Stock_Transaction_Request__c' => new List<String>{'Name', 'Inventory__c', 'Type__c', 'Quantity__c', 'Approval_Status__c', 'Source_Type__c', 'Out_Reason__c', 'Requested_By__c', 'Requested_Date__c', 'Approved_By__c', 'Approved_Date__c', 'Reference__c'},
        'Stock_Transaction__c' => new List<String>{'Name', 'Transaction_Number__c', 'Transaction_Date__c', 'Type__c', 'Inventory__c', 'Quantity__c', 'Source_Warehouse__c', 'Dest_Warehouse__c', 'Performed_By__c', 'Notes__c'},
        'Invoice__c' => new List<String>{'Name', 'Invoice_Number__c', 'Order__c', 'Amount__c', 'Tax__c', 'Total__c', 'Status__c', 'Due_Date__c', 'Paid_Date__c'}
    };

    public class ProductCardDTO {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public String sku;
        @AuraEnabled public Decimal sellingPrice;
        @AuraEnabled public Decimal costPrice;
        @AuraEnabled public String category;
        @AuraEnabled public Boolean isActive;
        @AuraEnabled public String description;
        @AuraEnabled public String unitOfMeasure;
        @AuraEnabled public String imageUrl;
    }

    public class ProcurementOrderDTO {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public String poNumber;
        @AuraEnabled public String supplierName;
        @AuraEnabled public String status;
        @AuraEnabled public Date expectedDate;
        @AuraEnabled public Decimal totalAmount;
    }

    public class ProcurementInventoryDTO {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public String productName;
        @AuraEnabled public String warehouseName;
        @AuraEnabled public Decimal availableQty;
        @AuraEnabled public Decimal reorderLevel;
        @AuraEnabled public String stockStatus;
    }

    public class ProcurementDashboardDTO {
        @AuraEnabled public Integer openPurchaseOrders;
        @AuraEnabled public Integer pendingApprovals;
        @AuraEnabled public Integer lowStockItems;
        @AuraEnabled public Integer activeSuppliers;
        @AuraEnabled public ProcurementCapabilitiesDTO capabilities;
        @AuraEnabled public List<ProcurementStatusLaneDTO> statusLanes;
        @AuraEnabled public List<ProcurementOrderDTO> urgentPurchaseOrders;
        @AuraEnabled public List<ProcurementLineDTO> recentPoLines;
        @AuraEnabled public List<ProcurementInventoryDTO> criticalInventory;
    }

    public class ProcurementLineDTO {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public String poNumber;
        @AuraEnabled public String productName;
        @AuraEnabled public Decimal quantity;
        @AuraEnabled public Decimal receivedQty;
        @AuraEnabled public Decimal unitPrice;
    }

    public class ProcurementCapabilitiesDTO {
        @AuraEnabled public Boolean canReadPurchaseOrders;
        @AuraEnabled public Boolean canCreatePurchaseOrders;
        @AuraEnabled public Boolean canEditPurchaseOrders;
        @AuraEnabled public Boolean canDeletePurchaseOrders;
        @AuraEnabled public Boolean canReadPoLines;
        @AuraEnabled public Boolean canCreatePoLines;
        @AuraEnabled public Boolean canEditPoLines;
        @AuraEnabled public Boolean canReadSuppliers;
        @AuraEnabled public Boolean canCreateSuppliers;
        @AuraEnabled public Boolean canEditSuppliers;
        @AuraEnabled public Boolean canReadInventory;
    }

    public class ProcurementStatusLaneDTO {
        @AuraEnabled public String key;
        @AuraEnabled public String label;
        @AuraEnabled public Integer count;
        @AuraEnabled public List<ProcurementOrderDTO> records;
    }

    public class ManagerRequestDTO {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public String type;
        @AuraEnabled public String status;
        @AuraEnabled public Decimal quantity;
        @AuraEnabled public String inventoryName;
        @AuraEnabled public String sourceType;
        @AuraEnabled public String outReason;
        @AuraEnabled public String requestedByName;
        @AuraEnabled public Datetime requestedDate;
        @AuraEnabled public String reference;
    }

    public class ManagerOrderDTO {
        @AuraEnabled public Id id;
        @AuraEnabled public String orderNumber;
        @AuraEnabled public String customerName;
        @AuraEnabled public String status;
        @AuraEnabled public Date orderDate;
        @AuraEnabled public Decimal totalAmount;
    }

    public class ManagerPurchaseOrderDTO {
        @AuraEnabled public Id id;
        @AuraEnabled public String poNumber;
        @AuraEnabled public String supplierName;
        @AuraEnabled public String status;
        @AuraEnabled public Date expectedDate;
        @AuraEnabled public Decimal totalAmount;
    }

    public class ManagerCapabilitiesDTO {
        @AuraEnabled public Boolean canReadOrders;
        @AuraEnabled public Boolean canReadPurchaseOrders;
        @AuraEnabled public Boolean canReadStockRequests;
        @AuraEnabled public Boolean canApproveStockRequests;
        @AuraEnabled public Boolean canCreateStockTransactions;
    }

    public class ManagerDashboardDTO {
        @AuraEnabled public Integer pendingApprovals;
        @AuraEnabled public Integer pendingProcurementApprovals;
        @AuraEnabled public Integer pendingSalesApprovals;
        @AuraEnabled public Integer openPurchaseOrders;
        @AuraEnabled public Integer openSalesOrders;
        @AuraEnabled public Integer lowStockItems;
        @AuraEnabled public Decimal purchaseValue30d;
        @AuraEnabled public Decimal salesValue30d;
        @AuraEnabled public Decimal supplyOpenQty;
        @AuraEnabled public Decimal demandOpenQty;
        @AuraEnabled public Decimal fulfillmentRatePct;
        @AuraEnabled public Decimal purchaseVsSalesPct;
        @AuraEnabled public Decimal supplyVsDemandPct;
        @AuraEnabled public ManagerCapabilitiesDTO capabilities;
        @AuraEnabled public List<ManagerRequestDTO> procurementApprovalQueue;
        @AuraEnabled public List<ManagerRequestDTO> salesApprovalQueue;
        @AuraEnabled public List<ManagerOrderDTO> salesPipeline;
        @AuraEnabled public List<ManagerPurchaseOrderDTO> procurementPipeline;
    }

    public class WarehouseRequestDTO {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public String type;
        @AuraEnabled public String status;
        @AuraEnabled public Decimal quantity;
        @AuraEnabled public String inventoryName;
        @AuraEnabled public String sourceType;
        @AuraEnabled public String outReason;
        @AuraEnabled public Datetime requestedDate;
        @AuraEnabled public String managerRemarks;
        @AuraEnabled public String reference;
    }

    public class WarehouseInventoryDTO {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public String productName;
        @AuraEnabled public String warehouseName;
        @AuraEnabled public Decimal quantity;
        @AuraEnabled public Decimal availableQty;
        @AuraEnabled public Decimal reorderLevel;
        @AuraEnabled public Decimal maxLevel;
        @AuraEnabled public Date lastCountDate;
        @AuraEnabled public String stockStatus;
    }

    public class WarehouseCapabilitiesDTO {
        @AuraEnabled public Boolean canReadInventory;
        @AuraEnabled public Boolean canEditInventory;
        @AuraEnabled public Boolean canReadRequests;
        @AuraEnabled public Boolean canCreateRequests;
        @AuraEnabled public Boolean canEditRequests;
    }

    public class WarehouseStaffDashboardDTO {
        @AuraEnabled public Integer myDraftRequests;
        @AuraEnabled public Integer mySubmittedRequests;
        @AuraEnabled public Integer myRejectedRequests;
        @AuraEnabled public Integer lowStockItems;
        @AuraEnabled public Decimal inRequests30d;
        @AuraEnabled public Decimal outRequests30d;
        @AuraEnabled public Decimal requestApprovalRatePct;
        @AuraEnabled public WarehouseCapabilitiesDTO capabilities;
        @AuraEnabled public List<WarehouseRequestDTO> myPendingQueue;
        @AuraEnabled public List<WarehouseRequestDTO> recentDecisions;
        @AuraEnabled public List<WarehouseInventoryDTO> criticalInventory;
        @AuraEnabled public List<WarehouseInventoryDTO> inventoryMonitor;
    }

    public class SalesOrderDTO {
        @AuraEnabled public Id id;
        @AuraEnabled public String orderNumber;
        @AuraEnabled public String customerName;
        @AuraEnabled public String status;
        @AuraEnabled public Date orderDate;
        @AuraEnabled public Decimal totalAmount;
    }

    public class SalesInvoiceDTO {
        @AuraEnabled public Id id;
        @AuraEnabled public String invoiceNumber;
        @AuraEnabled public String status;
        @AuraEnabled public Date dueDate;
        @AuraEnabled public Decimal total;
        @AuraEnabled public String orderNumber;
    }

    public class SalesRiskInventoryDTO {
        @AuraEnabled public Id id;
        @AuraEnabled public String productName;
        @AuraEnabled public String warehouseName;
        @AuraEnabled public Decimal availableQty;
        @AuraEnabled public Decimal reorderLevel;
        @AuraEnabled public String stockStatus;
    }

    public class SalesOfficerCapabilitiesDTO {
        @AuraEnabled public Boolean canReadOrders;
        @AuraEnabled public Boolean canCreateOrders;
        @AuraEnabled public Boolean canEditOrders;
        @AuraEnabled public Boolean canReadOrderLines;
        @AuraEnabled public Boolean canCreateOrderLines;
        @AuraEnabled public Boolean canReadInvoices;
        @AuraEnabled public Boolean canCreateInvoices;
        @AuraEnabled public Boolean canEditInvoices;
        @AuraEnabled public Boolean canReadInventory;
    }

    public class SalesOfficerDashboardDTO {
        @AuraEnabled public Integer openOrders;
        @AuraEnabled public Integer partiallyFulfilledOrders;
        @AuraEnabled public Integer draftInvoices;
        @AuraEnabled public Integer overdueInvoices;
        @AuraEnabled public Integer lowStockRiskItems;
        @AuraEnabled public Decimal salesValue30d;
        @AuraEnabled public Decimal invoicedValue30d;
        @AuraEnabled public Decimal pipelineAmount;
        @AuraEnabled public Decimal openDemandQty;
        @AuraEnabled public Decimal availableStockQty;
        @AuraEnabled public Decimal fulfillmentRatePct;
        @AuraEnabled public Decimal invoiceCollectionPct;
        @AuraEnabled public SalesOfficerCapabilitiesDTO capabilities;
        @AuraEnabled public List<SalesOrderDTO> orderPipeline;
        @AuraEnabled public List<SalesInvoiceDTO> invoiceWorklist;
        @AuraEnabled public List<SalesRiskInventoryDTO> lowStockRisk;
    }

    @AuraEnabled(cacheable=true)
    public static List<Map<String, Object>> getObjectRecords(String objectApiName, Integer limitSize) {
        if (String.isBlank(objectApiName) || !ALLOWED_OBJECTS.contains(objectApiName)) {
            throw new AuraHandledException('Unsupported object: ' + objectApiName);
        }

        Integer safeLimit = (limitSize == null || limitSize <= 0 || limitSize > 200) ? 80 : limitSize;
        List<String> fieldCandidates = OBJECT_FIELDS.containsKey(objectApiName)
            ? OBJECT_FIELDS.get(objectApiName)
            : new List<String>{'Name'};

        Map<String, Schema.SObjectType> globalMap = Schema.getGlobalDescribe();
        Map<String, Schema.SObjectField> fieldsMap = globalMap.get(objectApiName).getDescribe().fields.getMap();

        List<String> selectedFields = new List<String>{'Id'};
        for (String f : fieldCandidates) {
            if (fieldsMap.containsKey(f)) {
                selectedFields.add(f);
            }
        }

        if (!selectedFields.contains('Name') && fieldsMap.containsKey('Name')) {
            selectedFields.add(1, 'Name');
        }

        String soql = 'SELECT ' + String.join(selectedFields, ',') +
            ' FROM ' + objectApiName +
            ' ORDER BY LastModifiedDate DESC LIMIT ' + safeLimit;

        List<SObject> records = Database.query(soql);
        List<Map<String, Object>> rows = new List<Map<String, Object>>();

        for (SObject rec : records) {
            Map<String, Object> row = new Map<String, Object>();
            for (String f : selectedFields) {
                row.put(f, rec.get(f));
            }
            rows.add(row);
        }

        return rows;
    }

    @AuraEnabled(cacheable=true)
    public static List<ProductCardDTO> getProducts(Integer limitSize) {
        Integer safeLimit = (limitSize == null || limitSize <= 0 || limitSize > 300) ? 120 : limitSize;

        List<Product__c> products = [
            SELECT Id, Name, SKU__c, Selling_Price__c, Cost_Price__c, Category__c,
                Is_Active__c, Description__c, Unit_of_Measure__c, Image__c
            FROM Product__c
            ORDER BY LastModifiedDate DESC
            LIMIT :safeLimit
        ];

        Map<Id, String> fileImageUrls = getLinkedProductImageUrls(new Set<Id>(new Map<Id, Product__c>(products).keySet()));

        List<ProductCardDTO> cards = new List<ProductCardDTO>();
        for (Product__c p : products) {
            ProductCardDTO dto = new ProductCardDTO();
            dto.id = p.Id;
            dto.name = p.Name;
            dto.sku = p.SKU__c;
            dto.sellingPrice = p.Selling_Price__c;
            dto.costPrice = p.Cost_Price__c;
            dto.category = p.Category__c;
            dto.isActive = p.Is_Active__c;
            dto.description = p.Description__c;
            dto.unitOfMeasure = p.Unit_of_Measure__c;
            dto.imageUrl = resolveImageUrl(p.Image__c, fileImageUrls.get(p.Id));
            cards.add(dto);
        }

        return cards;
    }

    @AuraEnabled(cacheable=true)
    public static ProcurementDashboardDTO getProcurementDashboard(Integer limitSize) {
        Integer safeLimit = (limitSize == null || limitSize <= 0 || limitSize > 12) ? 8 : limitSize;
        ProcurementDashboardDTO dashboard = new ProcurementDashboardDTO();
        dashboard.capabilities = getProcurementCapabilities();
        dashboard.statusLanes = initStatusLanes();
        dashboard.urgentPurchaseOrders = new List<ProcurementOrderDTO>();
        dashboard.recentPoLines = new List<ProcurementLineDTO>();
        dashboard.criticalInventory = new List<ProcurementInventoryDTO>();

        Map<String, ProcurementStatusLaneDTO> lanesByKey = new Map<String, ProcurementStatusLaneDTO>();
        for (ProcurementStatusLaneDTO lane : dashboard.statusLanes) {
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
            Boolean isOpen = status == null ||
                status == 'Draft' ||
                status == 'Submitted' ||
                status == 'Approved';

            if (isOpen) {
                openOrderCount++;
                if (dashboard.urgentPurchaseOrders.size() < safeLimit) {
                    dashboard.urgentPurchaseOrders.add(toProcurementOrderDTO(po, status));
                }
            }

            if (lanesByKey.containsKey(status)) {
                ProcurementStatusLaneDTO lane = lanesByKey.get(status);
                lane.count = lane.count + 1;
                if (lane.records.size() < safeLimit) {
                    lane.records.add(toProcurementOrderDTO(po, status));
                }
            }
        }
        dashboard.openPurchaseOrders = openOrderCount;

        dashboard.pendingApprovals = [
            SELECT count()
            FROM Stock_Transaction_Request__c
            WHERE Approval_Status__c = 'Submitted'
        ];

        dashboard.activeSuppliers = [
            SELECT count()
            FROM Supplier__c
            WHERE Is_Active__c = true
        ];

        List<Inventory__c> inventoryRows = [
            SELECT Id, Name, Product__r.Name, Warehouse__r.Name, Available_Qty__c, Reorder_Level__c, Stock_Status__c
            FROM Inventory__c
            WHERE Available_Qty__c != null
                AND Reorder_Level__c != null
            ORDER BY Available_Qty__c ASC
            LIMIT 200
        ];

        Integer lowStockCount = 0;
        for (Inventory__c inv : inventoryRows) {
            if (inv.Available_Qty__c <= inv.Reorder_Level__c) {
                lowStockCount++;
                if (dashboard.criticalInventory.size() < safeLimit) {
                    ProcurementInventoryDTO row = new ProcurementInventoryDTO();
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
            ProcurementLineDTO row = new ProcurementLineDTO();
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

    @AuraEnabled(cacheable=true)
    public static ManagerDashboardDTO getManagerDashboard(Integer limitSize) {
        Integer safeLimit = (limitSize == null || limitSize <= 0 || limitSize > 25) ? 10 : limitSize;
        ManagerDashboardDTO dashboard = new ManagerDashboardDTO();
        dashboard.capabilities = getManagerCapabilities();
        dashboard.procurementApprovalQueue = new List<ManagerRequestDTO>();
        dashboard.salesApprovalQueue = new List<ManagerRequestDTO>();
        dashboard.salesPipeline = new List<ManagerOrderDTO>();
        dashboard.procurementPipeline = new List<ManagerPurchaseOrderDTO>();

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
            ManagerRequestDTO row = new ManagerRequestDTO();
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
            WHERE Status__c = 'Draft'
                OR Status__c = 'Submitted'
                OR Status__c = 'Approved'
            ORDER BY Expected_Date__c ASC NULLS LAST, LastModifiedDate DESC
            LIMIT 200
        ];

        dashboard.openPurchaseOrders = purchaseOrders.size();
        for (Purchase_Order__c po : purchaseOrders) {
            if (dashboard.procurementPipeline.size() >= safeLimit) {
                break;
            }
            ManagerPurchaseOrderDTO row = new ManagerPurchaseOrderDTO();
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
            WHERE Status__c = 'Draft'
                OR Status__c = 'Confirmed'
                OR Status__c = 'Partially Fulfilled'
            ORDER BY Order_Date__c DESC NULLS LAST, LastModifiedDate DESC
            LIMIT 200
        ];

        dashboard.openSalesOrders = salesOrders.size();
        for (Order__c orderRow : salesOrders) {
            if (dashboard.salesPipeline.size() >= safeLimit) {
                break;
            }
            ManagerOrderDTO row = new ManagerOrderDTO();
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
            WHERE Available_Qty__c != null
                AND Reorder_Level__c != null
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
            WHERE Order_Date__c >= :fromDate
                AND Status__c != 'Cancelled'
        ]) {
            purchaseTotal30d = (Decimal) ar.get('total');
        }
        dashboard.purchaseValue30d = (purchaseTotal30d == null) ? 0 : purchaseTotal30d;

        Decimal salesTotal30d = 0;
        for (AggregateResult ar : [
            SELECT SUM(Total_Amount__c) total
            FROM Order__c
            WHERE Order_Date__c >= :fromDate
                AND Status__c != 'Cancelled'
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

        dashboard.fulfillmentRatePct = (totalLines > 0)
            ? (fulfilledLines / totalLines) * 100
            : 0;

        Decimal purchasePlusSales = dashboard.purchaseValue30d + dashboard.salesValue30d;
        dashboard.purchaseVsSalesPct = (purchasePlusSales > 0)
            ? (dashboard.purchaseValue30d / purchasePlusSales) * 100
            : 0;

        Decimal supplyPlusDemand = dashboard.supplyOpenQty + dashboard.demandOpenQty;
        dashboard.supplyVsDemandPct = (supplyPlusDemand > 0)
            ? (dashboard.supplyOpenQty / supplyPlusDemand) * 100
            : 0;

        return dashboard;
    }

    @AuraEnabled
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

        // Auto-mark parent PO as Received if all lines are now fully received
        if (line.Purchase_Order__c != null) {
            List<PO_Line__c> allPoLines = [
                SELECT Id, Quantity__c, Received_Qty__c
                FROM PO_Line__c
                WHERE Purchase_Order__c = :line.Purchase_Order__c
            ];
            
            Boolean allLinesFullyReceived = true;
            for (PO_Line__c poLine : allPoLines) {
                if (poLine.Quantity__c == null || poLine.Received_Qty__c == null || 
                    poLine.Received_Qty__c < poLine.Quantity__c) {
                    allLinesFullyReceived = false;
                    break;
                }
            }
            
            if (allLinesFullyReceived && allPoLines.size() > 0) {
                Purchase_Order__c po = new Purchase_Order__c(
                    Id = line.Purchase_Order__c,
                    Status__c = 'received'
                );
                try {
                    update po;
                } catch (DmlException e) {
                    System.debug('Info: Could not update parent PO status: ' + e.getMessage());
                }
            }
        }

        return line.Id;
    }

    @AuraEnabled(cacheable=true)
    public static WarehouseStaffDashboardDTO getWarehouseStaffDashboard(Integer limitSize) {
        Integer safeLimit = (limitSize == null || limitSize <= 0 || limitSize > 25) ? 10 : limitSize;
        Integer monitorLimit = 250;
        Id currentUserId = UserInfo.getUserId();

        WarehouseStaffDashboardDTO dashboard = new WarehouseStaffDashboardDTO();
        dashboard.capabilities = getWarehouseCapabilities();
        dashboard.myPendingQueue = new List<WarehouseRequestDTO>();
        dashboard.recentDecisions = new List<WarehouseRequestDTO>();
        dashboard.criticalInventory = new List<WarehouseInventoryDTO>();
        dashboard.inventoryMonitor = new List<WarehouseInventoryDTO>();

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
            WarehouseRequestDTO row = toWarehouseRequestDTO(req);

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
            WarehouseInventoryDTO row = new WarehouseInventoryDTO();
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

    @AuraEnabled(cacheable=true)
    public static SalesOfficerDashboardDTO getSalesOfficerDashboard(Integer limitSize) {
        Integer safeLimit = (limitSize == null || limitSize <= 0 || limitSize > 25) ? 10 : limitSize;
        SalesOfficerDashboardDTO dashboard = new SalesOfficerDashboardDTO();
        dashboard.capabilities = getSalesOfficerCapabilities();
        dashboard.orderPipeline = new List<SalesOrderDTO>();
        dashboard.invoiceWorklist = new List<SalesInvoiceDTO>();
        dashboard.lowStockRisk = new List<SalesRiskInventoryDTO>();

        List<Order__c> activeOrders = [
            SELECT Id, Order_Number__c, Customer_Name__c, Status__c, Order_Date__c, Total_Amount__c
            FROM Order__c
            WHERE Status__c = 'Draft'
                OR Status__c = 'Confirmed'
                OR Status__c = 'Partially Fulfilled'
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
                SalesOrderDTO row = new SalesOrderDTO();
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
            SELECT Id, Invoice_Number__c, Status__c, Due_Date__c, Total__c, Order__r.Order_Number__c, CreatedDate
            FROM Invoice__c
            ORDER BY Due_Date__c ASC NULLS LAST, LastModifiedDate DESC
            LIMIT 300
        ];

        Integer draftInvoiceCount = 0;
        Integer overdueInvoiceCount = 0;
        Decimal invoicedPaid30d = 0;
        Decimal invoicedTotal30d = 0;

        for (Invoice__c inv : invoices) {
            if (inv.Status__c == 'Draft') {
                draftInvoiceCount++;
            }

            Boolean isOverdue =
                inv.Status__c != 'Paid' &&
                inv.Status__c != 'Void' &&
                inv.Due_Date__c != null &&
                inv.Due_Date__c < todayDate;
            if (isOverdue) {
                overdueInvoiceCount++;
            }

            if (inv.CreatedDate.date() >= fromDate) {
                Decimal total = (inv.Total__c == null) ? 0 : inv.Total__c;
                invoicedTotal30d += total;
                if (inv.Status__c == 'Paid') {
                    invoicedPaid30d += total;
                }
            }

            if (dashboard.invoiceWorklist.size() < safeLimit && (inv.Status__c == 'Draft' || inv.Status__c == 'Sent' || isOverdue)) {
                SalesInvoiceDTO row = new SalesInvoiceDTO();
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
        dashboard.invoiceCollectionPct = (invoicedTotal30d > 0)
            ? (invoicedPaid30d / invoicedTotal30d) * 100
            : 0;

        Decimal salesTotal30d = 0;
        for (AggregateResult ar : [
            SELECT SUM(Total_Amount__c) total
            FROM Order__c
            WHERE Order_Date__c >= :fromDate
                AND Status__c != 'Cancelled'
        ]) {
            salesTotal30d = (Decimal) ar.get('total');
        }
        dashboard.salesValue30d = (salesTotal30d == null) ? 0 : salesTotal30d;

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
        dashboard.fulfillmentRatePct = (totalLines > 0)
            ? (fulfilledLines / totalLines) * 100
            : 0;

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
                    SalesRiskInventoryDTO row = new SalesRiskInventoryDTO();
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

    private static ProcurementCapabilitiesDTO getProcurementCapabilities() {
        ProcurementCapabilitiesDTO c = new ProcurementCapabilitiesDTO();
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

    private static ManagerCapabilitiesDTO getManagerCapabilities() {
        ManagerCapabilitiesDTO c = new ManagerCapabilitiesDTO();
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

    private static WarehouseCapabilitiesDTO getWarehouseCapabilities() {
        WarehouseCapabilitiesDTO c = new WarehouseCapabilitiesDTO();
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

    private static SalesOfficerCapabilitiesDTO getSalesOfficerCapabilities() {
        SalesOfficerCapabilitiesDTO c = new SalesOfficerCapabilitiesDTO();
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

    private static WarehouseRequestDTO toWarehouseRequestDTO(Stock_Transaction_Request__c req) {
        WarehouseRequestDTO row = new WarehouseRequestDTO();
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

    private static List<ProcurementStatusLaneDTO> initStatusLanes() {
        List<ProcurementStatusLaneDTO> lanes = new List<ProcurementStatusLaneDTO>();
        lanes.add(buildLane('Draft', 'Draft'));
        lanes.add(buildLane('Submitted', 'Submitted'));
        lanes.add(buildLane('Approved', 'Approved'));
        lanes.add(buildLane('Received', 'Received'));
        return lanes;
    }

    private static ProcurementStatusLaneDTO buildLane(String key, String label) {
        ProcurementStatusLaneDTO lane = new ProcurementStatusLaneDTO();
        lane.key = key;
        lane.label = label;
        lane.count = 0;
        lane.records = new List<ProcurementOrderDTO>();
        return lane;
    }

    private static String normalizeProcurementStatus(String status) {
        return String.isBlank(status) ? 'Draft' : status;
    }

    private static ProcurementOrderDTO toProcurementOrderDTO(Purchase_Order__c po, String status) {
        ProcurementOrderDTO row = new ProcurementOrderDTO();
        row.id = po.Id;
        row.name = po.Name;
        row.poNumber = po.PO_Number__c;
        row.supplierName = (po.Supplier__r == null) ? null : po.Supplier__r.Name;
        row.status = status;
        row.expectedDate = po.Expected_Date__c;
        row.totalAmount = po.Total_Amount__c;
        return row;
    }

    private static Map<Id, String> getLinkedProductImageUrls(Set<Id> productIds) {
        Map<Id, String> results = new Map<Id, String>();
        if (productIds == null || productIds.isEmpty()) {
            return results;
        }

        List<ContentDocumentLink> links = [
            SELECT LinkedEntityId, ContentDocument.LatestPublishedVersionId
            FROM ContentDocumentLink
            WHERE LinkedEntityId IN :productIds
            ORDER BY SystemModstamp DESC
        ];

        for (ContentDocumentLink link : links) {
            if (!results.containsKey(link.LinkedEntityId) &&
                link.ContentDocument != null &&
                link.ContentDocument.LatestPublishedVersionId != null) {
                results.put(
                    link.LinkedEntityId,
                    '/sfc/servlet.shepherd/version/download/' + link.ContentDocument.LatestPublishedVersionId
                );
            }
        }

        return results;
    }

    private static String resolveImageUrl(String imageFieldValue, String linkedFileUrl) {
        if (!String.isBlank(imageFieldValue)) {
            String trimmed = imageFieldValue.trim();

            // HTML field values can contain full img tags. Extract src when present.
            String extractedSrc = extractImageSrcFromHtml(trimmed);
            if (!String.isBlank(extractedSrc)) {
                trimmed = extractedSrc.trim();
            }

            if (trimmed.startsWith('http://') || trimmed.startsWith('https://') ||
                trimmed.startsWith('/sfc/') || trimmed.startsWith('/resource/') ||
                trimmed.startsWith('data:image/')) {
                return trimmed;
            }

            String idBasedUrl = resolveIdBasedImageUrl(trimmed);
            if (!String.isBlank(idBasedUrl)) {
                return idBasedUrl;
            }
        }

        return String.isBlank(linkedFileUrl) ? null : linkedFileUrl;
    }

    private static String extractImageSrcFromHtml(String rawValue) {
        if (String.isBlank(rawValue)) {
            return null;
        }

        String lower = rawValue.toLowerCase();
        Integer srcIdx = lower.indexOf('src=');
        if (srcIdx < 0) {
            return null;
        }

        Integer valueStart = srcIdx + 4;
        if (valueStart >= rawValue.length()) {
            return null;
        }

        String quoteChar = rawValue.substring(valueStart, valueStart + 1);
        if (quoteChar == '"' || quoteChar == '\'') {
            Integer valueEnd = rawValue.indexOf(quoteChar, valueStart + 1);
            if (valueEnd > valueStart + 1) {
                return rawValue.substring(valueStart + 1, valueEnd);
            }
            return null;
        }

        Integer endSpace = rawValue.indexOf(' ', valueStart);
        Integer endTag = rawValue.indexOf('>', valueStart);
        Integer valueEndNoQuote;
        if (endSpace < 0) {
            valueEndNoQuote = endTag;
        } else if (endTag < 0) {
            valueEndNoQuote = endSpace;
        } else {
            valueEndNoQuote = Math.min(endSpace, endTag);
        }

        if (valueEndNoQuote > valueStart) {
            return rawValue.substring(valueStart, valueEndNoQuote);
        }

        return rawValue.substring(valueStart);
    }

    private static String resolveIdBasedImageUrl(String maybeId) {
        if (String.isBlank(maybeId) || (maybeId.length() != 15 && maybeId.length() != 18)) {
            return null;
        }

        String prefix = maybeId.substring(0, 3);

        // 068 = ContentVersion, 069 = ContentDocument
        if (prefix == '068') {
            return '/sfc/servlet.shepherd/version/download/' + maybeId;
        }
        if (prefix == '069') {
            return '/sfc/servlet.shepherd/document/download/' + maybeId;
        }

        return '/sfc/servlet.shepherd/document/download/' + maybeId;
    }
}
