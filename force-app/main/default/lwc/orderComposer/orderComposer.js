import { LightningElement, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';
import createOrder from '@salesforce/apex/OrderComposerController.createOrder';
import getOrderComposerData from '@salesforce/apex/OrderComposerController.getOrderComposerData';

const STATUS_OPTIONS = [
  { label: 'Draft', value: 'Draft' },
  { label: 'Confirmed', value: 'Confirmed' },
  { label: 'Cancelled', value: 'Cancelled' }
];

export default class OrderComposer extends NavigationMixin(LightningElement) {
  orderData;
  referenceData;
  warehouseOptions = [];
  shippingMethodOptions = [];
  productOptions = [];
  productLookup = {};
  stockLookup = {};
  activeLineKey;
  headerState = this.createBlankHeaderState();
  lineItems = [this.createBlankLineItem()];
  errorMessage;
  isLoading = true;
  isSaving = false;
  isCompactLayout = false;
  dataWireResult;
  resizeHandler;
  lineSequence = 0;

  connectedCallback() {
    this.evaluateLayout();
    this.resizeHandler = this.evaluateLayout.bind(this);
    window.addEventListener('resize', this.resizeHandler);
  }

  disconnectedCallback() {
    if (this.resizeHandler) {
      window.removeEventListener('resize', this.resizeHandler);
    }
  }

  @wire(getOrderComposerData)
  wiredComposerData(result) {
    this.dataWireResult = result;
    const { data, error } = result;

    if (data) {
      this.orderData = data;
      this.referenceData = data;
      this.warehouseOptions = (data.warehouses || []).map((warehouse) => ({
        label: warehouse.label,
        value: warehouse.id
      }));
      this.shippingMethodOptions = (data.shippingMethods || []).map((method) => ({
        label: method.label,
        value: method.value
      }));
      this.productOptions = (data.products || []).map((product) => ({
        label: this.buildProductLabel(product),
        value: product.id
      }));
      this.productLookup = (data.products || []).reduce((lookup, product) => {
        lookup[product.id] = product;
        return lookup;
      }, {});
      this.stockLookup = this.buildStockLookup(data.inventoryLevels || []);
      this.resetForm(data);
      this.errorMessage = null;
      this.isLoading = false;
      return;
    }

    if (error) {
      this.errorMessage = this.reduceError(error);
      this.isLoading = false;
    }
  }

  createBlankHeaderState() {
    return {
      customerName: '',
      customerEmail: '',
      warehouseId: '',
      orderDate: '',
      shippingAddress: '',
      shippingCity: '',
      shippingState: '',
      shippingCountry: '',
      shippingPostalCode: '',
      shippingMethod: 'Ground',
      status: 'Draft'
    };
  }

  createBlankLineItem() {
    return {
      lineKey: `line-${++this.lineSequence}`,
      id: null,
      productId: '',
      quantity: 1,
      unitPrice: null,
      name: '',
      productName: '',
      productSku: '',
      unitOfMeasure: '',
      category: '',
      helperText: ''
    };
  }

  resetForm(data = this.orderData) {
    this.headerState = {
      customerName: '',
      customerEmail: '',
      warehouseId: '',
      orderDate: data?.defaultOrderDate || '',
      shippingAddress: '',
      shippingCity: '',
      shippingState: '',
      shippingCountry: '',
      shippingPostalCode: '',
      shippingMethod: 'Ground',
      status: data?.defaultStatus || 'Draft'
    };
    this.lineItems = [this.createBlankLineItem()];
    this.lineSequence = this.lineItems.length;
  }

  evaluateLayout() {
    this.isCompactLayout = window.innerWidth < 920;
  }

  get hasData() {
    return Boolean(this.orderData && this.referenceData);
  }

  get statusOptions() {
    return STATUS_OPTIONS;
  }

  get productSelectionOptions() {
    return this.productOptions;
  }

  get orderDateLabel() {
    return this.formatDate(this.headerState.orderDate || this.orderData?.defaultOrderDate);
  }

  get totalQuantity() {
    return this.lineItems.reduce((total, lineItem) => total + this.safeNumber(lineItem.quantity), 0);
  }

  get totalAmount() {
    return this.lineItems.reduce((total, lineItem) => total + this.calculateLineTotal(lineItem), 0);
  }

  get summaryCards() {
    return [
      {
        label: 'Customer',
        value: this.headerState.customerName || 'Not set',
        detail: this.headerState.customerEmail || 'Customer email'
      },
      {
        label: 'Warehouse',
        value: this.warehouseSummary.label,
        detail: this.warehouseSummary.description || 'Shipping warehouse'
      },
      {
        label: 'Line items',
        value: String(this.lineItems.length),
        detail: `${this.totalQuantity} total qty`
      },
      {
        label: 'Total amount',
        value: this.formatCurrency(this.totalAmount),
        detail: 'Selling-price based total'
      }
    ];
  }

  get warehouseSummary() {
    return (
      this.referenceData?.warehouses?.find((warehouse) => warehouse.id === this.headerState.warehouseId) || {
        label: 'Not selected',
        description: 'Warehouse record'
      }
    );
  }

  get lineRows() {
    return this.lineItems.map((lineItem, index) => {
      const stockInfo = this.buildStockInfo(lineItem);
      return {
        ...lineItem,
        lineNumber: index + 1,
        cardTitle: lineItem.productName || 'Select a product',
        unitPriceValue:
          lineItem.unitPrice === null || lineItem.unitPrice === undefined ? '' : lineItem.unitPrice,
        lineTotal: this.calculateLineTotal(lineItem),
        lineTotalDisplay: this.formatCurrency(this.calculateLineTotal(lineItem)),
        stockMessage: stockInfo.message,
        stockClassName: stockInfo.className,
        hasStockMessage: Boolean(stockInfo.message)
      };
    });
  }

  buildStockLookup(inventoryLevels) {
    return (inventoryLevels || []).reduce((lookup, inventoryLevel) => {
      if (!inventoryLevel?.warehouseId || !inventoryLevel?.productId) {
        return lookup;
      }

      lookup[this.getStockLookupKey(inventoryLevel.warehouseId, inventoryLevel.productId)] = this.safeNumber(
        inventoryLevel.availableQty
      );
      return lookup;
    }, {});
  }

  getStockLookupKey(warehouseId, productId) {
    return `${warehouseId}:${productId}`;
  }

  getAvailableStock(warehouseId, productId) {
    if (!warehouseId || !productId) {
      return null;
    }

    const stockLookupKey = this.getStockLookupKey(warehouseId, productId);
    return Object.prototype.hasOwnProperty.call(this.stockLookup, stockLookupKey)
      ? this.stockLookup[stockLookupKey]
      : null;
  }

  buildStockInfo(lineItem) {
    if (!lineItem?.productId) {
      return {
        message: '',
        className: ''
      };
    }

    if (!this.headerState.warehouseId) {
      return {
        message: 'Select warehouse to view stock.',
        className: 'line-stock line-stock--muted'
      };
    }

    const availableQty = this.getAvailableStock(this.headerState.warehouseId, lineItem.productId);
    if (availableQty === null) {
      return {
        message: 'No inventory record in selected warehouse.',
        className: 'line-stock line-stock--critical'
      };
    }

    if (this.safeNumber(lineItem.quantity) > availableQty) {
      return {
        message: `Stock available: ${this.formatQuantity(availableQty)} (insufficient for selected qty).`,
        className: 'line-stock line-stock--critical'
      };
    }

    return {
      message: `Stock available: ${this.formatQuantity(availableQty)}`,
      className: 'line-stock'
    };
  }

  buildProductLabel(product) {
    const labelParts = [product.label];
    if (product.sku) {
      labelParts.push(product.sku);
    }
    if (product.sellingPrice !== null && product.sellingPrice !== undefined) {
      labelParts.push(this.formatCurrency(product.sellingPrice));
    }
    return labelParts.join(' • ');
  }

  handleHeaderChange(event) {
    const fieldName = event.target.dataset.field;
    this.headerState = {
      ...this.headerState,
      [fieldName]: event.target.value
    };
  }

  handleProductPickerFocus(event) {
    this.activeLineKey = event.detail?.lineKey;
  }

  handleProductPickerChange(event) {
    const lineKey = event.detail?.lineKey;
    const productId = event.detail?.value;
    this.activeLineKey = lineKey;

    this.lineItems = this.lineItems.map((lineItem) => {
      if (lineItem.lineKey !== lineKey) {
        return lineItem;
      }

      const nextLine = {
        ...lineItem,
        productId
      };
      this.applyProductToLine(nextLine, this.productLookup[productId]);
      return nextLine;
    });
  }

  applyProductToLine(lineItem, selectedProduct) {
    if (!selectedProduct) {
      lineItem.productName = '';
      lineItem.productSku = '';
      lineItem.unitOfMeasure = '';
      lineItem.category = '';
      lineItem.helperText = '';
      lineItem.unitPrice = null;
      return;
    }

    lineItem.productName = selectedProduct.label || '';
    lineItem.productSku = selectedProduct.sku || '';
    lineItem.unitOfMeasure = selectedProduct.unitOfMeasure || '';
    lineItem.category = selectedProduct.category || '';
    lineItem.helperText = selectedProduct.helperText || selectedProduct.description || '';
    lineItem.unitPrice = this.safeNumber(selectedProduct.sellingPrice);
  }

  handleLineChange(event) {
    const lineKey = event.target.dataset.key;
    const fieldName = event.target.dataset.field;
    const rawValue = event.target.value;

    this.lineItems = this.lineItems.map((lineItem) => {
      if (lineItem.lineKey !== lineKey) {
        return lineItem;
      }

      const nextLine = { ...lineItem };
      if (fieldName === 'quantity') {
        nextLine.quantity = this.safeNumber(rawValue);
      } else {
        nextLine[fieldName] = rawValue;
      }

      if (fieldName === 'productId') {
        this.applyProductToLine(nextLine, this.productLookup[rawValue]);
      }

      return nextLine;
    });
  }

  addLineItem() {
    this.lineItems = [...this.lineItems, this.createBlankLineItem()];
  }

  removeLineItem(event) {
    const lineKey = event.currentTarget.dataset.key;
    if (this.lineItems.length === 1) {
      this.lineItems = [this.createBlankLineItem()];
      return;
    }
    this.lineItems = this.lineItems.filter((lineItem) => lineItem.lineKey !== lineKey);
  }

  async handleSave() {
    this.errorMessage = null;
    if (!this.validateForm()) {
      return;
    }

    this.isSaving = true;
    try {
      const response = await createOrder({
        request: {
          customerName: this.headerState.customerName,
          customerEmail: this.headerState.customerEmail,
          warehouseId: this.headerState.warehouseId,
          orderDate: this.headerState.orderDate,
          shippingAddress: this.headerState.shippingAddress,
          shippingCity: this.headerState.shippingCity,
          shippingState: this.headerState.shippingState,
          shippingCountry: this.headerState.shippingCountry,
          shippingPostalCode: this.headerState.shippingPostalCode,
          shippingMethod: this.headerState.shippingMethod,
          status: this.headerState.status,
          lineItems: this.lineItems.map((lineItem) => ({
            id: lineItem.id,
            name: lineItem.name,
            productId: lineItem.productId,
            quantity: this.safeNumber(lineItem.quantity)
          }))
        }
      });

      this.dispatchEvent(
        new ShowToastEvent({
          title: 'Order created',
          message: `${response.orderName} was created successfully.`,
          variant: 'success'
        })
      );

      this.resetForm();
      if (response.orderId) {
        this[NavigationMixin.Navigate]({
          type: 'standard__recordPage',
          attributes: {
            recordId: response.orderId,
            objectApiName: 'Order__c',
            actionName: 'view'
          }
        });
      }
    } catch (error) {
      this.errorMessage = this.reduceError(error);
      this.dispatchEvent(
        new ShowToastEvent({
          title: 'Save failed',
          message: this.errorMessage,
          variant: 'error'
        })
      );
    } finally {
      this.isSaving = false;
    }
  }

  handleReset() {
    this.resetForm();
    this.errorMessage = null;
  }

  validateForm() {
    const fields = Array.from(this.template.querySelectorAll('lightning-input, lightning-combobox'));
    let isValid = true;

    fields.forEach((field) => {
      if (typeof field.setCustomValidity === 'function') {
        field.setCustomValidity('');
      }
    });

    fields.forEach((field) => {
      if (!field.checkValidity()) {
        isValid = false;
      }
      field.reportValidity();
    });

    this.lineItems.forEach((lineItem) => {
      if (!lineItem.productId || this.safeNumber(lineItem.quantity) <= 0) {
        isValid = false;
      }
    });

    if (isValid && this.headerState.warehouseId) {
      const requestedQtyByProductId = {};
      for (let index = 0; index < this.lineItems.length; index += 1) {
        const lineItem = this.lineItems[index];
        if (!lineItem.productId) {
          continue;
        }

        const availableQty = this.getAvailableStock(this.headerState.warehouseId, lineItem.productId);
        const productName = lineItem.productName || `Line ${index + 1} product`;
        if (availableQty === null) {
          isValid = false;
          this.errorMessage = `No inventory record exists for "${productName}" in the selected warehouse.`;
          break;
        }

        const requestedQty = this.safeNumber(lineItem.quantity);
        const nextRequestedQty = (requestedQtyByProductId[lineItem.productId] || 0) + requestedQty;
        if (nextRequestedQty > availableQty) {
          isValid = false;
          this.errorMessage = `Insufficient stock for "${productName}" in selected warehouse. Requested: ${this.formatQuantity(nextRequestedQty)}, Available: ${this.formatQuantity(availableQty)}.`;
          break;
        }

        requestedQtyByProductId[lineItem.productId] = nextRequestedQty;
      }
    }

    if (this.headerState.status === 'Fulfilled' && !this.hasCompleteShippingAddress()) {
      isValid = false;
      this.errorMessage = 'Complete shipping address is required before creating a fulfilled order.';
    }

    if (this.lineItems.length === 0) {
      isValid = false;
    }

    if (!isValid && !this.errorMessage) {
      this.errorMessage = 'Complete the required fields and line items before creating the order.';
    }

    return isValid;
  }

  hasCompleteShippingAddress() {
    return Boolean(
      this.headerState.shippingAddress &&
        this.headerState.shippingCity &&
        this.headerState.shippingState &&
        this.headerState.shippingCountry &&
        this.headerState.shippingPostalCode
    );
  }

  calculateLineTotal(lineItem) {
    return this.safeNumber(lineItem.quantity) * this.safeNumber(lineItem.unitPrice);
  }

  safeNumber(value) {
    if (value === null || value === undefined || value === '') {
      return 0;
    }
    const numericValue = Number(value);
    return Number.isNaN(numericValue) ? 0 : numericValue;
  }

  formatCurrency(amount) {
    try {
      return new Intl.NumberFormat(undefined, {
        style: 'currency',
        currency: this.orderData?.currencyCode || 'USD',
        minimumFractionDigits: 2,
        maximumFractionDigits: 2
      }).format(amount || 0);
    } catch {
      return `${amount || 0}`;
    }
  }

  formatQuantity(value) {
    const quantity = this.safeNumber(value);
    return new Intl.NumberFormat(undefined, {
      minimumFractionDigits: 0,
      maximumFractionDigits: 2
    }).format(quantity);
  }

  formatDate(dateValue) {
    if (!dateValue) {
      return '—';
    }
    try {
      return new Intl.DateTimeFormat(undefined, {
        month: 'short',
        day: 'numeric',
        year: 'numeric'
      }).format(new Date(dateValue));
    } catch {
      return dateValue;
    }
  }

  reduceError(error) {
    if (!error) {
      return 'An unexpected error occurred.';
    }

    const output = error.body?.output;
    if (output) {
      const outputMessages = [];

      (output.errors || []).forEach((entry) => {
        if (entry?.message) {
          outputMessages.push(entry.message);
        }
      });

      Object.values(output.fieldErrors || {}).forEach((fieldErrors) => {
        (fieldErrors || []).forEach((entry) => {
          if (entry?.message) {
            outputMessages.push(entry.message);
          }
        });
      });

      if (outputMessages.length > 0) {
        return outputMessages.join(' ');
      }
    }

    if (Array.isArray(error.body)) {
      return error.body.map((entry) => entry.message).join(', ');
    }
    if (error.body && typeof error.body.message === 'string') {
      return error.body.message;
    }
    if (typeof error.message === 'string') {
      return error.message;
    }
    return 'An unexpected error occurred.';
  }
}