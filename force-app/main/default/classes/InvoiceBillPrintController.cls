public with sharing class InvoiceBillPrintController {
  public InvoiceBillController.InvoiceBillData invoiceData { get; private set; }
  public String errorMessage { get; private set; }

  public InvoiceBillPrintController() {
    String invoiceIdParam = ApexPages.currentPage().getParameters().get('id');

    if (String.isBlank(invoiceIdParam)) {
      errorMessage = 'Invoice Id is required to print the invoice.';
      return;
    }

    try {
      invoiceData = InvoiceBillController.getInvoiceBillData((Id) invoiceIdParam);
    } catch (Exception e) {
      errorMessage =
        'Unable to load invoice for printing. Please contact your administrator.';
    }
  }

  public Boolean getHasInvoiceData() {
    return invoiceData != null;
  }

  public Boolean getHasItems() {
    return (
      invoiceData != null &&
      invoiceData.items != null &&
      !invoiceData.items.isEmpty()
    );
  }

  public Decimal getSafeSubtotal() {
    return invoiceData == null || invoiceData.subtotal == null
      ? 0
      : invoiceData.subtotal;
  }

  public Decimal getSafeTaxAmount() {
    return invoiceData == null || invoiceData.taxAmount == null
      ? 0
      : invoiceData.taxAmount;
  }

  public Decimal getSafeTotalAmount() {
    return invoiceData == null || invoiceData.totalAmount == null
      ? 0
      : invoiceData.totalAmount;
  }

  public Decimal getSafeTotalQuantity() {
    return invoiceData == null || invoiceData.totalQuantity == null
      ? 0
      : invoiceData.totalQuantity;
  }

  public String getInvoiceNumberDisplay() {
    if (invoiceData == null) {
      return 'N/A';
    }

    return String.isBlank(invoiceData.invoiceNumber)
      ? invoiceData.invoiceName
      : invoiceData.invoiceNumber;
  }

  public String getCustomerNameDisplay() {
    return invoiceData == null || String.isBlank(invoiceData.customerName)
      ? 'N/A'
      : invoiceData.customerName;
  }

  public String getCustomerEmailDisplay() {
    return invoiceData == null || String.isBlank(invoiceData.customerEmail)
      ? 'N/A'
      : invoiceData.customerEmail;
  }

  public String getShippingAddressDisplay() {
    return invoiceData == null || String.isBlank(invoiceData.shippingAddress)
      ? 'N/A'
      : invoiceData.shippingAddress;
  }

  public String getOrderNumberDisplay() {
    return invoiceData == null || String.isBlank(invoiceData.orderNumber)
      ? 'N/A'
      : invoiceData.orderNumber;
  }

  public String getOrganizationNameDisplay() {
    return invoiceData == null || String.isBlank(invoiceData.organizationName)
      ? UserInfo.getOrganizationName()
      : invoiceData.organizationName;
  }

  public String getOrganizationInitials() {
    String orgName = getOrganizationNameDisplay();
    if (String.isBlank(orgName)) {
      return 'IMS';
    }

    List<String> tokens = orgName.split(' ');
    String initials = '';
    for (String token : tokens) {
      if (String.isBlank(token)) {
        continue;
      }

      initials += token.substring(0, 1).toUpperCase();
      if (initials.length() >= 3) {
        break;
      }
    }

    return String.isBlank(initials) ? 'IMS' : initials;
  }

  public String getPaymentTermsDisplay() {
    if (invoiceData == null) {
      return 'Net 15';
    }

    if (invoiceData.status == 'Paid') {
      return 'Settled';
    }

    if (invoiceData.invoiceDate != null && invoiceData.dueDate != null) {
      Integer termDays = invoiceData.invoiceDate.daysBetween(invoiceData.dueDate);
      if (termDays > 0) {
        return 'Net ' + String.valueOf(termDays);
      }
    }

    return 'Due on receipt';
  }

  public String getPaymentInstructions() {
    if (invoiceData != null && invoiceData.status == 'Paid') {
      return 'Payment received. Thank you for your business.';
    }

    return 'Please reference Invoice Number in payment remittance and settle before the due date.';
  }

  public String getSignatureName() {
    return 'Accounts Receivable';
  }

  public String getSignatureTitle() {
    return 'Finance Operations';
  }

  public String getFooterLegalNote() {
    return 'This document is generated electronically and is valid without a physical signature.';
  }
}
