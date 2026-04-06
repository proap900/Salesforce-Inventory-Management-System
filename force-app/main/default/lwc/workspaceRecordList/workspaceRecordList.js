import { LightningElement, api } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getWorkspaceItems from '@salesforce/apex/WorkspaceListController.getWorkspaceItems';
import updateRecordStatus from '@salesforce/apex/WorkspaceListController.updateRecordStatus';
import quickCompleteRecord from '@salesforce/apex/WorkspaceListController.quickCompleteRecord';

const OBJECT_ORDER = 'Order__c';
const OBJECT_PURCHASE_ORDER = 'Purchase_Order__c';

const SCOPE_FILTER_OPTIONS = [
  { label: 'All records', value: 'all' },
  { label: 'Editable', value: 'editable' },
  { label: 'Needs action', value: 'needsaction' },
  { label: 'Locked', value: 'locked' }
];

const SORT_OPTIONS = [
  { label: 'Created date (newest first)', value: 'createdDesc' },
  { label: 'Created date (oldest first)', value: 'createdAsc' }
];

const PAGE_SIZE = 10;

export default class WorkspaceRecordList extends NavigationMixin(LightningElement) {
  @api objectApiName = OBJECT_ORDER;
  @api pageSize = 200;
  @api cardTitle = 'Workspace Records';

  isLoading = true;
  isActionRunning = false;
  errorMessage;
  allRows = [];
  filteredRows = [];
  rows = [];
  currentPage = 1;
  statusFilterOptions = [{ label: 'All', value: 'All' }];

  filters = {
    status: 'All',
    scope: 'all',
    search: '',
    createdFrom: '',
    createdTo: '',
    sortBy: 'createdDesc'
  };

  modalState = {
    open: false,
    mode: null,
    recordId: null,
    recordNumber: null
  };

  connectedCallback() {
    this.loadRows();
  }

  get normalizedObjectApiName() {
    return this.objectApiName === OBJECT_PURCHASE_ORDER
      ? OBJECT_PURCHASE_ORDER
      : OBJECT_ORDER;
  }

  get isOrderMode() {
    return this.normalizedObjectApiName === OBJECT_ORDER;
  }

  get isPurchaseOrderMode() {
    return this.normalizedObjectApiName === OBJECT_PURCHASE_ORDER;
  }

  get scopeFilterOptions() {
    return SCOPE_FILTER_OPTIONS;
  }

  get sortOptions() {
    return SORT_OPTIONS;
  }

  get numberLabel() {
    return this.isOrderMode ? 'Order #' : 'PO #';
  }

  get primaryLabel() {
    return this.isOrderMode ? 'Customer' : 'Supplier';
  }

  get completedLabel() {
    return this.isOrderMode ? 'Shipped' : 'Received';
  }

  get dateLabel() {
    return this.isOrderMode ? 'Order Date' : 'Order / Expected';
  }

  get quickActionVerb() {
    return this.isOrderMode ? 'Fulfill' : 'Receive';
  }

  get createButtonLabel() {
    return this.isOrderMode ? 'New Order' : 'New Purchase Order';
  }

  get isWorkspaceModalOpen() {
    return this.modalState.open && this.modalState.mode === 'workspace';
  }

  get isComposerModalOpen() {
    return this.modalState.open && this.modalState.mode === 'composer';
  }

  get hasRows() {
    return this.filteredRows.length > 0;
  }

  get totalPages() {
    if (!this.filteredRows.length) {
      return 1;
    }
    return Math.ceil(this.filteredRows.length / PAGE_SIZE);
  }

  get isPreviousDisabled() {
    return this.currentPage <= 1 || this.isLoading;
  }

  get isNextDisabled() {
    return this.currentPage >= this.totalPages || this.isLoading;
  }

  get paginationSummary() {
    const total = this.filteredRows.length;
    if (!total) {
      return 'Showing 0 records';
    }

    const start = (this.currentPage - 1) * PAGE_SIZE + 1;
    const end = Math.min(this.currentPage * PAGE_SIZE, total);
    return `Showing ${start}-${end} of ${total}`;
  }

  get modalTitle() {
    if (this.isComposerModalOpen) {
      return this.isOrderMode ? 'Create Order' : 'Create Purchase Order';
    }

    if (!this.modalState.recordNumber) {
      return this.isOrderMode ? 'Order Workspace' : 'Purchase Order Workspace';
    }
    return `${this.isOrderMode ? 'Order' : 'Purchase Order'} Workspace - ${this.modalState.recordNumber}`;
  }

  async loadRows() {
    this.isLoading = true;
    this.errorMessage = null;

    try {
      const response = await getWorkspaceItems({
        objectApiName: this.normalizedObjectApiName,
        statusFilter: this.filters.status,
        searchTerm: this.filters.search,
        scopeFilter: this.filters.scope,
        limitSize: this.safePageSize
      });

      this.statusFilterOptions = response?.statusFilters?.length
        ? response.statusFilters
        : [{ label: 'All', value: 'All' }];
      this.allRows = (response?.rows || []).map((row) => this.decorateRow(row));
      this.applyClientRows({ resetPage: true });
    } catch (error) {
      this.errorMessage = this.reduceError(error);
      this.allRows = [];
      this.filteredRows = [];
      this.rows = [];
      this.toast('Unable to load records', this.errorMessage, 'error');
    } finally {
      this.isLoading = false;
    }
  }

  get safePageSize() {
    const parsed = Number(this.pageSize);
    if (!Number.isFinite(parsed) || parsed < PAGE_SIZE) {
      return 200;
    }
    return Math.min(parsed, 200);
  }

  decorateRow(row) {
    const totalQty = Number(row.totalQuantity || 0);
    const completedQty = Number(row.completedQuantity || 0);
    const progress = Number(row.progressPercent || 0);
    return {
      ...row,
      isBusy: false,
      statusOptions: row.statusOptions || [],
      totalQuantityDisplay: this.formatNumber(totalQty),
      completedQuantityDisplay: this.formatNumber(completedQty),
      amountDisplay: this.formatCurrency(row.totalAmount),
      orderDateDisplay: this.formatDate(row.orderDate),
      expectedDateDisplay: this.formatDate(row.expectedDate),
      createdDateDisplay: this.formatDateTime(row.createdDate),
      progressDisplay: `${progress}%`,
      completionDisplay: `${this.formatNumber(completedQty)} / ${this.formatNumber(totalQty)}`,
      dateDisplay: this.isOrderMode
        ? this.formatDate(row.orderDate)
        : `${this.formatDate(row.orderDate)}${row.expectedDate ? ` / ${this.formatDate(row.expectedDate)}` : ''}`
    };
  }

  handleSearchChange(event) {
    this.filters = {
      ...this.filters,
      search: event.target.value || ''
    };
  }

  handleStatusFilterChange(event) {
    this.filters = {
      ...this.filters,
      status: event.target.value
    };
  }

  handleScopeFilterChange(event) {
    this.filters = {
      ...this.filters,
      scope: event.target.value
    };
  }

  handleCreatedFromChange(event) {
    this.filters = {
      ...this.filters,
      createdFrom: event.target.value || ''
    };
  }

  handleCreatedToChange(event) {
    this.filters = {
      ...this.filters,
      createdTo: event.target.value || ''
    };
  }

  handleSortChange(event) {
    this.filters = {
      ...this.filters,
      sortBy: event.target.value || 'createdDesc'
    };
  }

  async handleApplyFilters() {
    if (!this.isDateRangeValid()) {
      this.toast('Invalid date range', 'Created from date must be on or before created to date.', 'error');
      return;
    }
    await this.loadRows();
  }

  async handleResetFilters() {
    this.filters = {
      status: 'All',
      scope: 'all',
      search: '',
      createdFrom: '',
      createdTo: '',
      sortBy: 'createdDesc'
    };
    await this.loadRows();
  }

  async handleRefresh() {
    await this.loadRows();
  }

  handleOpenComposer() {
    this.modalState = {
      open: true,
      mode: 'composer',
      recordId: null,
      recordNumber: null
    };
  }

  async handleStatusChange(event) {
    const recordId = event.target.dataset.id;
    const targetStatus = event.target.value;
    const row = this.allRows.find((item) => item.recordId === recordId);
    if (!row || !targetStatus || row.status === targetStatus) {
      return;
    }

    await this.runRowAction(recordId, async () => {
      const result = await updateRecordStatus({
        objectApiName: this.normalizedObjectApiName,
        recordId,
        newStatus: targetStatus
      });
      this.mergeRow(result?.row);
      this.toast('Status updated', result?.message || 'Status was updated.', 'success');
    });
  }

  async handleQuickComplete(event) {
    const recordId = event.currentTarget.dataset.id;
    await this.runRowAction(recordId, async () => {
      const result = await quickCompleteRecord({
        objectApiName: this.normalizedObjectApiName,
        recordId
      });
      this.mergeRow(result?.row);
      this.toast(
        `${this.quickActionVerb} complete`,
        result?.message || `${this.quickActionVerb} action completed.`,
        'success'
      );
    });
  }

  handleOpenWorkspace(event) {
    const recordId = event.currentTarget.dataset.id;
    const row = this.allRows.find((item) => item.recordId === recordId);
    if (!row || !row.canOpenWorkspace) {
      return;
    }

    this.modalState = {
      open: true,
      mode: 'workspace',
      recordId: row.recordId,
      recordNumber: row.recordNumber
    };
  }

  async handleCloseModal() {
    this.modalState = {
      open: false,
      mode: null,
      recordId: null,
      recordNumber: null
    };
    await this.loadRows();
  }

  handleRowClick(event) {
    const recordId = event.currentTarget.dataset.id;
    this.navigateToRecord(recordId);
  }

  handleRowKeyDown(event) {
    if (event.key !== 'Enter' && event.key !== ' ') {
      return;
    }
    event.preventDefault();
    const recordId = event.currentTarget.dataset.id;
    this.navigateToRecord(recordId);
  }

  handleStopRowNavigation(event) {
    event.stopPropagation();
  }

  navigateToRecord(recordId) {
    if (!recordId) {
      return;
    }

    this[NavigationMixin.Navigate]({
      type: 'standard__recordPage',
      attributes: {
        recordId,
        objectApiName: this.normalizedObjectApiName,
        actionName: 'view'
      }
    });
  }

  handlePreviousPage() {
    if (this.currentPage <= 1) {
      return;
    }
    this.currentPage -= 1;
    this.applyClientRows();
  }

  handleNextPage() {
    if (this.currentPage >= this.totalPages) {
      return;
    }
    this.currentPage += 1;
    this.applyClientRows();
  }

  async runRowAction(recordId, callback) {
    if (!recordId || this.isActionRunning) {
      return;
    }

    this.isActionRunning = true;
    this.setRowBusy(recordId, true);

    try {
      await callback();
    } catch (error) {
      this.toast('Action failed', this.reduceError(error), 'error');
      await this.loadRows();
    } finally {
      this.setRowBusy(recordId, false);
      this.isActionRunning = false;
    }
  }

  setRowBusy(recordId, isBusy) {
    this.allRows = this.allRows.map((row) => {
      return row.recordId === recordId ? { ...row, isBusy } : row;
    });
    this.applyClientRows();
  }

  mergeRow(nextRow) {
    if (!nextRow || !nextRow.recordId) {
      return;
    }

    const decorated = this.decorateRow(nextRow);
    this.allRows = this.allRows.map((row) => {
      return row.recordId === decorated.recordId
        ? { ...decorated, isBusy: false }
        : row;
    });
    this.applyClientRows();
  }

  applyClientRows(options = {}) {
    const { resetPage = false } = options;
    let nextRows = [...this.allRows];

    nextRows = this.filterRowsByCreatedDate(nextRows);
    nextRows = this.sortRowsByCreatedDate(nextRows);

    this.filteredRows = nextRows;

    if (resetPage) {
      this.currentPage = 1;
    }

    const totalPages = this.totalPages;
    if (this.currentPage > totalPages) {
      this.currentPage = totalPages;
    }
    if (this.currentPage < 1) {
      this.currentPage = 1;
    }

    const startIndex = (this.currentPage - 1) * PAGE_SIZE;
    this.rows = nextRows.slice(startIndex, startIndex + PAGE_SIZE);
  }

  filterRowsByCreatedDate(inputRows) {
    if (!this.filters.createdFrom && !this.filters.createdTo) {
      return inputRows;
    }

    const startDate = this.filters.createdFrom
      ? new Date(`${this.filters.createdFrom}T00:00:00`)
      : null;
    const endDate = this.filters.createdTo
      ? new Date(`${this.filters.createdTo}T23:59:59`)
      : null;

    return inputRows.filter((row) => {
      if (!row.createdDate) {
        return false;
      }

      const created = new Date(row.createdDate);
      if (Number.isNaN(created.getTime())) {
        return false;
      }

      if (startDate && created < startDate) {
        return false;
      }
      if (endDate && created > endDate) {
        return false;
      }
      return true;
    });
  }

  sortRowsByCreatedDate(inputRows) {
    const factor = this.filters.sortBy === 'createdAsc' ? 1 : -1;
    return [...inputRows].sort((left, right) => {
      const leftTime = left?.createdDate ? new Date(left.createdDate).getTime() : 0;
      const rightTime = right?.createdDate ? new Date(right.createdDate).getTime() : 0;
      return (leftTime - rightTime) * factor;
    });
  }

  isDateRangeValid() {
    if (!this.filters.createdFrom || !this.filters.createdTo) {
      return true;
    }
    const fromDate = new Date(this.filters.createdFrom);
    const toDate = new Date(this.filters.createdTo);
    return fromDate <= toDate;
  }

  formatCurrency(value) {
    const amount = Number(value || 0);
    return new Intl.NumberFormat(undefined, {
      style: 'currency',
      currency: 'USD',
      minimumFractionDigits: 2,
      maximumFractionDigits: 2
    }).format(amount);
  }

  formatDate(value) {
    if (!value) {
      return '—';
    }

    try {
      return new Intl.DateTimeFormat(undefined, {
        month: 'short',
        day: 'numeric',
        year: 'numeric'
      }).format(new Date(value));
    } catch {
      return value;
    }
  }

  formatDateTime(value) {
    if (!value) {
      return '—';
    }

    try {
      return new Intl.DateTimeFormat(undefined, {
        month: 'short',
        day: 'numeric',
        year: 'numeric',
        hour: '2-digit',
        minute: '2-digit'
      }).format(new Date(value));
    } catch {
      return value;
    }
  }

  formatNumber(value) {
    const numeric = Number(value || 0);
    return new Intl.NumberFormat(undefined, {
      maximumFractionDigits: 0
    }).format(numeric);
  }

  reduceError(error) {
    if (!error) {
      return 'Unexpected error.';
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
    return 'Unexpected error.';
  }

  toast(title, message, variant) {
    this.dispatchEvent(
      new ShowToastEvent({
        title,
        message,
        variant
      })
    );
  }
}
