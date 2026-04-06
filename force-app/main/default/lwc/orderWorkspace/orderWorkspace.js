import { LightningElement, api, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import getOrderWorkspaceData from '@salesforce/apex/OrderWorkspaceController.getOrderWorkspaceData';
import saveOrderWorkspace from '@salesforce/apex/OrderWorkspaceController.saveOrderWorkspace';

const STATUS_OPTIONS = [
  { label: 'Draft', value: 'Draft' },
  { label: 'Confirmed', value: 'Confirmed' },
  { label: 'Cancelled', value: 'Cancelled' }
];

const FULL_WORKFLOW = ['Draft', 'Confirmed', 'Partially Fulfilled', 'Fulfilled'];
const CANCEL_WORKFLOW = ['Draft', 'Confirmed', 'Cancelled'];

export default class OrderWorkspace extends LightningElement {
  @api recordId;

  workspaceData;
  referenceData;
  warehouseOptions = [];
  shippingMethodOptions = [];
  productOptions = [];
  productLookup = {};
  headerState = this.createBlankHeaderState();
  lineItems = [];
  errorMessage;
  isLoading = true;
  isSaving = false;
  isEditMode = false;
  isCompactLayout = false;
  dataWireResult;
  resizeHandler;
  lineSequence = 0;
  postSaveFulfillmentMode = false;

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

  @wire(getOrderWorkspaceData, { orderId: '$recordId' })
  wiredWorkspaceData(result) {
    this.dataWireResult = result;
    const { data, error } = result;

    if (data) {
      this.workspaceData = data;
      this.referenceData = data.referenceData;
      this.warehouseOptions = (data.referenceData?.warehouses || []).map((warehouse) => ({
        label: warehouse.label,
        value: warehouse.id
      }));
      this.shippingMethodOptions = (data.referenceData?.shippingMethods || []).map((method) => ({
        label: method.label,
        value: method.value
      }));
      this.productOptions = (data.referenceData?.products || []).map((product) => ({
        label: this.buildProductLabel(product),
        value: product.id
      }));
      this.productLookup = (data.referenceData?.products || []).reduce((lookup, product) => {
        lookup[product.id] = product;
        return lookup;
      }, {});
      this.resetFromWorkspace(data);
      this.isEditMode = Boolean(this.postSaveFulfillmentMode && data.canFulfill);
      this.postSaveFulfillmentMode = false;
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
      shippedQty: 0,
      name: '',
      productName: '',
      productSku: '',
      unitOfMeasure: '',
      category: '',
      helperText: '',
      isFulfilled: false
    };
  }

  resetFromWorkspace(data) {
    this.headerState = {
      customerName: data.customerName || '',
      customerEmail: data.customerEmail || '',
      warehouseId: data.warehouseId || '',
      orderDate: data.orderDate || '',
      shippingAddress: data.shippingAddress || '',
      shippingCity: data.shippingCity || '',
      shippingState: data.shippingState || '',
      shippingCountry: data.shippingCountry || '',
      shippingPostalCode: data.shippingPostalCode || '',
      shippingMethod: data.shippingMethod || 'Ground',
      status: data.status || 'Draft'
    };
    this.lineItems = (data.lineItems || []).map((lineItem, index) => ({
      lineKey: lineItem.lineKey || `existing-${index + 1}`,
      id: lineItem.id,
      productId: lineItem.productId || '',
      quantity: lineItem.quantity || 0,
      unitPrice: lineItem.unitPrice || 0,
      shippedQty: lineItem.shippedQty || 0,
      name: lineItem.name || '',
      productName: lineItem.productName || '',
      productSku: lineItem.productSku || '',
      unitOfMeasure: lineItem.unitOfMeasure || '',
      category: lineItem.category || '',
      helperText: lineItem.helperText || '',
      isFulfilled: Boolean(lineItem.isFulfilled)
    }));
    this.lineSequence = this.lineItems.length;
    if (this.lineItems.length === 0) {
      this.lineItems = [this.createBlankLineItem()];
    }
  }

  evaluateLayout() {
    this.isCompactLayout = window.innerWidth < 920;
  }

  get hasData() {
    return Boolean(this.workspaceData && this.referenceData);
  }

  get canEditHeader() {
    return Boolean(this.workspaceData?.canEditHeader);
  }

  get canFulfill() {
    return Boolean(this.workspaceData?.canFulfill);
  }

  get canEditHeaderOrFulfill() {
    return this.canEditHeader || this.canFulfill;
  }

  get isHeaderEditMode() {
    return this.isEditMode && this.canEditHeader;
  }

  get isFulfillmentMode() {
    return this.isEditMode && this.canFulfill;
  }

  get statusOptions() {
    return STATUS_OPTIONS;
  }

  get primaryActionLabel() {
    if (this.canFulfill) {
      return 'Fulfill';
    }
    if (this.canEditHeader) {
      return 'Edit';
    }
    return 'View';
  }

  get saveButtonLabel() {
    return this.canFulfill ? 'Save fulfillment' : 'Save changes';
  }

  get canFulfillAllAction() {
    return Boolean(this.canFulfill && !this.allLinesFulfilled && !this.isSaving);
  }

  get canMarkFulfilledAction() {
    return Boolean(this.canFulfill && this.allLinesFulfilled && !this.isSaving);
  }

  get totalQuantity() {
    return this.lineItems.reduce((total, lineItem) => total + this.safeNumber(lineItem.quantity), 0);
  }

  get totalAmount() {
    return this.lineItems.reduce((total, lineItem) => total + this.calculateLineTotal(lineItem), 0);
  }

  get totalShippedQuantity() {
    return this.lineItems.reduce((total, lineItem) => total + this.safeNumber(lineItem.shippedQty), 0);
  }

  get allLinesFulfilled() {
    return this.lineItems.length > 0 && this.lineItems.every((lineItem) => {
      return this.safeNumber(lineItem.shippedQty) >= this.safeNumber(lineItem.quantity);
    });
  }

  get fulfillmentCompletionPercent() {
    const totalOrdered = this.totalQuantity;
    if (!totalOrdered) {
      return 0;
    }
    return Math.min(100, Math.round((this.totalShippedQuantity / totalOrdered) * 100));
  }

  get fulfillmentProgressLabel() {
    return `${this.fulfillmentCompletionPercent}% shipped`;
  }

  get currentStatusLabel() {
    return this.headerState.status || this.workspaceData?.status || 'Draft';
  }

  get editableMessage() {
    return this.workspaceData?.lockedMessage || '';
  }

  get progressSummaryLabel() {
    if (!this.workspaceData) {
      return '';
    }
    if (this.workspaceData.status === 'Confirmed') {
      return this.allLinesFulfilled
        ? 'All line quantities are shipped. Save once more to lock as Fulfilled.'
        : 'Update shipped quantities to move this order to Fulfilled.';
    }
    if (this.workspaceData.status === 'Partially Fulfilled') {
      return this.allLinesFulfilled
        ? 'All line quantities are shipped. Save once more to lock as Fulfilled.'
        : 'Continue updating shipped quantities to move this order to Fulfilled.';
    }
    if (this.workspaceData.status === 'Fulfilled') {
      return 'This order is fully shipped and locked.';
    }
    if (this.workspaceData.status === 'Cancelled') {
      return 'Cancelled orders are terminal.';
    }
    return 'Draft orders can still be edited before shipment starts.';
  }

  get progressSteps() {
    const status = this.workspaceData?.status || 'Draft';
    const path = status === 'Cancelled' ? CANCEL_WORKFLOW : FULL_WORKFLOW;
    const currentIndex = path.indexOf(status);
    const normalizedCurrentIndex = currentIndex === -1 ? 0 : currentIndex;

    return path.map((label, index) => {
      const isComplete = index < normalizedCurrentIndex;
      const isCurrent = index === normalizedCurrentIndex;
      return {
        label,
        state: isCurrent ? 'current' : isComplete ? 'complete' : 'upcoming',
        className: `status-step status-step--${isCurrent ? 'current' : isComplete ? 'complete' : 'upcoming'}`
      };
    });
  }

  get summaryCards() {
    return [
      {
        label: 'Order',
        value: this.workspaceData?.orderName || 'Order',
        detail: this.workspaceData?.orderNumber || 'Auto-numbered'
      },
      {
        label: 'Customer',
        value: this.headerState.customerName || 'Not set',
        detail: this.headerState.customerEmail || 'Customer email'
      },
      {
        label: 'Fulfillment',
        value: this.fulfillmentProgressLabel,
        detail: `${this.totalShippedQuantity}/${this.totalQuantity || 0} qty shipped`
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
        label: this.workspaceData?.warehouseName || 'Not selected',
        description: 'Warehouse record'
      }
    );
  }

  get orderDateLabel() {
    return this.formatDate(this.workspaceData?.orderDate || this.headerState.orderDate);
  }

  get lineRows() {
    return this.lineItems.map((lineItem, index) => ({
      ...lineItem,
      lineNumber: index + 1,
      cardTitle: lineItem.productName || 'Select a product',
      unitPriceValue:
        lineItem.unitPrice === null || lineItem.unitPrice === undefined ? '' : lineItem.unitPrice,
      shippedQtyValue:
        lineItem.shippedQty === null || lineItem.shippedQty === undefined ? '' : lineItem.shippedQty,
      remainingQty: Math.max(0, this.safeNumber(lineItem.quantity) - this.safeNumber(lineItem.shippedQty)),
      completionLabel:
        this.safeNumber(lineItem.shippedQty) >= this.safeNumber(lineItem.quantity) && this.safeNumber(lineItem.quantity) > 0
          ? 'Fully shipped'
          : `${Math.max(0, this.safeNumber(lineItem.quantity) - this.safeNumber(lineItem.shippedQty))} remaining`,
      statusClass:
        this.safeNumber(lineItem.shippedQty) >= this.safeNumber(lineItem.quantity) && this.safeNumber(lineItem.quantity) > 0
          ? 'line-status line-status--complete'
          : 'line-status',
      canFullyShip: Boolean(
        this.canFulfill &&
          !this.isSaving &&
          this.safeNumber(lineItem.shippedQty) < this.safeNumber(lineItem.quantity)
      ),
      lineTotal: this.calculateLineTotal(lineItem),
      lineTotalDisplay: this.formatCurrency(this.calculateLineTotal(lineItem))
    }));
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

  enterEditMode() {
    if (!(this.canEditHeader || this.canFulfill)) {
      return;
    }
    this.errorMessage = null;
    this.isEditMode = true;
  }

  cancelEdit() {
    if (this.workspaceData) {
      this.resetFromWorkspace(this.workspaceData);
    }
    this.isEditMode = false;
    this.errorMessage = null;
  }

  handleHeaderChange(event) {
    const fieldName = event.target.dataset.field;
    this.headerState = {
      ...this.headerState,
      [fieldName]: event.target.value
    };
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
      if (fieldName === 'quantity' || fieldName === 'shippedQty') {
        nextLine[fieldName] = this.safeNumber(rawValue);
      } else {
        nextLine[fieldName] = rawValue;
      }

      if (fieldName === 'productId') {
        const selectedProduct = this.productLookup[rawValue];
        if (selectedProduct) {
          nextLine.productName = selectedProduct.label || '';
          nextLine.productSku = selectedProduct.sku || '';
          nextLine.unitOfMeasure = selectedProduct.unitOfMeasure || '';
          nextLine.category = selectedProduct.category || '';
          nextLine.helperText = selectedProduct.helperText || selectedProduct.description || '';
          nextLine.unitPrice = this.safeNumber(selectedProduct.sellingPrice);
        }
      }

      return nextLine;
    });
  }

  addLineItem() {
    if (!this.canEditHeader) {
      return;
    }
    this.lineItems = [...this.lineItems, this.createBlankLineItem()];
  }

  removeLineItem(event) {
    if (!this.canEditHeader) {
      return;
    }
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

    await this.persistWorkspace({
      validate: true,
      keepFulfillmentMode: this.isFulfillmentMode && !this.allLinesFulfilled,
      successToastTitle: this.isFulfillmentMode ? 'Fulfillment saved' : 'Order saved',
      successToastMessage: (response) =>
        this.isFulfillmentMode
          ? `${response.orderName} shipment quantities were updated.`
          : `${response.orderName} was updated successfully.`
    });
  }

  async handleMarkFulfilled() {
    if (!this.canMarkFulfilledAction) {
      return;
    }

    const previousStatus = this.headerState.status;
    this.headerState = {
      ...this.headerState,
      status: 'Fulfilled'
    };

    const success = await this.persistWorkspace({
      validate: false,
      keepFulfillmentMode: false,
      successToastTitle: 'Order fulfilled',
      successToastMessage: (response) => `${response.orderName} was marked as Fulfilled.`
    });

    if (!success) {
      this.headerState = {
        ...this.headerState,
        status: previousStatus
      };
    }
  }

  async handleFulfillLine(event) {
    if (!this.canFulfill) {
      return;
    }

    const lineKey = event.currentTarget.dataset.key;
    const snapshot = this.cloneLineItems();
    this.lineItems = this.lineItems.map((lineItem) => {
      if (lineItem.lineKey !== lineKey) {
        return lineItem;
      }

      return {
        ...lineItem,
        shippedQty: this.safeNumber(lineItem.quantity)
      };
    });

    const success = await this.persistWorkspace({
      validate: false,
      keepFulfillmentMode: !this.allLinesFulfilled,
      successToastTitle: 'Line fulfilled',
      successToastMessage: 'The line item was fully shipped.'
    });

    if (!success) {
      this.lineItems = snapshot;
    }
  }

  async handleFulfillAllLines() {
    if (!this.canFulfillAllAction) {
      return;
    }

    const snapshot = this.cloneLineItems();
    this.lineItems = this.lineItems.map((lineItem) => ({
      ...lineItem,
      shippedQty: this.safeNumber(lineItem.quantity)
    }));

    const success = await this.persistWorkspace({
      validate: false,
      keepFulfillmentMode: false,
      successToastTitle: 'All lines shipped',
      successToastMessage: 'Every line item was marked fully shipped.'
    });

    if (!success) {
      this.lineItems = snapshot;
    }
  }

  async persistWorkspace({ validate, keepFulfillmentMode, successToastTitle, successToastMessage }) {
    if (validate && !this.validateForm()) {
      return false;
    }

    this.errorMessage = null;
    this.isSaving = true;
    this.postSaveFulfillmentMode = Boolean(keepFulfillmentMode);

    try {
      const response = await saveOrderWorkspace({
        request: {
          orderId: this.recordId,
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
            quantity: this.safeNumber(lineItem.quantity),
            unitPrice:
              lineItem.unitPrice === null || lineItem.unitPrice === undefined
                ? null
                : this.safeNumber(lineItem.unitPrice),
            shippedQty: this.safeNumber(lineItem.shippedQty)
          }))
        }
      });

      this.dispatchEvent(
        new ShowToastEvent({
          title: successToastTitle,
          message:
            typeof successToastMessage === 'function'
              ? successToastMessage(response)
              : successToastMessage,
          variant: 'success'
        })
      );

      this.isEditMode = false;
      await refreshApex(this.dataWireResult);
      return true;
    } catch (error) {
      this.errorMessage = this.reduceError(error);
      this.dispatchEvent(
        new ShowToastEvent({
          title: 'Save failed',
          message: this.errorMessage,
          variant: 'error'
        })
      );
      this.postSaveFulfillmentMode = false;
      return false;
    } finally {
      this.isSaving = false;
    }
  }

  cloneLineItems() {
    return this.lineItems.map((lineItem) => ({ ...lineItem }));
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

    if (this.isFulfillmentMode) {
      this.lineItems.forEach((lineItem) => {
        if (this.safeNumber(lineItem.shippedQty) < 0 || this.safeNumber(lineItem.shippedQty) > this.safeNumber(lineItem.quantity)) {
          isValid = false;
        }
      });
    } else {
      this.lineItems.forEach((lineItem) => {
        if (!lineItem.productId || this.safeNumber(lineItem.quantity) <= 0) {
          isValid = false;
        }
      });
    }

    if (this.lineItems.length === 0) {
      isValid = false;
    }

    if (!isValid && !this.errorMessage) {
      this.errorMessage = this.isFulfillmentMode
        ? 'Complete the shipped quantities before saving.'
        : 'Complete the required header fields and line items before saving.';
    }

    return isValid;
  }

  get fulfillmentModeNote() {
    return 'Confirmed and partially fulfilled orders are fulfillment-only. Update shipped quantities on the line items to continue.';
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
        currency: this.workspaceData?.referenceData?.currencyCode || 'USD',
        minimumFractionDigits: 2,
        maximumFractionDigits: 2
      }).format(amount || 0);
    } catch {
      return `${amount || 0}`;
    }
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