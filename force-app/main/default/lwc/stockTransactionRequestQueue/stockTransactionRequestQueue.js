import { LightningElement, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { refreshApex } from '@salesforce/apex';
import getQueuedRequests from '@salesforce/apex/StockTransactionRequestQueueController.getQueuedRequests';

const COLUMNS = [
  {
    label: 'Request #',
    fieldName: 'requestNumber',
    type: 'button',
    sortable: true,
    typeAttributes: {
      label: { fieldName: 'requestNumber' },
      name: 'openRecord',
      variant: 'base'
    }
  },
  { label: 'Status', fieldName: 'approvalStatus', type: 'text', sortable: true },
  { label: 'Type', fieldName: 'type', type: 'text', sortable: true },
  { label: 'Inventory', fieldName: 'inventoryName', type: 'text', sortable: true },
  { label: 'Product', fieldName: 'productName', type: 'text', sortable: true },
  { label: 'Warehouse', fieldName: 'warehouseName', type: 'text', sortable: true },
  { label: 'Destination', fieldName: 'destinationWarehouseName', type: 'text', sortable: true },
  { label: 'Qty', fieldName: 'quantity', type: 'number', sortable: true },
  { label: 'Reason', fieldName: 'reason', type: 'text', sortable: true },
  { label: 'Manager Remarks', fieldName: 'managerRemarks', type: 'text', sortable: true },
  { label: 'Requested By', fieldName: 'requestedByName', type: 'text', sortable: true },
  {
    label: 'Requested Date',
    fieldName: 'requestedDate',
    type: 'date',
    sortable: true,
    typeAttributes: {
      year: 'numeric',
      month: 'short',
      day: '2-digit',
      hour: '2-digit',
      minute: '2-digit'
    }
  },
  { label: 'Reference', fieldName: 'reference', type: 'text', sortable: true }
];

const TYPE_FILTER_OPTIONS = [
  { label: 'All Types', value: 'ALL' },
  { label: 'In', value: 'In' },
  { label: 'Out', value: 'Out' },
  { label: 'Transfer', value: 'Transfer' }
];

const PAGE_SIZE_OPTIONS = [
  { label: '10', value: '10' },
  { label: '20', value: '20' },
  { label: '50', value: '50' },
  { label: '100', value: '100' }
];

export default class StockTransactionRequestQueue extends NavigationMixin(LightningElement) {
  columns = COLUMNS;

  allRows = [];
  filteredRows = [];
  displayRows = [];
  errorMessage;
  isLoading = true;

  statusFilter = 'ALL';
  typeFilter = 'ALL';
  warehouseFilter = 'ALL';
  requesterFilter = 'ALL';
  searchTerm = '';
  fromDate;
  toDate;
  pageSize = '20';
  currentPage = 1;

  sortedBy = 'requestedDate';
  sortDirection = 'desc';

  wiredQueueResult;

  @wire(getQueuedRequests)
  wiredQueuedRequests(result) {
    this.wiredQueueResult = result;
    const { data, error } = result;

    if (data) {
      this.allRows = (data || []).map((row) => ({
        ...row,
        reason: row.reason || row.outReason || ''
      }));
      this.errorMessage = null;
      this.isLoading = false;
      this.currentPage = 1;
      this.applyFiltersAndSort();
      return;
    }

    if (error) {
      this.errorMessage = this.reduceError(error);
      this.allRows = [];
      this.filteredRows = [];
      this.displayRows = [];
      this.isLoading = false;
    }
  }

  get statusFilterOptions() {
    return this.buildOptions(
      this.allRows.map((row) => row.approvalStatus),
      'All Statuses'
    );
  }

  get typeFilterOptions() {
    return TYPE_FILTER_OPTIONS;
  }

  get warehouseFilterOptions() {
    return this.buildOptions(
      this.allRows.map((row) => row.warehouseName),
      'All Warehouses'
    );
  }

  get requesterFilterOptions() {
    return this.buildOptions(
      this.allRows.map((row) => row.requestedByName),
      'All Requesters'
    );
  }

  get pageSizeOptions() {
    return PAGE_SIZE_OPTIONS;
  }

  get pageSizeNumber() {
    return Number(this.pageSize) || 20;
  }

  get totalPages() {
    return Math.max(1, Math.ceil(this.filteredRows.length / this.pageSizeNumber));
  }

  get hasRows() {
    return this.filteredRows.length > 0;
  }

  get isFirstPage() {
    return this.currentPage <= 1;
  }

  get isLastPage() {
    return this.currentPage >= this.totalPages;
  }

  get pageIndicatorLabel() {
    return `Page ${this.currentPage} of ${this.totalPages}`;
  }

  get displayCountLabel() {
    if (!this.hasRows) {
      return 'Showing 0 request(s)';
    }

    const startIndex = (this.currentPage - 1) * this.pageSizeNumber + 1;
    const endIndex = startIndex + this.displayRows.length - 1;

    if (this.filteredRows.length === this.allRows.length) {
      return `Showing ${startIndex}-${endIndex} of ${this.filteredRows.length} request(s)`;
    }

    return `Showing ${startIndex}-${endIndex} of ${this.filteredRows.length} filtered request(s)`;
  }

  handleStatusFilterChange(event) {
    this.statusFilter = event.detail.value;
    this.currentPage = 1;
    this.applyFiltersAndSort();
  }

  handleTypeFilterChange(event) {
    this.typeFilter = event.detail.value;
    this.currentPage = 1;
    this.applyFiltersAndSort();
  }

  handleWarehouseFilterChange(event) {
    this.warehouseFilter = event.detail.value;
    this.currentPage = 1;
    this.applyFiltersAndSort();
  }

  handleRequesterFilterChange(event) {
    this.requesterFilter = event.detail.value;
    this.currentPage = 1;
    this.applyFiltersAndSort();
  }

  handleSearchChange(event) {
    this.searchTerm = event.target.value || '';
    this.currentPage = 1;
    this.applyFiltersAndSort();
  }

  handleFromDateChange(event) {
    this.fromDate = event.target.value;
    this.currentPage = 1;
    this.applyFiltersAndSort();
  }

  handleToDateChange(event) {
    this.toDate = event.target.value;
    this.currentPage = 1;
    this.applyFiltersAndSort();
  }

  handleClearFilters() {
    this.statusFilter = 'ALL';
    this.typeFilter = 'ALL';
    this.warehouseFilter = 'ALL';
    this.requesterFilter = 'ALL';
    this.searchTerm = '';
    this.fromDate = null;
    this.toDate = null;
    this.currentPage = 1;
    this.applyFiltersAndSort();
  }

  handlePageSizeChange(event) {
    this.pageSize = event.detail.value;
    this.currentPage = 1;
    this.updateDisplayRows();
  }

  handlePreviousPage() {
    if (this.isFirstPage) {
      return;
    }

    this.currentPage -= 1;
    this.updateDisplayRows();
  }

  handleNextPage() {
    if (this.isLastPage) {
      return;
    }

    this.currentPage += 1;
    this.updateDisplayRows();
  }

  handleSort(event) {
    this.sortedBy = event.detail.fieldName;
    this.sortDirection = event.detail.sortDirection;
    this.applyFiltersAndSort();
  }

  handleRowAction(event) {
    if (event.detail.action?.name !== 'openRecord') {
      return;
    }

    const recordId = event.detail.row?.id;
    if (!recordId) {
      return;
    }

    this[NavigationMixin.Navigate]({
      type: 'standard__recordPage',
      attributes: {
        recordId,
        objectApiName: 'Stock_Transaction_Request__c',
        actionName: 'view'
      }
    });
  }

  async handleRefresh() {
    this.isLoading = true;
    try {
      await refreshApex(this.wiredQueueResult);
    } finally {
      this.isLoading = false;
    }
  }

  applyFiltersAndSort() {
    let rows = [...this.allRows];

    if (this.statusFilter !== 'ALL') {
      rows = rows.filter((row) => row.approvalStatus === this.statusFilter);
    }

    if (this.typeFilter !== 'ALL') {
      rows = rows.filter((row) => row.type === this.typeFilter);
    }

    if (this.warehouseFilter !== 'ALL') {
      rows = rows.filter((row) => row.warehouseName === this.warehouseFilter);
    }

    if (this.requesterFilter !== 'ALL') {
      rows = rows.filter((row) => row.requestedByName === this.requesterFilter);
    }

    const search = this.searchTerm.trim().toLowerCase();
    if (search) {
      rows = rows.filter((row) => {
        const searchable = [
          row.requestNumber,
          row.inventoryName,
          row.productName,
          row.warehouseName,
          row.destinationWarehouseName,
          row.reference,
          row.requestedByName,
          row.type,
          row.approvalStatus,
          row.reason,
          row.managerRemarks
        ]
          .filter((value) => value)
          .join(' ')
          .toLowerCase();

        return searchable.includes(search);
      });
    }

    if (this.fromDate) {
      const from = new Date(`${this.fromDate}T00:00:00`);
      rows = rows.filter((row) => row.requestedDate && new Date(row.requestedDate) >= from);
    }

    if (this.toDate) {
      const to = new Date(`${this.toDate}T23:59:59`);
      rows = rows.filter((row) => row.requestedDate && new Date(row.requestedDate) <= to);
    }

    rows.sort((left, right) => this.compareRows(left, right, this.sortedBy, this.sortDirection));
    this.filteredRows = rows;

    if (this.currentPage > this.totalPages) {
      this.currentPage = this.totalPages;
    }

    this.updateDisplayRows();
  }

  updateDisplayRows() {
    const startIndex = (this.currentPage - 1) * this.pageSizeNumber;
    this.displayRows = this.filteredRows.slice(startIndex, startIndex + this.pageSizeNumber);
  }

  compareRows(left, right, fieldName, direction) {
    const leftValue = left[fieldName];
    const rightValue = right[fieldName];

    let compareResult = 0;

    if (fieldName === 'requestedDate') {
      compareResult = new Date(leftValue || 0).getTime() - new Date(rightValue || 0).getTime();
    } else if (typeof leftValue === 'number' || typeof rightValue === 'number') {
      compareResult = Number(leftValue || 0) - Number(rightValue || 0);
    } else {
      compareResult = String(leftValue || '').localeCompare(String(rightValue || ''));
    }

    return direction === 'asc' ? compareResult : -compareResult;
  }

  buildOptions(values, allLabel) {
    const uniqueValues = [...new Set((values || []).filter((value) => value))].sort((a, b) =>
      String(a).localeCompare(String(b))
    );

    return [{ label: allLabel, value: 'ALL' }, ...uniqueValues.map((value) => ({ label: value, value }))];
  }

  reduceError(error) {
    if (!error) {
      return 'Unable to load queue due to an unexpected error.';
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

    return 'Unable to load queue due to an unexpected error.';
  }
}
