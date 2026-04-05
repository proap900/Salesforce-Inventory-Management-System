import { LightningElement, api, wire } from 'lwc';
import getInvoiceBillData from '@salesforce/apex/InvoiceBillController.getInvoiceBillData';

export default class InvoiceBill extends LightningElement {
  @api recordId;

  isLoading = true;
  error;
  invoiceData;

  @wire(getInvoiceBillData, { invoiceId: '$recordId' })
  wiredInvoiceData({ error, data }) {
    if (data) {
      this.invoiceData = this.prepareInvoiceData(data);
      this.error = null;
      this.isLoading = false;
      return;
    }

    if (error) {
      this.invoiceData = undefined;
      this.error =
        error?.body?.message ||
        'Unable to load invoice details. Please contact your administrator.';
      this.isLoading = false;
    }
  }

  prepareInvoiceData(data) {
    const currencyCode = data.currencyCode || 'USD';
    const items = (data.items || []).map((item, index) => {
      const quantity = item.quantity ?? 0;
      const unitPrice = item.unitPrice ?? 0;
      const lineTotal = item.lineTotal ?? quantity * unitPrice;

      return {
        ...item,
        lineIndex: index + 1,
        quantityDisplay: this.formatNumber(quantity),
        unitPriceDisplay: this.formatCurrency(unitPrice, currencyCode),
        lineTotalDisplay: this.formatCurrency(lineTotal, currencyCode),
        productNameDisplay: item.productName || 'Unknown Product',
        productSkuDisplay: item.productSku || '-'
      };
    });

    return {
      ...data,
      currencyCode,
      items,
      lineCountDisplay: `${data.lineCount ?? items.length} item(s)`,
      totalQuantityDisplay: this.formatNumber(data.totalQuantity ?? 0),
      subtotalDisplay: this.formatCurrency(data.subtotal ?? 0, currencyCode),
      taxDisplay: this.formatCurrency(data.taxAmount ?? 0, currencyCode),
      totalDisplay: this.formatCurrency(data.totalAmount ?? 0, currencyCode),
      invoiceDateDisplay: this.formatDate(data.invoiceDate),
      dueDateDisplay: this.formatDate(data.dueDate),
      paidDateDisplay: this.formatDate(data.paidDate),
      orderDateDisplay: this.formatDate(data.orderDate),
      customerNameDisplay: data.customerName || 'N/A',
      customerEmailDisplay: data.customerEmail || 'N/A',
      shippingAddressDisplay: data.shippingAddress || 'N/A',
      statusDisplay: data.status || 'Draft',
      invoiceNumberDisplay: data.invoiceNumber || data.invoiceName || 'N/A',
      orderNumberDisplay: data.orderNumber || 'N/A'
    };
  }

  formatCurrency(value, currencyCode) {
    const safeAmount = Number(value ?? 0);
    const safeCurrency = currencyCode || 'USD';

    try {
      return new Intl.NumberFormat('en-US', {
        style: 'currency',
        currency: safeCurrency,
        minimumFractionDigits: 2,
        maximumFractionDigits: 2
      }).format(safeAmount);
    } catch {
      return safeAmount.toFixed(2);
    }
  }

  formatNumber(value) {
    return new Intl.NumberFormat('en-US', {
      minimumFractionDigits: 0,
      maximumFractionDigits: 2
    }).format(Number(value ?? 0));
  }

  formatDate(value) {
    if (!value) {
      return '--';
    }

    const normalized = `${value}T00:00:00`;
    const dateValue = new Date(normalized);

    if (Number.isNaN(dateValue.getTime())) {
      return '--';
    }

    return new Intl.DateTimeFormat('en-US', {
      year: 'numeric',
      month: 'short',
      day: '2-digit'
    }).format(dateValue);
  }

  get hasInvoiceData() {
    return !!this.invoiceData;
  }

  get hasItems() {
    return (this.invoiceData?.items || []).length > 0;
  }

  get printTitle() {
    return `Invoice ${this.invoiceData?.invoiceNumberDisplay || ''}`;
  }

  get statusClass() {
    const status = (this.invoiceData?.statusDisplay || 'Draft').toLowerCase();

    if (status === 'paid') {
      return 'status-badge status-paid';
    }

    if (status === 'void') {
      return 'status-badge status-void';
    }

    if (status === 'sent') {
      return 'status-badge status-sent';
    }

    return 'status-badge status-draft';
  }

  handlePrintPdf() {
    if (!this.recordId) {
      return;
    }

    const printUrl = `/apex/InvoiceBillPrint?id=${encodeURIComponent(
      this.recordId
    )}&autoprint=1`;
    window.open(printUrl, '_blank');
  }
}
