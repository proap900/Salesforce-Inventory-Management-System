public with sharing class InvoiceBillController {
  @AuraEnabled(cacheable=true)
  public static InvoiceBillData getInvoiceBillData(Id invoiceId) {
    if (invoiceId == null) {
      throw new AuraHandledException('Invoice Id is required.');
    }

    try {
      Invoice__c invoiceRecord = fetchInvoice(invoiceId);
      InvoiceBillData response = buildInvoiceHeader(invoiceRecord);

      if (invoiceRecord.Order__c != null) {
        addLineItems(response, fetchOrderLineItems(invoiceRecord.Order__c));
      }

      finalizeTotals(response, invoiceRecord);
      return response;
    } catch (QueryException e) {
      throw new AuraHandledException(
        'Unable to load invoice data. The selected record may be unavailable or inaccessible.'
      );
    } catch (Exception e) {
      throw new AuraHandledException(
        'Unable to render invoice details right now. Please contact your administrator.'
      );
    }
  }

  private static Invoice__c fetchInvoice(Id invoiceId) {
    return [
      SELECT
        Id,
        Name,
        Invoice_Number__c,
        Customer_Name__c,
        Status__c,
        Amount__c,
        Tax__c,
        Total__c,
        Due_Date__c,
        Paid_Date__c,
        CreatedDate,
        Order__c,
        Order__r.Order_Number__c,
        Order__r.Order_Date__c,
        Order__r.Customer_Name__c,
        Order__r.Customer_Email__c,
        Shipping_Address__c,
        Shipping_City__c,
        Shipping_State__c,
        Shipping_Postal_Code__c,
        Shipping_Country__c
      FROM Invoice__c
      WHERE Id = :invoiceId
      WITH SECURITY_ENFORCED
      LIMIT 1
    ];
  }

  private static List<Order_Line_Item__c> fetchOrderLineItems(Id orderId) {
    return [
      SELECT
        Id,
        Product__c,
        Product__r.Name,
        Product__r.SKU__c,
        Quantity__c,
        Unit_Price__c,
        Line_Total__c
      FROM Order_Line_Item__c
      WHERE Order__c = :orderId
      WITH SECURITY_ENFORCED
      ORDER BY CreatedDate ASC
    ];
  }

  private static InvoiceBillData buildInvoiceHeader(Invoice__c invoiceRecord) {
    InvoiceBillData response = new InvoiceBillData();
    response.organizationName = UserInfo.getOrganizationName();
    response.currencyCode = String.isBlank(UserInfo.getDefaultCurrency())
      ? 'USD'
      : UserInfo.getDefaultCurrency();
    response.invoiceId = invoiceRecord.Id;
    response.invoiceName = invoiceRecord.Name;
    response.invoiceNumber = invoiceRecord.Invoice_Number__c;
    response.status = invoiceRecord.Status__c;
    response.invoiceDate = invoiceRecord.CreatedDate.date();
    response.dueDate = invoiceRecord.Due_Date__c;
    response.paidDate = invoiceRecord.Paid_Date__c;
    response.orderId = invoiceRecord.Order__c;
    response.orderNumber = invoiceRecord.Order__r == null
      ? null
      : invoiceRecord.Order__r.Order_Number__c;
    response.orderDate = invoiceRecord.Order__r == null
      ? null
      : invoiceRecord.Order__r.Order_Date__c;
    response.customerName = invoiceRecord.Order__r == null
      ? invoiceRecord.Customer_Name__c
      : (
          String.isBlank(invoiceRecord.Customer_Name__c)
            ? invoiceRecord.Order__r.Customer_Name__c
            : invoiceRecord.Customer_Name__c
        );
    response.customerEmail = invoiceRecord.Order__r == null
      ? null
      : invoiceRecord.Order__r.Customer_Email__c;
    response.shippingAddress = formatAddress(invoiceRecord);

    return response;
  }

  private static void addLineItems(
    InvoiceBillData response,
    List<Order_Line_Item__c> lineItems
  ) {
    Integer lineNumber = 1;
    for (Order_Line_Item__c lineItem : lineItems) {
      InvoiceLineItemData item = new InvoiceLineItemData();
      item.lineNumber = lineNumber;
      item.lineItemId = lineItem.Id;
      item.productId = lineItem.Product__c;
      item.productName = lineItem.Product__r == null
        ? 'Unknown Product'
        : lineItem.Product__r.Name;
      item.productSku = lineItem.Product__r == null ? null : lineItem.Product__r.SKU__c;
      item.quantity = lineItem.Quantity__c == null ? 0 : lineItem.Quantity__c;
      item.unitPrice = lineItem.Unit_Price__c == null ? 0 : lineItem.Unit_Price__c;
      item.lineTotal = lineItem.Line_Total__c;
      if (item.lineTotal == null) {
        item.lineTotal = item.quantity * item.unitPrice;
      }

      response.subtotal += item.lineTotal;
      response.totalQuantity += item.quantity;
      response.items.add(item);
      lineNumber++;
    }

    response.lineCount = response.items.size();
  }

  private static void finalizeTotals(
    InvoiceBillData response,
    Invoice__c invoiceRecord
  ) {
    response.taxAmount = invoiceRecord.Tax__c == null ? 0 : invoiceRecord.Tax__c;
    response.totalAmount = invoiceRecord.Total__c == null
      ? response.subtotal + response.taxAmount
      : invoiceRecord.Total__c;
  }

  private static String formatAddress(Invoice__c invoiceRecord) {
    List<String> parts = new List<String>();
    if (!String.isBlank(invoiceRecord.Shipping_Address__c)) {
      parts.add(invoiceRecord.Shipping_Address__c);
    }

    List<String> locality = new List<String>();
    if (!String.isBlank(invoiceRecord.Shipping_City__c)) {
      locality.add(invoiceRecord.Shipping_City__c);
    }
    if (!String.isBlank(invoiceRecord.Shipping_State__c)) {
      locality.add(invoiceRecord.Shipping_State__c);
    }
    if (!String.isBlank(invoiceRecord.Shipping_Postal_Code__c)) {
      locality.add(invoiceRecord.Shipping_Postal_Code__c);
    }
    if (!locality.isEmpty()) {
      parts.add(String.join(locality, ', '));
    }

    if (!String.isBlank(invoiceRecord.Shipping_Country__c)) {
      parts.add(invoiceRecord.Shipping_Country__c);
    }

    return parts.isEmpty() ? null : String.join(parts, ', ');
  }

  public class InvoiceBillData {
    @AuraEnabled
    public Id invoiceId { get; set; }

    @AuraEnabled
    public String invoiceName { get; set; }

    @AuraEnabled
    public String invoiceNumber { get; set; }

    @AuraEnabled
    public String status { get; set; }

    @AuraEnabled
    public Date invoiceDate { get; set; }

    @AuraEnabled
    public Date dueDate { get; set; }

    @AuraEnabled
    public Date paidDate { get; set; }

    @AuraEnabled
    public Id orderId { get; set; }

    @AuraEnabled
    public String orderNumber { get; set; }

    @AuraEnabled
    public Date orderDate { get; set; }

    @AuraEnabled
    public String customerName { get; set; }

    @AuraEnabled
    public String customerEmail { get; set; }

    @AuraEnabled
    public String shippingAddress { get; set; }

    @AuraEnabled
    public String organizationName { get; set; }

    @AuraEnabled
    public String currencyCode { get; set; }

    @AuraEnabled
    public Decimal subtotal { get; set; }

    @AuraEnabled
    public Decimal taxAmount { get; set; }

    @AuraEnabled
    public Decimal totalAmount { get; set; }

    @AuraEnabled
    public Decimal totalQuantity { get; set; }

    @AuraEnabled
    public Integer lineCount { get; set; }

    @AuraEnabled
    public List<InvoiceLineItemData> items { get; set; }

    public InvoiceBillData() {
      items = new List<InvoiceLineItemData>();
      subtotal = 0;
      taxAmount = 0;
      totalAmount = 0;
      totalQuantity = 0;
      lineCount = 0;
    }
  }

  public class InvoiceLineItemData {
    @AuraEnabled
    public Integer lineNumber { get; set; }

    @AuraEnabled
    public Id lineItemId { get; set; }

    @AuraEnabled
    public Id productId { get; set; }

    @AuraEnabled
    public String productName { get; set; }

    @AuraEnabled
    public String productSku { get; set; }

    @AuraEnabled
    public Decimal quantity { get; set; }

    @AuraEnabled
    public Decimal unitPrice { get; set; }

    @AuraEnabled
    public Decimal lineTotal { get; set; }
  }
}
