public with sharing class IMSExperienceController {
    public class DashboardData {
        @AuraEnabled public Integer activeProductCount;
        @AuraEnabled public Integer warehouseCount;
        @AuraEnabled public Integer lowStockCount;
        @AuraEnabled public Integer openPurchaseOrderCount;
        @AuraEnabled public Integer openOrderCount;
        @AuraEnabled public List<LowStockItem> lowStockItems;
        @AuraEnabled public List<TransactionItem> recentTransactions;
    }

    public class LowStockItem {
        @AuraEnabled public Id inventoryId;
        @AuraEnabled public String inventoryUrl;
        @AuraEnabled public String productName;
        @AuraEnabled public String sku;
        @AuraEnabled public String warehouseName;
        @AuraEnabled public Decimal quantity;
        @AuraEnabled public Decimal reorderLevel;
        @AuraEnabled public String stockStatus;
    }

    public class TransactionItem {
        @AuraEnabled public Id transactionId;
        @AuraEnabled public String transactionUrl;
        @AuraEnabled public String transactionNumber;
        @AuraEnabled public String type;
        @AuraEnabled public Decimal quantity;
        @AuraEnabled public Datetime transactionDate;
        @AuraEnabled public String productName;
        @AuraEnabled public String warehouseName;
    }

    public class ProductGridItem {
        @AuraEnabled public Id productId;
        @AuraEnabled public String name;
        @AuraEnabled public String sku;
        @AuraEnabled public String category;
        @AuraEnabled public Decimal sellingPrice;
        @AuraEnabled public String unitOfMeasure;
        @AuraEnabled public String description;
        @AuraEnabled public String imageUrl;
        @AuraEnabled public Decimal totalQuantity;
        @AuraEnabled public String stockStatus;
    }

    public class CustomerInteractionData {
        @AuraEnabled public List<OrderSummary> orders;
        @AuraEnabled public List<InvoiceSummary> invoices;
    }

    public class OrderSummary {
        @AuraEnabled public Id orderId;
        @AuraEnabled public String orderUrl;
        @AuraEnabled public String orderNumber;
        @AuraEnabled public String customerName;
        @AuraEnabled public String customerEmail;
        @AuraEnabled public String status;
        @AuraEnabled public Decimal totalAmount;
        @AuraEnabled public Date orderDate;
    }

    public class InvoiceSummary {
        @AuraEnabled public Id invoiceId;
        @AuraEnabled public String invoiceUrl;
        @AuraEnabled public String invoiceNumber;
        @AuraEnabled public String customerName;
        @AuraEnabled public String status;
        @AuraEnabled public Decimal total;
        @AuraEnabled public Date dueDate;
    }

    @AuraEnabled(cacheable=true)
    public static DashboardData getDashboardData() {
        DashboardData data = new DashboardData();
        data.activeProductCount = [SELECT COUNT() FROM Product__c WHERE Is_Active__c = true];
        data.warehouseCount = [SELECT COUNT() FROM Warehouse__c];
        data.openPurchaseOrderCount = [SELECT COUNT() FROM Purchase_Order__c WHERE Status__c != 'Closed'];
        data.openOrderCount = [SELECT COUNT() FROM Order__c WHERE Status__c != 'Closed'];

        List<LowStockItem> lowStockItems = new List<LowStockItem>();
        for (Inventory__c inventoryRecord : [
            SELECT Id, Quantity__c, Reorder_Level__c, Stock_Status__c,
                   Product__r.Name, Product__r.SKU__c, Warehouse__r.Name
            FROM Inventory__c
            ORDER BY LastModifiedDate DESC
            LIMIT 300
        ]) {
            Decimal quantity = inventoryRecord.Quantity__c == null ? 0 : inventoryRecord.Quantity__c;
            Decimal reorderLevel = inventoryRecord.Reorder_Level__c == null ? 0 : inventoryRecord.Reorder_Level__c;
            if (quantity <= reorderLevel) {
                LowStockItem item = new LowStockItem();
                item.inventoryId = inventoryRecord.Id;
                item.inventoryUrl = '/lightning/r/Inventory__c/' + inventoryRecord.Id + '/view';
                item.productName = inventoryRecord.Product__r == null ? null : inventoryRecord.Product__r.Name;
                item.sku = inventoryRecord.Product__r == null ? null : inventoryRecord.Product__r.SKU__c;
                item.warehouseName = inventoryRecord.Warehouse__r == null ? null : inventoryRecord.Warehouse__r.Name;
                item.quantity = inventoryRecord.Quantity__c;
                item.reorderLevel = inventoryRecord.Reorder_Level__c;
                item.stockStatus = inventoryRecord.Stock_Status__c;
                lowStockItems.add(item);
            }
        }
        data.lowStockItems = lowStockItems;
        data.lowStockCount = lowStockItems.size();

        List<TransactionItem> recentTransactions = new List<TransactionItem>();
        for (Stock_Transaction__c stockTransaction : [
            SELECT Id, Transaction_Number__c, Type__c, Quantity__c, Transaction_Date__c,
                   Inventory__r.Product__r.Name, Inventory__r.Warehouse__r.Name
            FROM Stock_Transaction__c
            ORDER BY Transaction_Date__c DESC, CreatedDate DESC
            LIMIT 10
        ]) {
            TransactionItem item = new TransactionItem();
            item.transactionId = stockTransaction.Id;
                item.transactionUrl = '/lightning/r/Stock_Transaction__c/' + stockTransaction.Id + '/view';
            item.transactionNumber = stockTransaction.Transaction_Number__c;
            item.type = stockTransaction.Type__c;
            item.quantity = stockTransaction.Quantity__c;
            item.transactionDate = stockTransaction.Transaction_Date__c;
            item.productName = stockTransaction.Inventory__r == null || stockTransaction.Inventory__r.Product__r == null
                ? null
                : stockTransaction.Inventory__r.Product__r.Name;
            item.warehouseName = stockTransaction.Inventory__r == null || stockTransaction.Inventory__r.Warehouse__r == null
                ? null
                : stockTransaction.Inventory__r.Warehouse__r.Name;
            recentTransactions.add(item);
        }
        data.recentTransactions = recentTransactions;

        return data;
    }

    @AuraEnabled(cacheable=true)
    public static List<ProductGridItem> getProductGridData() {
        Map<Id, Decimal> productStockMap = new Map<Id, Decimal>();
        Map<Id, String> productStatusMap = new Map<Id, String>();
        for (AggregateResult ar : [
            SELECT Product__c pid, SUM(Quantity__c) totalQty, MIN(Stock_Status__c) minStatus
            FROM Inventory__c
            GROUP BY Product__c
        ]) {
            productStockMap.put((Id)ar.get('pid'), (Decimal)ar.get('totalQty'));
            productStatusMap.put((Id)ar.get('pid'), (String)ar.get('minStatus'));
        }

        List<ProductGridItem> items = new List<ProductGridItem>();
        for (Product__c productRecord : [
            SELECT Id, Name, SKU__c, Category__c, Selling_Price__c, Unit_of_Measure__c, Description__c, Image__c
            FROM Product__c
            WHERE Is_Active__c = true
            ORDER BY Name
            LIMIT 100
        ]) {
            ProductGridItem item = new ProductGridItem();
            item.productId = productRecord.Id;
            item.name = productRecord.Name;
            item.sku = productRecord.SKU__c;
            item.category = productRecord.Category__c;
            item.sellingPrice = productRecord.Selling_Price__c;
            item.unitOfMeasure = productRecord.Unit_of_Measure__c;
            item.description = productRecord.Description__c;
            item.imageUrl = productRecord.Image__c;
            item.totalQuantity = productStockMap.containsKey(productRecord.Id) ? productStockMap.get(productRecord.Id) : 0;
            item.stockStatus = productStatusMap.get(productRecord.Id);
            items.add(item);
        }
        return items;
    }

    @AuraEnabled(cacheable=true)
    public static CustomerInteractionData getCustomerInteractionData(String searchTerm) {
        String normalizedSearch = String.isBlank(searchTerm) ? null : '%' + String.escapeSingleQuotes(searchTerm.trim()) + '%';

        List<Order__c> orders;
        if (normalizedSearch == null) {
            orders = [
                SELECT Id, Order_Number__c, Customer_Name__c, Customer_Email__c, Status__c, Total_Amount__c, Order_Date__c
                FROM Order__c
                ORDER BY LastModifiedDate DESC
                LIMIT 25
            ];
        } else {
            orders = [
                SELECT Id, Order_Number__c, Customer_Name__c, Customer_Email__c, Status__c, Total_Amount__c, Order_Date__c
                FROM Order__c
                WHERE Customer_Name__c LIKE :normalizedSearch
                   OR Customer_Email__c LIKE :normalizedSearch
                   OR Order_Number__c LIKE :normalizedSearch
                ORDER BY LastModifiedDate DESC
                LIMIT 25
            ];
        }

        List<Invoice__c> invoices;
        if (normalizedSearch == null) {
            invoices = [
                SELECT Id, Invoice_Number__c, Status__c, Total__c, Due_Date__c, Order__r.Customer_Name__c
                FROM Invoice__c
                ORDER BY LastModifiedDate DESC
                LIMIT 25
            ];
        } else {
            invoices = [
                SELECT Id, Invoice_Number__c, Status__c, Total__c, Due_Date__c, Order__r.Customer_Name__c
                FROM Invoice__c
                WHERE Invoice_Number__c LIKE :normalizedSearch
                   OR Order__r.Customer_Name__c LIKE :normalizedSearch
                ORDER BY LastModifiedDate DESC
                LIMIT 25
            ];
        }

        CustomerInteractionData data = new CustomerInteractionData();
        data.orders = new List<OrderSummary>();
        data.invoices = new List<InvoiceSummary>();

        for (Order__c orderRecord : orders) {
            OrderSummary orderSummary = new OrderSummary();
            orderSummary.orderId = orderRecord.Id;
            orderSummary.orderUrl = '/lightning/r/Order__c/' + orderRecord.Id + '/view';
            orderSummary.orderNumber = orderRecord.Order_Number__c;
            orderSummary.customerName = orderRecord.Customer_Name__c;
            orderSummary.customerEmail = orderRecord.Customer_Email__c;
            orderSummary.status = orderRecord.Status__c;
            orderSummary.totalAmount = orderRecord.Total_Amount__c;
            orderSummary.orderDate = orderRecord.Order_Date__c;
            data.orders.add(orderSummary);
        }

        for (Invoice__c invoiceRecord : invoices) {
            InvoiceSummary invoiceSummary = new InvoiceSummary();
            invoiceSummary.invoiceId = invoiceRecord.Id;
            invoiceSummary.invoiceUrl = '/lightning/r/Invoice__c/' + invoiceRecord.Id + '/view';
            invoiceSummary.invoiceNumber = invoiceRecord.Invoice_Number__c;
            invoiceSummary.customerName = invoiceRecord.Order__r == null ? null : invoiceRecord.Order__r.Customer_Name__c;
            invoiceSummary.status = invoiceRecord.Status__c;
            invoiceSummary.total = invoiceRecord.Total__c;
            invoiceSummary.dueDate = invoiceRecord.Due_Date__c;
            data.invoices.add(invoiceSummary);
        }

        return data;
    }
}