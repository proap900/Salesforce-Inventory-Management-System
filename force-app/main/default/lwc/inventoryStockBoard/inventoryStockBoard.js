import { LightningElement, api, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { refreshApex } from '@salesforce/apex';
import getInventoryStockBoard from '@salesforce/apex/InventoryStockBoardController.getInventoryStockBoard';

export default class InventoryStockBoard extends NavigationMixin(LightningElement) {
  @api pageLabel = 'Inventory Stock Board';
  @api subLabel = 'Track no stock, low stock, and full stock inventory by warehouse or product.';
  @api recordId;
  @api objectApiName;

  static PAGE_SIZE = 10;

  selectedWarehouseId = '';
  selectedProductId = '';
  selectedStockView = 'all';
  searchTerm = '';

  contextWarehouseId = '';
  contextProductId = '';

  rows = [];
  warehouseOptions = [];
  productOptions = [];
  summary = this.createEmptySummary();
  currentPage = 1;
  isLoading = true;
  errorMessage;
  refreshedAt;

  wiredResult;

  connectedCallback() {
    if (this.objectApiName === 'Warehouse__c' && this.recordId) {
      this.contextWarehouseId = this.recordId;
      this.selectedWarehouseId = this.recordId;
    } else if (this.objectApiName === 'Product__c' && this.recordId) {
      this.contextProductId = this.recordId;
      this.selectedProductId = this.recordId;
    }
  }

  @wire(getInventoryStockBoard, {
    warehouseId: '$selectedWarehouseId',
    productId: '$selectedProductId',
    stockView: '$selectedStockView',
    searchTerm: '$searchTerm'
  })
  wiredBoard(result) {
    this.wiredResult = result;
    const { data, error } = result;

    if (data) {
      this.rows = (data.rows || []).map((row) => ({
        ...row,
        inventoryDisplayLabel: row.inventoryDisplayLabel || row.inventoryName || 'Inventory',
        productUrl: row.productUrl || (row.productId ? `/${row.productId}` : null),
        warehouseUrl: row.warehouseUrl || (row.warehouseId ? `/${row.warehouseId}` : null),
        quantityLabel: this.formatNumber(row.quantity),
        availableLabel: this.formatNumber(row.availableQty),
        reorderLabel: this.formatNumber(row.reorderLevel),
        maxLabel: this.formatNumber(row.maxLevel)
      }));
      this.warehouseOptions = (data.warehouseOptions || []).map((option) => ({
        label: option.label,
        value: option.value
      }));
      this.productOptions = (data.productOptions || []).map((option) => ({
        label: option.label,
        value: option.value
      }));
      this.summary = data.summary || this.createEmptySummary();
      this.refreshedAt = data.refreshedAt ? new Date(data.refreshedAt) : new Date();
      this.errorMessage = null;
      this.currentPage = 1;
      this.isLoading = false;
      return;
    }

    if (error) {
      this.errorMessage = this.reduceError(error);
      this.rows = [];
      this.summary = this.createEmptySummary();
      this.currentPage = 1;
      this.isLoading = false;
    }
  }

  get hasRows() {
    return this.rows.length > 0;
  }

  get paginatedRows() {
    const startIndex = (this.currentPage - 1) * InventoryStockBoard.PAGE_SIZE;
    return this.rows.slice(startIndex, startIndex + InventoryStockBoard.PAGE_SIZE);
  }

  get totalPages() {
    return Math.max(1, Math.ceil(this.rows.length / InventoryStockBoard.PAGE_SIZE));
  }

  get hasPagination() {
    return this.rows.length > InventoryStockBoard.PAGE_SIZE;
  }

  get isFirstPage() {
    return this.currentPage <= 1;
  }

  get isLastPage() {
    return this.currentPage >= this.totalPages;
  }

  get pageRangeLabel() {
    if (!this.hasRows) {
      return 'Showing 0 inventory records';
    }

    const startIndex = (this.currentPage - 1) * InventoryStockBoard.PAGE_SIZE + 1;
    const endIndex = Math.min(startIndex + InventoryStockBoard.PAGE_SIZE - 1, this.rows.length);
    return `Showing ${startIndex}-${endIndex} of ${this.rows.length} inventory record(s)`;
  }

  get pageIndicatorLabel() {
    return `Page ${this.currentPage} of ${this.totalPages}`;
  }

  get warehouseOptionsWithAll() {
    return [{ label: 'All Warehouses', value: '' }, ...this.warehouseOptions];
  }

  get productOptionsWithAll() {
    return [{ label: 'All Products', value: '' }, ...this.productOptions];
  }

  get stockViewOptions() {
    return [
      { label: 'All Inventories', value: 'all' },
      { label: 'No Stock', value: 'no_stock' },
      { label: 'Low Stock', value: 'low_stock' },
      { label: 'Full Stock', value: 'full_stock' },
      { label: 'Overstock', value: 'overstock' },
      { label: 'Healthy', value: 'healthy' }
    ];
  }

  get summaryCards() {
    return [
      {
        label: 'Inventories',
        value: this.formatNumber(this.summary.totalCount),
        detail: `${this.formatNumber(this.warehouseOptions.length)} warehouses`,
        className: 'summary-card summary-card--neutral'
      },
      {
        label: 'No Stock',
        value: this.formatNumber(this.summary.noStockCount),
        detail: 'Quantity is zero',
        className: 'summary-card summary-card--warning'
      },
      {
        label: 'Low Stock',
        value: this.formatNumber(this.summary.lowStockCount),
        detail: 'Below reorder level',
        className: 'summary-card summary-card--warning'
      },
      {
        label: 'Full Stock',
        value: this.formatNumber(this.summary.fullStockCount),
        detail: 'At max level',
        className: 'summary-card summary-card--success'
      }
    ];
  }

  get filteredCountLabel() {
    return `${this.formatNumber(this.summary.totalCount)} matching inventory record(s)`;
  }

  get resolvedPageLabel() {
    const label = (this.pageLabel || '').trim();
    return label || 'Inventory Stock Board';
  }

  get resolvedSubLabel() {
    const label = (this.subLabel || '').trim();
    return label || null;
  }

  get lastUpdatedLabel() {
    if (!this.refreshedAt) {
      return 'Last refreshed just now';
    }

    return `Last refreshed ${new Intl.DateTimeFormat('en-US', {
      month: 'short',
      day: '2-digit',
      hour: '2-digit',
      minute: '2-digit'
    }).format(this.refreshedAt)}`;
  }

  get columns() {
    return [
      {
        label: 'Inventory',
        type: 'button',
        typeAttributes: {
          label: { fieldName: 'inventoryDisplayLabel' },
          name: 'openInventory',
          variant: 'base',
          disabled: { fieldName: 'disableNavigation' }
        }
      },
      {
        label: 'Product',
        fieldName: 'productUrl',
        type: 'url',
        typeAttributes: {
          label: { fieldName: 'productName' },
          target: '_self'
        }
      },
      { label: 'SKU', fieldName: 'sku', type: 'text' },
      {
        label: 'Warehouse',
        fieldName: 'warehouseUrl',
        type: 'url',
        typeAttributes: {
          label: { fieldName: 'warehouseName' },
          target: '_self'
        }
      },
      { label: 'Qty', fieldName: 'quantityLabel', type: 'text' },
      { label: 'Available', fieldName: 'availableLabel', type: 'text' },
      { label: 'Reorder', fieldName: 'reorderLabel', type: 'text' },
      { label: 'Max', fieldName: 'maxLabel', type: 'text' },
      { label: 'Status', fieldName: 'stockBucket', type: 'text' }
    ];
  }

  handleWarehouseChange(event) {
    this.selectedWarehouseId = event.detail.value;
  }

  handleProductChange(event) {
    this.selectedProductId = event.detail.value;
  }

  handleStockViewChange(event) {
    this.selectedStockView = event.detail.value;
  }

  handleSearchChange(event) {
    this.searchTerm = event.detail.value || '';
  }

  handleResetFilters() {
    this.selectedWarehouseId = this.contextWarehouseId || '';
    this.selectedProductId = this.contextProductId || '';
    this.selectedStockView = 'all';
    this.searchTerm = '';
  }

  handleRefresh() {
    this.isLoading = true;
    refreshApex(this.wiredResult);
  }

  handleRowAction(event) {
    if (event.detail.action?.name !== 'openInventory') {
      return;
    }

    const recordId = event.detail.row?.inventoryId;
    if (!recordId) {
      return;
    }

    this[NavigationMixin.Navigate]({
      type: 'standard__recordPage',
      attributes: {
        recordId,
        objectApiName: 'Inventory__c',
        actionName: 'view'
      }
    });
  }

  handlePreviousPage() {
    if (this.isFirstPage) {
      return;
    }

    this.currentPage -= 1;
  }

  handleNextPage() {
    if (this.isLastPage) {
      return;
    }

    this.currentPage += 1;
  }

  createEmptySummary() {
    return {
      totalCount: 0,
      noStockCount: 0,
      lowStockCount: 0,
      fullStockCount: 0,
      overstockCount: 0,
      healthyCount: 0
    };
  }

  formatNumber(value) {
    const numericValue = Number(value || 0);
    return new Intl.NumberFormat('en-US', {
      maximumFractionDigits: 0
    }).format(numericValue);
  }

  reduceError(error) {
    if (!error) {
      return 'Unable to load inventory data.';
    }

    if (Array.isArray(error.body)) {
      return error.body.map((entry) => entry.message).join(', ');
    }

    if (error.body?.message) {
      return error.body.message;
    }

    if (error.message) {
      return error.message;
    }

    return 'Unable to load inventory data.';
  }
}
