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
    'Product__c' => new List<String>{
      'Name',
      'SKU__c',
      'Category__c',
      'Selling_Price__c',
      'Cost_Price__c',
      'Margin__c',
      'Description__c',
      'Unit_of_Measure__c',
      'Is_Active__c',
      'Image__c'
    },
    'Inventory__c' => new List<String>{
      'Name',
      'Product__c',
      'Warehouse__c',
      'Quantity__c',
      'Reserved_Qty__c',
      'Available_Qty__c',
      'Stock_Status__c',
      'Reorder_Level__c',
      'Max_Level__c',
      'Last_Count_Date__c'
    },
    'Warehouse__c' => new List<String>{
      'Name',
      'Location__c',
      'Manager__c',
      'Capacity__c',
      'Current_Utilization__c',
      'Utilization_Pct__c',
      'Is_Active__c'
    },
    'Supplier__c' => new List<String>{
      'Name',
      'Contact_Person__c',
      'Email__c',
      'Phone__c',
      'Lead_Time_Days__c',
      'Rating__c',
      'Is_Active__c'
    },
    'Purchase_Order__c' => new List<String>{
      'Name',
      'PO_Number__c',
      'Supplier__c',
      'Warehouse__c',
      'Order_Date__c',
      'Expected_Date__c',
      'Status__c',
      'Total_Amount__c',
      'Approved_By__c',
      'Approved_Date__c'
    },
    'PO_Line__c' => new List<String>{
      'Name',
      'Purchase_Order__c',
      'Product__c',
      'Quantity__c',
      'Received_Qty__c',
      'Unit_Price__c',
      'Line_Total__c',
      'Is_Fully_Received__c'
    },
    'Order__c' => new List<String>{
      'Name',
      'Order_Number__c',
      'Customer_Name__c',
      'Customer_Email__c',
      'Order_Date__c',
      'Status__c',
      'Shipping_Method__c',
      'Warehouse__c',
      'Line_Count__c',
      'Fulfilled_Line_Count__c',
      'Fulfillment_Status__c',
      'Total_Amount__c'
    },
    'Order_Line_Item__c' => new List<String>{
      'Name',
      'Order__c',
      'Product__c',
      'Quantity__c',
      'Shipped_Qty__c',
      'Unit_Price__c',
      'Line_Total__c',
      'Reserved__c',
      'Is_Fulfilled__c'
    },
    'Stock_Transaction_Request__c' => new List<String>{
      'Name',
      'Inventory__c',
      'Type__c',
      'Quantity__c',
      'Approval_Status__c',
      'Source_Type__c',
      'Out_Reason__c',
      'Requested_By__c',
      'Requested_Date__c',
      'Approved_By__c',
      'Approved_Date__c',
      'Reference__c'
    },
    'Stock_Transaction__c' => new List<String>{
      'Name',
      'Transaction_Number__c',
      'Transaction_Date__c',
      'Type__c',
      'Inventory__c',
      'Quantity__c',
      'Source_Warehouse__c',
      'Dest_Warehouse__c',
      'Performed_By__c',
      'Notes__c'
    },
    'Invoice__c' => new List<String>{
      'Name',
      'Invoice_Number__c',
      'Order__c',
      'Amount__c',
      'Tax__c',
      'Total__c',
      'Status__c',
      'Due_Date__c',
      'Paid_Date__c'
    }
  };

  public class ProductCardDTO {
    @AuraEnabled
    public Id id;
    @AuraEnabled
    public String name;
    @AuraEnabled
    public String sku;
    @AuraEnabled
    public Decimal sellingPrice;
    @AuraEnabled
    public Decimal costPrice;
    @AuraEnabled
    public String category;
    @AuraEnabled
    public Boolean isActive;
    @AuraEnabled
    public String description;
    @AuraEnabled
    public String unitOfMeasure;
    @AuraEnabled
    public String imageUrl;
  }

  public class ProcurementOrderDTO {
    @AuraEnabled
    public Id id;
    @AuraEnabled
    public String name;
    @AuraEnabled
    public String poNumber;
    @AuraEnabled
    public String supplierName;
    @AuraEnabled
    public String status;
    @AuraEnabled
    public Date expectedDate;
    @AuraEnabled
    public Decimal totalAmount;
  }

  public class ProcurementInventoryDTO {
    @AuraEnabled
    public Id id;
    @AuraEnabled
    public String name;
    @AuraEnabled
    public String productName;
    @AuraEnabled
    public String warehouseName;
    @AuraEnabled
    public Decimal availableQty;
    @AuraEnabled
    public Decimal reorderLevel;
    @AuraEnabled
    public String stockStatus;
  }

  public class ProcurementDashboardDTO {
    @AuraEnabled
    public Integer openPurchaseOrders;
    @AuraEnabled
    public Integer pendingApprovals;
    @AuraEnabled
    public Integer lowStockItems;
    @AuraEnabled
    public Integer activeSuppliers;
    @AuraEnabled
    public ProcurementCapabilitiesDTO capabilities;
    @AuraEnabled
    public List<ProcurementStatusLaneDTO> statusLanes;
    @AuraEnabled
    public List<ProcurementOrderDTO> urgentPurchaseOrders;
    @AuraEnabled
    public List<ProcurementLineDTO> recentPoLines;
    @AuraEnabled
    public List<ProcurementInventoryDTO> criticalInventory;
  }

  public class ProcurementLineDTO {
    @AuraEnabled
    public Id id;
    @AuraEnabled
    public String name;
    @AuraEnabled
    public String poNumber;
    @AuraEnabled
    public String productName;
    @AuraEnabled
    public Decimal quantity;
    @AuraEnabled
    public Decimal receivedQty;
    @AuraEnabled
    public Decimal unitPrice;
  }

  public class ProcurementCapabilitiesDTO {
    @AuraEnabled
    public Boolean canReadPurchaseOrders;
    @AuraEnabled
    public Boolean canCreatePurchaseOrders;
    @AuraEnabled
    public Boolean canEditPurchaseOrders;
    @AuraEnabled
    public Boolean canDeletePurchaseOrders;
    @AuraEnabled
    public Boolean canReadPoLines;
    @AuraEnabled
    public Boolean canCreatePoLines;
    @AuraEnabled
    public Boolean canEditPoLines;
    @AuraEnabled
    public Boolean canReadSuppliers;
    @AuraEnabled
    public Boolean canCreateSuppliers;
    @AuraEnabled
    public Boolean canEditSuppliers;
    @AuraEnabled
    public Boolean canReadInventory;
  }

  public class ProcurementStatusLaneDTO {
    @AuraEnabled
    public String key;
    @AuraEnabled
    public String label;
    @AuraEnabled
    public Integer count;
    @AuraEnabled
    public List<ProcurementOrderDTO> records;
  }

  public class ManagerRequestDTO {
    @AuraEnabled
    public Id id;
    @AuraEnabled
    public String name;
    @AuraEnabled
    public String type;
    @AuraEnabled
    public String status;
    @AuraEnabled
    public Decimal quantity;
    @AuraEnabled
    public String inventoryName;
    @AuraEnabled
    public String sourceType;
    @AuraEnabled
    public String outReason;
    @AuraEnabled
    public String requestedByName;
    @AuraEnabled
    public Datetime requestedDate;
    @AuraEnabled
    public String reference;
  }

  public class ManagerOrderDTO {
    @AuraEnabled
    public Id id;
    @AuraEnabled
    public String orderNumber;
    @AuraEnabled
    public String customerName;
    @AuraEnabled
    public String status;
    @AuraEnabled
    public Date orderDate;
    @AuraEnabled
    public Decimal totalAmount;
  }

  public class ManagerPurchaseOrderDTO {
    @AuraEnabled
    public Id id;
    @AuraEnabled
    public String poNumber;
    @AuraEnabled
    public String supplierName;
    @AuraEnabled
    public String status;
    @AuraEnabled
    public Date expectedDate;
    @AuraEnabled
    public Decimal totalAmount;
  }

  public class ManagerCapabilitiesDTO {
    @AuraEnabled
    public Boolean canReadOrders;
    @AuraEnabled
    public Boolean canReadPurchaseOrders;
    @AuraEnabled
    public Boolean canReadStockRequests;
    @AuraEnabled
    public Boolean canApproveStockRequests;
    @AuraEnabled
    public Boolean canCreateStockTransactions;
  }

  public class ManagerDashboardDTO {
    @AuraEnabled
    public Integer pendingApprovals;
    @AuraEnabled
    public Integer pendingProcurementApprovals;
    @AuraEnabled
    public Integer pendingSalesApprovals;
    @AuraEnabled
    public Integer openPurchaseOrders;
    @AuraEnabled
    public Integer openSalesOrders;
    @AuraEnabled
    public Integer lowStockItems;
    @AuraEnabled
    public Decimal purchaseValue30d;
    @AuraEnabled
    public Decimal salesValue30d;
    @AuraEnabled
    public Decimal supplyOpenQty;
    @AuraEnabled
    public Decimal demandOpenQty;
    @AuraEnabled
    public Decimal fulfillmentRatePct;
    @AuraEnabled
    public Decimal purchaseVsSalesPct;
    @AuraEnabled
    public Decimal supplyVsDemandPct;
    @AuraEnabled
    public ManagerCapabilitiesDTO capabilities;
    @AuraEnabled
    public List<ManagerRequestDTO> procurementApprovalQueue;
    @AuraEnabled
    public List<ManagerRequestDTO> salesApprovalQueue;
    @AuraEnabled
    public List<ManagerOrderDTO> salesPipeline;
    @AuraEnabled
    public List<ManagerPurchaseOrderDTO> procurementPipeline;
  }

  public class WarehouseRequestDTO {
    @AuraEnabled
    public Id id;
    @AuraEnabled
    public String name;
    @AuraEnabled
    public String type;
    @AuraEnabled
    public String status;
    @AuraEnabled
    public Decimal quantity;
    @AuraEnabled
    public String inventoryName;
    @AuraEnabled
    public String sourceType;
    @AuraEnabled
    public String outReason;
    @AuraEnabled
    public Datetime requestedDate;
    @AuraEnabled
    public String managerRemarks;
    @AuraEnabled
    public String reference;
  }

  public class WarehouseInventoryDTO {
    @AuraEnabled
    public Id id;
    @AuraEnabled
    public String name;
    @AuraEnabled
    public String productName;
    @AuraEnabled
    public String warehouseName;
    @AuraEnabled
    public Decimal quantity;
    @AuraEnabled
    public Decimal availableQty;
    @AuraEnabled
    public Decimal reorderLevel;
    @AuraEnabled
    public Decimal maxLevel;
    @AuraEnabled
    public Date lastCountDate;
    @AuraEnabled
    public String stockStatus;
  }

  public class WarehouseCapabilitiesDTO {
    @AuraEnabled
    public Boolean canReadInventory;
    @AuraEnabled
    public Boolean canEditInventory;
    @AuraEnabled
    public Boolean canReadRequests;
    @AuraEnabled
    public Boolean canCreateRequests;
    @AuraEnabled
    public Boolean canEditRequests;
  }

  public class WarehouseStaffDashboardDTO {
    @AuraEnabled
    public Integer myDraftRequests;
    @AuraEnabled
    public Integer mySubmittedRequests;
    @AuraEnabled
    public Integer myRejectedRequests;
    @AuraEnabled
    public Integer lowStockItems;
    @AuraEnabled
    public Decimal inRequests30d;
    @AuraEnabled
    public Decimal outRequests30d;
    @AuraEnabled
    public Decimal requestApprovalRatePct;
    @AuraEnabled
    public WarehouseCapabilitiesDTO capabilities;
    @AuraEnabled
    public List<WarehouseRequestDTO> myPendingQueue;
    @AuraEnabled
    public List<WarehouseRequestDTO> recentDecisions;
    @AuraEnabled
    public List<WarehouseInventoryDTO> criticalInventory;
    @AuraEnabled
    public List<WarehouseInventoryDTO> inventoryMonitor;
  }

  public class SalesOrderDTO {
    @AuraEnabled
    public Id id;
    @AuraEnabled
    public String orderNumber;
    @AuraEnabled
    public String customerName;
    @AuraEnabled
    public String status;
    @AuraEnabled
    public Date orderDate;
    @AuraEnabled
    public Decimal totalAmount;
  }

  public class SalesInvoiceDTO {
    @AuraEnabled
    public Id id;
    @AuraEnabled
    public String invoiceNumber;
    @AuraEnabled
    public String status;
    @AuraEnabled
    public Date dueDate;
    @AuraEnabled
    public Decimal total;
    @AuraEnabled
    public String orderNumber;
  }

  public class SalesRiskInventoryDTO {
    @AuraEnabled
    public Id id;
    @AuraEnabled
    public String productName;
    @AuraEnabled
    public String warehouseName;
    @AuraEnabled
    public Decimal availableQty;
    @AuraEnabled
    public Decimal reorderLevel;
    @AuraEnabled
    public String stockStatus;
  }

  public class SalesOfficerCapabilitiesDTO {
    @AuraEnabled
    public Boolean canReadOrders;
    @AuraEnabled
    public Boolean canCreateOrders;
    @AuraEnabled
    public Boolean canEditOrders;
    @AuraEnabled
    public Boolean canReadOrderLines;
    @AuraEnabled
    public Boolean canCreateOrderLines;
    @AuraEnabled
    public Boolean canReadInvoices;
    @AuraEnabled
    public Boolean canCreateInvoices;
    @AuraEnabled
    public Boolean canEditInvoices;
    @AuraEnabled
    public Boolean canReadInventory;
  }

  public class SalesOfficerDashboardDTO {
    @AuraEnabled
    public Integer openOrders;
    @AuraEnabled
    public Integer partiallyFulfilledOrders;
    @AuraEnabled
    public Integer draftInvoices;
    @AuraEnabled
    public Integer overdueInvoices;
    @AuraEnabled
    public Integer lowStockRiskItems;
    @AuraEnabled
    public Decimal salesValue30d;
    @AuraEnabled
    public Decimal invoicedValue30d;
    @AuraEnabled
    public Decimal revenueRecognitionPct;
    @AuraEnabled
    public Decimal pipelineAmount;
    @AuraEnabled
    public Decimal openDemandQty;
    @AuraEnabled
    public Decimal availableStockQty;
    @AuraEnabled
    public Decimal fulfillmentRatePct;
    @AuraEnabled
    public Decimal invoiceCollectionPct;
    @AuraEnabled
    public Decimal avgOrderValue;
    @AuraEnabled
    public Integer totalOrders30d;
    @AuraEnabled
    public Decimal avgPaymentDays;
    @AuraEnabled
    public SalesOfficerCapabilitiesDTO capabilities;
    @AuraEnabled
    public List<SalesOrderDTO> orderPipeline;
    @AuraEnabled
    public List<SalesInvoiceDTO> invoiceWorklist;
    @AuraEnabled
    public List<SalesRiskInventoryDTO> lowStockRisk;
  }

  @AuraEnabled(cacheable=true)
  public static List<Map<String, Object>> getObjectRecords(
    String objectApiName,
    Integer limitSize
  ) {
    return IMSUiRecordService.getObjectRecords(objectApiName, limitSize);
  }

  @AuraEnabled(cacheable=true)
  public static List<ProductCardDTO> getProducts(Integer limitSize) {
    return IMSUiRecordService.getProducts(limitSize);
  }

  @AuraEnabled(cacheable=true)
  public static ProcurementDashboardDTO getProcurementDashboard(
    Integer limitSize
  ) {
    return IMSUiRoleDashboardService.getProcurementDashboard(limitSize);
  }

  @AuraEnabled(cacheable=true)
  public static ManagerDashboardDTO getManagerDashboard(Integer limitSize) {
    return IMSUiRoleDashboardService.getManagerDashboard(limitSize);
  }

  @AuraEnabled
  public static Id updatePoLineReceivedQty(Id poLineId, Decimal receivedQty) {
    return IMSUiRoleDashboardService.updatePoLineReceivedQty(
      poLineId,
      receivedQty
    );
  }

  @AuraEnabled(cacheable=true)
  public static WarehouseStaffDashboardDTO getWarehouseStaffDashboard(
    Integer limitSize
  ) {
    return IMSUiRoleDashboardService.getWarehouseStaffDashboard(limitSize);
  }

  @AuraEnabled(cacheable=true)
  public static SalesOfficerDashboardDTO getSalesOfficerDashboard(
    Integer limitSize
  ) {
    return IMSUiRoleDashboardService.getSalesOfficerDashboard(limitSize);
  }
}
