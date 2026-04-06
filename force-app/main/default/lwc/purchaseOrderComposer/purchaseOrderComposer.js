import { LightningElement, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';
import { refreshApex } from '@salesforce/apex';
import getPurchaseOrderComposerData from '@salesforce/apex/PurchaseOrderComposerController.getPurchaseOrderComposerData';
import createPurchaseOrder from '@salesforce/apex/PurchaseOrderComposerController.createPurchaseOrder';

const STATUS_OPTIONS = [
  { label: 'Draft', value: 'Draft' },
  { label: 'Submitted', value: 'Submitted' }
];

export default class PurchaseOrderComposer extends NavigationMixin(LightningElement) {
  formContext;
  supplierOptions = [];
  warehouseOptions = [];
  allProducts = [];
  productLookup = {};
  activeLineKey;
  purchaseOrderState = this.createBlankPurchaseOrderState();
  lineItems = [this.createBlankLineItem()];
  errorMessage;
  isLoading = true;
  isSaving = false;
  isCompactLayout = false;
  currencyCode = 'USD';
  lineSequence = 0;
  resizeHandler;
  windowFocusHandler;
  composerDataWireResult;
  hasInitializedComposer = false;
  isCreatingProductInStandardFlow = false;

  connectedCallback() {
    this.evaluateLayout();
    this.resizeHandler = this.evaluateLayout.bind(this);
    this.windowFocusHandler = this.handleWindowFocus.bind(this);
    window.addEventListener('resize', this.resizeHandler);
    window.addEventListener('focus', this.windowFocusHandler);
  }

  disconnectedCallback() {
    if (this.resizeHandler) {
      window.removeEventListener('resize', this.resizeHandler);
    }

    if (this.windowFocusHandler) {
      window.removeEventListener('focus', this.windowFocusHandler);
    }
  }

  createBlankPurchaseOrderState() {
    return {
      supplierId: '',
      warehouseId: '',
      orderDate: '',
      expectedDate: '',
      status: 'Draft'
    };
  }

  createBlankLineItem() {
    return {
      lineKey: `line-${++this.lineSequence}`,
      productId: '',
      quantity: 1,
      unitPrice: null,
      productName: '',
      productSku: '',
      unitOfMeasure: '',
      category: '',
      helperText: ''
    };
  }

  @wire(getPurchaseOrderComposerData)
  wiredComposerData(result) {
    this.composerDataWireResult = result;
    const { data, error } = result;

    if (data) {
      this.formContext = data;
      this.currencyCode = data.currencyCode || 'USD';
      this.supplierOptions = (data.suppliers || []).map((supplier) => ({
        label: supplier.label,
        value: supplier.id
      }));
      this.warehouseOptions = (data.warehouses || []).map((warehouse) => ({
        label: warehouse.label,
        value: warehouse.id
      }));
      this.initializeProductCatalog(data.products || []);

      if (!this.hasInitializedComposer) {
        this.purchaseOrderState = {
          supplierId: '',
          warehouseId: '',
          orderDate: data.defaultOrderDate,
          expectedDate: data.defaultExpectedDate,
          status: data.defaultStatus || 'Draft'
        };
        this.lineItems = [this.createBlankLineItem()];
        this.hasInitializedComposer = true;
      }

      this.errorMessage = null;
      this.isLoading = false;
      return;
    }

    if (error) {
      this.errorMessage = this.reduceError(error);
      this.isLoading = false;
    }
  }

  evaluateLayout() {
    this.isCompactLayout = window.innerWidth < 920;
  }

  get hasReferenceData() {
    return (
      this.formContext &&
      this.supplierOptions.length > 0 &&
      this.warehouseOptions.length > 0
    );
  }

  get statusOptions() {
    return STATUS_OPTIONS;
  }

  get hasAnyProducts() {
    return this.allProducts.length > 0;
  }

  get productSelectionOptions() {
    return this.allProducts.map((product) => this.buildProductOption(product));
  }

  get supplierSummary() {
    return (
      this.formContext?.suppliers?.find((supplier) => supplier.id === this.purchaseOrderState.supplierId) || {
        label: 'Not selected',
        description: 'Choose a supplier to continue.'
      }
    );
  }

  get warehouseSummary() {
    return (
      this.formContext?.warehouses?.find((warehouse) => warehouse.id === this.purchaseOrderState.warehouseId) || {
        label: 'Not selected',
        description: 'Choose a warehouse to continue.'
      }
    );
  }

  get renderedLineItems() {
    return this.lineItems.map((lineItem, index) => ({
      ...lineItem,
      lineNumber: index + 1,
      cardTitle: lineItem.productName || 'Select a product',
      unitPriceValue: lineItem.unitPrice === null || lineItem.unitPrice === undefined ? '' : lineItem.unitPrice,
      lineTotal: this.calculateLineTotal(lineItem),
      lineTotalDisplay: this.formatCurrency(this.calculateLineTotal(lineItem))
    }));
  }

  get totalQuantity() {
    return this.lineItems.reduce((total, lineItem) => total + this.safeNumber(lineItem.quantity), 0);
  }

  get estimatedTotal() {
    return this.lineItems.reduce((total, lineItem) => total + this.calculateLineTotal(lineItem), 0);
  }

  get estimatedTotalDisplay() {
    return this.formatCurrency(this.estimatedTotal);
  }

  get lineCount() {
    return this.lineItems.length;
  }

  get isSaveDisabled() {
    return this.isSaving || this.isLoading || !this.hasReferenceData;
  }

  get purchaseOrderDateLabel() {
    return this.formatDisplayDate(this.purchaseOrderState.orderDate) || 'Today';
  }

  get expectedDateLabel() {
    return this.formatDisplayDate(this.purchaseOrderState.expectedDate) || 'Auto-calculated';
  }

  initializeProductCatalog(products) {
    this.allProducts = [...products];
    this.productLookup = this.allProducts.reduce((lookup, product) => {
      lookup[product.id] = product;
      return lookup;
    }, {});
  }

  buildProductOption(product) {
    return {
      label: this.buildProductLabel(product),
      value: product.id
    };
  }

  buildProductLabel(product) {
    const labelParts = [product.label];
    if (product.sku) {
      labelParts.push(product.sku);
    }
    if (product.costPrice !== null && product.costPrice !== undefined) {
      labelParts.push(this.formatCurrency(product.costPrice));
    }
    return labelParts.join(' • ');
  }

  handleInputChange(event) {
    const fieldName = event.target.dataset.field;
    this.purchaseOrderState = {
      ...this.purchaseOrderState,
      [fieldName]: event.target.value
    };

    if (fieldName === 'orderDate' && this.purchaseOrderState.expectedDate && this.purchaseOrderState.expectedDate < event.target.value) {
      this.purchaseOrderState = {
        ...this.purchaseOrderState,
        expectedDate: event.target.value
      };
    }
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

  handleProductPickerAddNew(event) {
    this.handleOpenCreateProduct(event);
  }

  handleLineChange(event) {
    const lineKey = event.target.dataset.key;
    const fieldName = event.target.dataset.field;
    const rawValue = event.target.value;
    this.activeLineKey = lineKey;

    this.lineItems = this.lineItems.map((lineItem) => {
      if (lineItem.lineKey !== lineKey) {
        return lineItem;
      }

      const nextLine = { ...lineItem };
      if (fieldName === 'quantity' || fieldName === 'unitPrice') {
        nextLine[fieldName] = this.safeNumber(rawValue);
      } else {
        nextLine[fieldName] = rawValue;
      }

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
    lineItem.unitPrice = this.safeNumber(
      selectedProduct.costPrice !== null && selectedProduct.costPrice !== undefined
        ? selectedProduct.costPrice
        : selectedProduct.sellingPrice
    );
  }

  handleOpenCreateProduct(event) {
    const requestedLineKey = event?.detail?.lineKey;
    this.activeLineKey = requestedLineKey || this.activeLineKey;
    this.isCreatingProductInStandardFlow = true;

    this[NavigationMixin.Navigate](
      {
        type: 'standard__objectPage',
        attributes: {
          objectApiName: 'Product__c',
          actionName: 'new'
        },
        state: {
          nooverride: '1'
        }
      },
      false
    );
  }

  async handleWindowFocus() {
    if (!this.isCreatingProductInStandardFlow || !this.composerDataWireResult) {
      return;
    }

    this.isCreatingProductInStandardFlow = false;
    try {
      await refreshApex(this.composerDataWireResult);
    } catch {
      // Keep current draft state if metadata refresh fails.
    }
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

  resetForm() {
    if (!this.formContext) {
      return;
    }
    this.purchaseOrderState = {
      supplierId: '',
      warehouseId: '',
      orderDate: this.formContext.defaultOrderDate,
      expectedDate: this.formContext.defaultExpectedDate,
      status: this.formContext.defaultStatus || 'Draft'
    };
    this.lineItems = [this.createBlankLineItem()];
    this.errorMessage = null;
  }

  handleResetClick() {
    this.resetForm();
  }

  async handleSaveClick() {
    this.errorMessage = null;
    if (!this.validateForm()) {
      return;
    }

    this.isSaving = true;
    try {
      const response = await createPurchaseOrder({
        request: {
          supplierId: this.purchaseOrderState.supplierId,
          warehouseId: this.purchaseOrderState.warehouseId,
          orderDate: this.purchaseOrderState.orderDate,
          expectedDate: this.purchaseOrderState.expectedDate,
          status: this.purchaseOrderState.status,
          lineItems: this.lineItems.map((lineItem) => ({
            productId: lineItem.productId,
            quantity: this.safeNumber(lineItem.quantity),
            unitPrice: lineItem.unitPrice === null || lineItem.unitPrice === undefined ? null : this.safeNumber(lineItem.unitPrice)
          }))
        }
      });

      this.dispatchEvent(
        new ShowToastEvent({
          title: 'Purchase order created',
          message: `${response.purchaseOrderName} was created with ${response.lineCount} line item(s).`,
          variant: 'success'
        })
      );

      if (response.purchaseOrderId) {
        this[NavigationMixin.Navigate]({
          type: 'standard__recordPage',
          attributes: {
            recordId: response.purchaseOrderId,
            actionName: 'view'
          }
        });
      }
    } catch (error) {
      this.errorMessage = this.reduceError(error);
      this.dispatchEvent(
        new ShowToastEvent({
          title: 'Purchase order save failed',
          message: this.errorMessage,
          variant: 'error'
        })
      );
    } finally {
      this.isSaving = false;
    }
  }

  validateForm() {
    const fields = Array.from(this.template.querySelectorAll('lightning-input, lightning-combobox'));
    let isValid = true;

    fields.forEach((field) => {
      if (typeof field.setCustomValidity === 'function') {
        field.setCustomValidity('');
      }
    });

    const orderDateField = this.template.querySelector('lightning-input[data-field="orderDate"]');
    const expectedDateField = this.template.querySelector('lightning-input[data-field="expectedDate"]');
    if (
      orderDateField &&
      expectedDateField &&
      this.purchaseOrderState.orderDate &&
      this.purchaseOrderState.expectedDate &&
      this.purchaseOrderState.expectedDate < this.purchaseOrderState.orderDate
    ) {
      expectedDateField.setCustomValidity('Expected date cannot be before the order date.');
      isValid = false;
    }

    fields.forEach((field) => {
      if (!field.checkValidity()) {
        isValid = false;
      }
      field.reportValidity();
    });

    for (let index = 0; index < this.lineItems.length; index += 1) {
      const lineItem = this.lineItems[index];
      if (!lineItem.productId) {
        this.errorMessage = `Select a product for line ${index + 1}.`;
        isValid = false;
        break;
      }
      if (this.safeNumber(lineItem.quantity) <= 0) {
        this.errorMessage = `Quantity must be greater than zero on line ${index + 1}.`;
        isValid = false;
        break;
      }
      if (this.safeNumber(lineItem.unitPrice) < 0) {
        this.errorMessage = `Unit price cannot be negative on line ${index + 1}.`;
        isValid = false;
        break;
      }
    }

    if (this.lineItems.length === 0) {
      this.errorMessage = 'Add at least one line item before saving.';
      isValid = false;
    }

    if (!isValid && !this.errorMessage) {
      this.errorMessage = 'Complete the required header fields and line items before saving.';
    }

    return isValid;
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
        currency: this.currencyCode || 'USD',
        minimumFractionDigits: 2,
        maximumFractionDigits: 2
      }).format(amount || 0);
    } catch {
      return `${amount || 0}`;
    }
  }

  formatDisplayDate(dateValue) {
    if (!dateValue) {
      return '';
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
