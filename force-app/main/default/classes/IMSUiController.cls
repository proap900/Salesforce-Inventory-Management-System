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
        @AuraEnabled public Boolean canCreateStockRequests;
    }

    public class ProcurementStatusLaneDTO {
        @AuraEnabled public String key;
        @AuraEnabled public String label;
        @AuraEnabled public Integer count;
        @AuraEnabled public List<ProcurementOrderDTO> records;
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
            ORDER BY LastModifiedDate DESC
            LIMIT 200
        ];

        Integer openOrderCount = 0;
        for (Purchase_Order__c po : purchaseOrders) {
            String status = po.Status__c;
            Boolean isOpen = status == null ||
                status == 'Draft' ||
                status == 'Submitted' ||
                status == 'Approved';

            if (isOpen) {
                openOrderCount++;
                if (dashboard.urgentPurchaseOrders.size() < safeLimit) {
                    ProcurementOrderDTO row = new ProcurementOrderDTO();
                    row.id = po.Id;
                    row.name = po.Name;
                    row.poNumber = po.PO_Number__c;
                    row.supplierName = (po.Supplier__r == null) ? null : po.Supplier__r.Name;
                    row.status = po.Status__c;
                    row.expectedDate = po.Expected_Date__c;
                    row.totalAmount = po.Total_Amount__c;
                    dashboard.urgentPurchaseOrders.add(row);
                }
            }

            if (lanesByKey.containsKey(status)) {
                ProcurementStatusLaneDTO lane = lanesByKey.get(status);
                lane.count = lane.count + 1;
                if (lane.records.size() < safeLimit) {
                    ProcurementOrderDTO laneRow = new ProcurementOrderDTO();
                    laneRow.id = po.Id;
                    laneRow.name = po.Name;
                    laneRow.poNumber = po.PO_Number__c;
                    laneRow.supplierName = (po.Supplier__r == null) ? null : po.Supplier__r.Name;
                    laneRow.status = po.Status__c;
                    laneRow.expectedDate = po.Expected_Date__c;
                    laneRow.totalAmount = po.Total_Amount__c;
                    lane.records.add(laneRow);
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

        Schema.DescribeSObjectResult requestDesc = globalMap.get('Stock_Transaction_Request__c').getDescribe();
        c.canCreateStockRequests = requestDesc.isCreateable();

        return c;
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
