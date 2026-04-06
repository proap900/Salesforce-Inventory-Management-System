import { LightningElement, api, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import getPurchaseOrderWorkspaceData from '@salesforce/apex/PurchaseOrderWorkspaceController.getPurchaseOrderWorkspaceData';
import savePurchaseOrderWorkspace from '@salesforce/apex/PurchaseOrderWorkspaceController.savePurchaseOrderWorkspace';
import getProductOptionById from '@salesforce/apex/PurchaseOrderComposerController.getProductOptionById';

const STATUS_OPTIONS = [
  { label: 'Draft', value: 'Draft' },
  { label: 'Submitted', value: 'Submitted' },
  { label: 'Approved', value: 'Approved' },
  { label: 'Received', value: 'Received' },
  { label: 'Closed', value: 'Closed' },
  { label: 'Cancelled', value: 'Cancelled' }
];

const FULL_WORKFLOW = ['Draft', 'Submitted', 'Approved', 'Received'];
const CANCEL_WORKFLOW = ['Draft', 'Submitted', 'Cancelled'];

export default class PurchaseOrderWorkspace extends LightningElement {
  @api recordId;

  workspaceData;
  referenceData;
  supplierOptions = [];
  warehouseOptions = [];
  allProducts = [];
  productLookup = {};
  activeLineKey;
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
  postSaveReceiptMode = false;
  productModal = {
    open: false,
    targetLineKey: null,
    errorMessage: null
  };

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

  @wire(getPurchaseOrderWorkspaceData, { purchaseOrderId: '$recordId' })
  wiredWorkspaceData(result) {
    this.dataWireResult = result;
    const { data, error } = result;

    if (data) {
      this.workspaceData = data;
      this.referenceData = data.referenceData;
      this.supplierOptions = (data.referenceData?.suppliers || []).map((supplier) => ({
        label: supplier.label,
        value: supplier.id
      }));
      this.warehouseOptions = (data.referenceData?.warehouses || []).map((warehouse) => ({
        label: warehouse.label,
        value: warehouse.id
      }));
      this.initializeProductCatalog(data.referenceData?.products || []);
      this.resetFromWorkspace(data);
      this.isEditMode = Boolean(this.postSaveReceiptMode && data.status === 'Approved');
      this.postSaveReceiptMode = false;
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
      id: null,
      productId: '',
      quantity: 1,
      unitPrice: null,
      receivedQty: 0,
      name: '',
      productName: '',
      productSku: '',
      unitOfMeasure: '',
      category: '',
      helperText: '',
      isFullyReceived: false
    };
  }

  resetFromWorkspace(data) {
    this.headerState = {
      supplierId: data.supplierId || '',
      warehouseId: data.warehouseId || '',
      orderDate: data.orderDate || '',
      expectedDate: data.expectedDate || '',
      status: data.status || 'Draft'
    };
    this.lineItems = (data.lineItems || []).map((lineItem, index) => ({
      lineKey: lineItem.lineKey || `existing-${index + 1}`,
      id: lineItem.id,
      productId: lineItem.productId || '',
      quantity: lineItem.quantity || 0,
      unitPrice: lineItem.unitPrice || 0,
      receivedQty: lineItem.receivedQty || 0,
      name: lineItem.name || '',
      productName: lineItem.productName || '',
      productSku: lineItem.productSku || '',
      unitOfMeasure: lineItem.unitOfMeasure || '',
      category: lineItem.category || '',
      helperText: lineItem.helperText || '',
      isFullyReceived: Boolean(lineItem.isFullyReceived)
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

  get canEdit() {
    return Boolean(this.workspaceData?.editable);
  }

  get canEditHeader() {
    return Boolean(this.workspaceData?.canEditHeader);
  }

  get canReceive() {
    return Boolean(this.workspaceData?.canReceive);
  }

  get isHeaderEditMode() {
    return this.isEditMode && this.canEditHeader;
  }

  get isReceiptMode() {
    return this.isEditMode && this.canReceive;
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

  get productModalTitle() {
    return 'Add New Product';
  }

  get primaryActionLabel() {
    if (this.canReceive) {
      return 'Receive';
    }
    if (this.canEditHeader) {
      return 'Edit';
    }
    return 'View';
  }

  get saveButtonLabel() {
    return this.canReceive ? 'Save receipt' : 'Save changes';
  }

  get receiptCompletionPercent() {
    const totalOrdered = this.totalQuantity;
    if (!totalOrdered) {
      return 0;
    }

    return Math.min(100, Math.round((this.totalReceivedQuantity / totalOrdered) * 100));
  }

  get receiptProgressLabel() {
    if (!this.canReceive && !this.allLinesReceived) {
      return 'Not in receipt mode';
    }

    return `${this.receiptCompletionPercent}% received`;
  }

  get receiptRemainingQuantity() {
    return Math.max(0, this.totalQuantity - this.totalReceivedQuantity);
  }

  get canMarkReceivedAction() {
    return Boolean(this.canReceive && this.allLinesReceived && !this.isSaving);
  }

  get canReceiveAllAction() {
    return Boolean(this.canReceive && !this.allLinesReceived && !this.isSaving);
  }

  get progressSummaryLabel() {
    if (!this.workspaceData) {
      return '';
    }
    if (this.workspaceData.status === 'Approved') {
      return this.allLinesReceived
        ? 'Ready to lock as Received.'
        : 'Update received quantities to move this purchase order to Received.';
    }
    if (this.workspaceData.status === 'Cancelled') {
      return 'Cancelled purchase orders are terminal.';
    }
    if (this.workspaceData.status === 'Received') {
      return 'This purchase order is fully received and locked.';
    }
    return 'Draft and submitted purchase orders can still be updated.';
  }

  get supplierSummary() {
    return (
      this.referenceData?.suppliers?.find((supplier) => supplier.id === this.headerState.supplierId) || {
        label: this.workspaceData?.supplierName || 'Not selected',
        description: 'Supplier record'
      }
    );
  }

  get warehouseSummary() {
    return (
      this.referenceData?.warehouses?.find((warehouse) => warehouse.id === this.headerState.warehouseId) || {
        label: this.workspaceData?.warehouseName || 'Not selected',
        description: 'Warehouse record'
      }
    );
  }

  get currentStatusLabel() {
    return this.headerState.status || this.workspaceData?.status || 'Draft';
  }

  get summaryCards() {
    const progressCard = this.canReceive || this.workspaceData?.status === 'Received'
      ? {
          label: 'Receipt progress',
          value: this.receiptProgressLabel,
          detail: `${this.totalReceivedQuantity}/${this.totalQuantity || 0} qty received`
        }
      : {
          label: 'Status',
          value: this.currentStatusLabel,
          detail: this.progressSummaryLabel
        };

    return [
      {
        label: 'Purchase order',
        value: this.workspaceData?.purchaseOrderName || 'PO',
        detail: 'Workspace record'
      },
      {
        label: 'PO number',
        value: this.workspaceData?.poNumber || 'Auto',
        detail: `${this.lineItems.length} line items`
      },
      {
        label: 'Total amount',
        value: this.formatCurrency(this.totalAmount),
        detail: 'Ordered value'
      },
      progressCard
    ];
  }

  get totalQuantity() {
    return this.lineItems.reduce((total, lineItem) => total + this.safeNumber(lineItem.quantity), 0);
  }

  get totalAmount() {
    return this.lineItems.reduce((total, lineItem) => total + this.calculateLineTotal(lineItem), 0);
  }

  get totalReceivedQuantity() {
    return this.lineItems.reduce((total, lineItem) => total + this.safeNumber(lineItem.receivedQty), 0);
  }

  get allLinesReceived() {
    return this.lineItems.length > 0 && this.lineItems.every((lineItem) => {
      return this.safeNumber(lineItem.receivedQty) >= this.safeNumber(lineItem.quantity);
    });
  }

  get editableMessage() {
    return this.workspaceData?.lockedMessage || '';
  }

  get orderDateLabel() {
    return this.formatDate(this.workspaceData?.orderDate);
  }

  get expectedDateLabel() {
    return this.formatDate(this.workspaceData?.expectedDate);
  }

  get isSaveDisabled() {
    return this.isSaving || !this.canEdit || !this.hasData;
  }

  get lineRows() {
    return this.lineItems.map((lineItem, index) => ({
      ...lineItem,
      lineNumber: index + 1,
      cardTitle: lineItem.productName || 'Select a product',
      unitPriceValue: lineItem.unitPrice === null || lineItem.unitPrice === undefined ? '' : lineItem.unitPrice,
      receivedQtyValue: lineItem.receivedQty === null || lineItem.receivedQty === undefined ? '' : lineItem.receivedQty,
      remainingQty: Math.max(0, this.safeNumber(lineItem.quantity) - this.safeNumber(lineItem.receivedQty)),
      isComplete: this.safeNumber(lineItem.receivedQty) >= this.safeNumber(lineItem.quantity) && this.safeNumber(lineItem.quantity) > 0,
      completionLabel:
        this.safeNumber(lineItem.receivedQty) >= this.safeNumber(lineItem.quantity) && this.safeNumber(lineItem.quantity) > 0
          ? 'Fully received'
          : `${Math.max(0, this.safeNumber(lineItem.quantity) - this.safeNumber(lineItem.receivedQty))} remaining`,
      statusClass:
        this.safeNumber(lineItem.receivedQty) >= this.safeNumber(lineItem.quantity) && this.safeNumber(lineItem.quantity) > 0
          ? 'line-status line-status--complete'
          : 'line-status',
      canFullyReceive: Boolean(
        this.canReceive &&
          !this.isSaving &&
          this.safeNumber(lineItem.receivedQty) < this.safeNumber(lineItem.quantity)
      ),
      lineTotal: this.calculateLineTotal(lineItem),
      lineTotalDisplay: this.formatCurrency(this.calculateLineTotal(lineItem))
    }));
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

  enterEditMode() {
    if (!this.canEdit) {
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

    if (fieldName === 'orderDate' && this.headerState.expectedDate && this.headerState.expectedDate < event.target.value) {
      this.headerState = {
        ...this.headerState,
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
      if (fieldName === 'quantity' || fieldName === 'unitPrice' || fieldName === 'receivedQty') {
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
    if (!this.isHeaderEditMode) {
      return;
    }

    const requestedLineKey = event?.detail?.lineKey;

    this.productModal = {
      ...this.productModal,
      open: true,
      targetLineKey: requestedLineKey || this.resolveTargetLineKey(),
      errorMessage: null
    };
  }

  handleCloseCreateProduct() {
    this.productModal = {
      ...this.productModal,
      open: false,
      targetLineKey: null,
      errorMessage: null
    };
  }

  async handleProductRecordSuccess(event) {
    try {
      const createdProductId = event.detail?.id;
      if (!createdProductId) {
        throw new Error('Product was created, but no product id was returned.');
      }

      const createdProduct = await getProductOptionById({
        productId: createdProductId
      });

      if (!createdProduct?.id) {
        throw new Error('Product was created, but no product id was returned.');
      }

      this.productLookup = {
        ...this.productLookup,
        [createdProduct.id]: createdProduct
      };
      this.allProducts = [...this.allProducts, createdProduct].sort((left, right) =>
        (left.label || '').localeCompare(right.label || '')
      );

      const targetLineKey = this.productModal.targetLineKey || this.resolveTargetLineKey();
      this.lineItems = this.lineItems.map((lineItem) => {
        if (lineItem.lineKey !== targetLineKey) {
          return lineItem;
        }

        const updatedLine = {
          ...lineItem,
          productId: createdProduct.id
        };
        this.applyProductToLine(updatedLine, createdProduct);
        return updatedLine;
      });

      this.activeLineKey = targetLineKey;
      this.handleCloseCreateProduct();

      this.dispatchEvent(
        new ShowToastEvent({
          title: 'Product created',
          message: `${createdProduct.label} is now available and selected.`,
          variant: 'success'
        })
      );
    } catch (error) {
      this.productModal = {
        ...this.productModal,
        errorMessage: this.reduceError(error)
      };
    }
  }

  handleProductRecordError(event) {
    const message = event?.detail?.message || 'Unable to create product.';
    this.productModal = {
      ...this.productModal,
      errorMessage: message
    };
  }

  resolveTargetLineKey() {
    if (this.activeLineKey) {
      return this.activeLineKey;
    }

    const emptyLine = this.lineItems.find((lineItem) => !lineItem.productId);
    if (emptyLine) {
      return emptyLine.lineKey;
    }

    return this.lineItems[0]?.lineKey || null;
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
    await this.persistWorkspace({
      validate: true,
      keepReceiptMode: this.isReceiptMode && !this.allLinesReceived,
      successToastTitle: this.isReceiptMode ? 'Receipt saved' : 'Purchase order saved',
      successToastMessage: (response) =>
        this.isReceiptMode
          ? `${response.purchaseOrderName} receipt quantities were updated.`
          : `${response.purchaseOrderName} was updated successfully.`
    });
  }

  async handleMarkReceived() {
    if (!this.canMarkReceivedAction) {
      return;
    }

    const previousStatus = this.headerState.status;
    this.headerState = {
      ...this.headerState,
      status: 'Received'
    };

    const success = await this.persistWorkspace({
      validate: false,
      keepReceiptMode: false,
      successToastTitle: 'Purchase order received',
      successToastMessage: (response) => `${response.purchaseOrderName} was marked as Received.`
    });

    if (!success) {
      this.headerState = {
        ...this.headerState,
        status: previousStatus
      };
    }
  }

  async handleReceiveLine(event) {
    if (!this.canReceive) {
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
        receivedQty: this.safeNumber(lineItem.quantity)
      };
    });

    const success = await this.persistWorkspace({
      validate: false,
      keepReceiptMode: !this.allLinesReceived,
      successToastTitle: 'Line received',
      successToastMessage: 'The line item was fully received.'
    });

    if (!success) {
      this.lineItems = snapshot;
    }
  }

  async handleReceiveAllLines() {
    if (!this.canReceiveAllAction) {
      return;
    }

    const snapshot = this.cloneLineItems();
    this.lineItems = this.lineItems.map((lineItem) => ({
      ...lineItem,
      receivedQty: this.safeNumber(lineItem.quantity)
    }));

    const success = await this.persistWorkspace({
      validate: false,
      keepReceiptMode: false,
      successToastTitle: 'All lines received',
      successToastMessage: 'Every line item was marked fully received.'
    });

    if (!success) {
      this.lineItems = snapshot;
    }
  }

  async persistWorkspace({ validate, keepReceiptMode, successToastTitle, successToastMessage }) {
    if (validate && !this.validateForm()) {
      return false;
    }

    this.errorMessage = null;
    this.isSaving = true;
    this.postSaveReceiptMode = Boolean(keepReceiptMode);

    try {
      const response = await savePurchaseOrderWorkspace({
        request: {
          purchaseOrderId: this.recordId,
          supplierId: this.headerState.supplierId,
          warehouseId: this.headerState.warehouseId,
          orderDate: this.headerState.orderDate,
          expectedDate: this.headerState.expectedDate,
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
            receivedQty: this.safeNumber(lineItem.receivedQty)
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
      this.postSaveReceiptMode = false;
      return false;
    } finally {
      this.isSaving = false;
    }
  }

  cloneLineItems() {
    return this.lineItems.map((lineItem) => ({ ...lineItem }));
  }

  validateForm() {
    if (!this.canEdit) {
      this.errorMessage = this.editableMessage || 'This purchase order is locked.';
      return false;
    }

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
      this.headerState.orderDate &&
      this.headerState.expectedDate &&
      this.headerState.expectedDate < this.headerState.orderDate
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

    if (this.isReceiptMode) {
      for (let index = 0; index < this.lineItems.length; index += 1) {
        const lineItem = this.lineItems[index];
        if (this.safeNumber(lineItem.receivedQty) < 0) {
          this.errorMessage = `Received quantity cannot be negative on line ${index + 1}.`;
          isValid = false;
          break;
        }
        if (this.safeNumber(lineItem.receivedQty) > this.safeNumber(lineItem.quantity)) {
          this.errorMessage = `Received quantity cannot exceed ordered quantity on line ${index + 1}.`;
          isValid = false;
          break;
        }
      }
    } else {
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
    }

    if (this.lineItems.length === 0) {
      this.errorMessage = 'Add at least one line item before saving.';
      isValid = false;
    }

    if (!isValid && !this.errorMessage) {
      this.errorMessage = this.isReceiptMode
        ? 'Complete the receipt quantities before saving.'
        : 'Complete the required header fields and line items before saving.';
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
