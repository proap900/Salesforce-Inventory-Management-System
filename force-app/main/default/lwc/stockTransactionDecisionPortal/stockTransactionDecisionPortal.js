import { LightningElement, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import canCurrentUserDecide from '@salesforce/apex/StockTransactionDecisionController.canCurrentUserDecide';
import getDecisionRequests from '@salesforce/apex/StockTransactionDecisionController.getDecisionRequests';
import applyDecision from '@salesforce/apex/StockTransactionDecisionController.applyDecision';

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
  { label: 'Type', fieldName: 'type', type: 'text', sortable: true },
  { label: 'Inventory', fieldName: 'inventoryName', type: 'text', sortable: true },
  { label: 'Product', fieldName: 'productName', type: 'text', sortable: true },
  { label: 'Warehouse', fieldName: 'warehouseName', type: 'text', sortable: true },
  { label: 'Destination', fieldName: 'destinationWarehouseName', type: 'text', sortable: true },
  { label: 'Qty', fieldName: 'quantity', type: 'number', sortable: true },
  { label: 'Reason', fieldName: 'reason', type: 'text', sortable: true },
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
  { label: 'Reference', fieldName: 'reference', type: 'text', sortable: true },
  {
    type: 'action',
    typeAttributes: {
      rowActions: [
        { label: 'Approve', name: 'approve' },
        { label: 'Reject', name: 'reject' }
      ]
    }
  }
];

const TYPE_FILTER_OPTIONS = [
  { label: 'All Types', value: 'ALL' },
  { label: 'In', value: 'In' },
  { label: 'Out', value: 'Out' },
  { label: 'Transfer', value: 'Transfer' }
];

export default class StockTransactionDecisionPortal extends NavigationMixin(LightningElement) {
  columns = COLUMNS;
  static PAGE_SIZE = 10;

  allRows = [];
  displayRows = [];
  isLoading = true;
  errorMessage;
  canDecide = false;

  typeFilter = 'ALL';
  searchTerm = '';
  currentPage = 1;

  sortedBy = 'requestedDate';
  sortDirection = 'desc';

  wiredRequestsResult;

  isDecisionModalOpen = false;
  isSubmittingDecision = false;
  selectedDecision;
  selectedRow;
  decisionRemarks = '';

  @wire(canCurrentUserDecide)
  wiredCanDecide({ data, error }) {
    if (data !== undefined) {
      this.canDecide = data;
      return;
    }

    if (error) {
      this.canDecide = false;
      this.errorMessage = this.reduceError(error);
    }
  }

  @wire(getDecisionRequests)
  wiredDecisionRequests(result) {
    this.wiredRequestsResult = result;
    const { data, error } = result;

    if (data) {
      this.allRows = (data || []).map((row) => ({
        ...row,
        approvalBlockedReason: this.getApprovalBlockedReason(row)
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
      this.displayRows = [];
      this.isLoading = false;
      this.currentPage = 1;
    }
  }

  get hasRows() {
    return this.displayRows.length > 0;
  }

  get paginatedRows() {
    const startIndex = (this.currentPage - 1) * StockTransactionDecisionPortal.PAGE_SIZE;
    return this.displayRows.slice(startIndex, startIndex + StockTransactionDecisionPortal.PAGE_SIZE);
  }

  get totalPages() {
    return Math.max(1, Math.ceil(this.displayRows.length / StockTransactionDecisionPortal.PAGE_SIZE));
  }

  get hasPagination() {
    return this.displayRows.length > StockTransactionDecisionPortal.PAGE_SIZE;
  }

  get isFirstPage() {
    return this.currentPage <= 1;
  }

  get isLastPage() {
    return this.currentPage >= this.totalPages;
  }

  get typeFilterOptions() {
    return TYPE_FILTER_OPTIONS;
  }

  get displayCountLabel() {
    if (!this.hasRows) {
      return 'Showing 0 submitted request(s)';
    }

    const startIndex = (this.currentPage - 1) * StockTransactionDecisionPortal.PAGE_SIZE + 1;
    const endIndex = Math.min(startIndex + StockTransactionDecisionPortal.PAGE_SIZE - 1, this.displayRows.length);
    return `Showing ${startIndex}-${endIndex} of ${this.displayRows.length} submitted request(s)`;
  }

  get pageIndicatorLabel() {
    return `Page ${this.currentPage} of ${this.totalPages}`;
  }

  get decisionModalTitle() {
    return this.selectedDecision === 'Approved' ? 'Approve Request' : 'Reject Request';
  }

  get decisionContextLabel() {
    if (!this.selectedRow) {
      return '';
    }

    return `Request ${this.selectedRow.requestNumber} - ${this.selectedRow.type}`;
  }

  handleTypeFilterChange(event) {
    this.typeFilter = event.detail.value;
    this.currentPage = 1;
    this.applyFiltersAndSort();
  }

  handleSearchChange(event) {
    this.searchTerm = event.target.value || '';
    this.currentPage = 1;
    this.applyFiltersAndSort();
  }

  handleClearFilters() {
    this.typeFilter = 'ALL';
    this.searchTerm = '';
    this.currentPage = 1;
    this.applyFiltersAndSort();
  }

  handleSort(event) {
    this.sortedBy = event.detail.fieldName;
    this.sortDirection = event.detail.sortDirection;
    this.currentPage = 1;
    this.applyFiltersAndSort();
  }

  handleRowAction(event) {
    const actionName = event.detail.action?.name;
    const row = event.detail.row;

    if (actionName === 'openRecord') {
      this.navigateToRecord(row?.id);
      return;
    }

    if (actionName === 'approve') {
      if (row?.approvalBlockedReason) {
        this.dispatchEvent(
          new ShowToastEvent({
            title: 'Cannot approve this request',
            message: row.approvalBlockedReason,
            variant: 'error'
          })
        );
        return;
      }

      this.openDecisionModal(row, 'Approved');
      return;
    }

    if (actionName === 'reject') {
      this.openDecisionModal(row, 'Rejected');
    }
  }

  handleRemarksChange(event) {
    this.decisionRemarks = event.target.value || '';
  }

  openDecisionModal(row, decision) {
    this.selectedRow = row;
    this.selectedDecision = decision;
    this.decisionRemarks = '';
    this.isDecisionModalOpen = true;
  }

  closeDecisionModal() {
    if (this.isSubmittingDecision) {
      return;
    }

    this.isDecisionModalOpen = false;
    this.selectedRow = null;
    this.selectedDecision = null;
    this.decisionRemarks = '';
  }

  async submitDecision() {
    if (!this.selectedRow?.id || !this.selectedDecision) {
      return;
    }

    if (!this.decisionRemarks.trim()) {
      this.dispatchEvent(
        new ShowToastEvent({
          title: 'Remarks required',
          message: 'Manager remarks are required to submit a decision.',
          variant: 'error'
        })
      );
      return;
    }

    this.isSubmittingDecision = true;
    try {
      await applyDecision({
        requestId: this.selectedRow.id,
        decision: this.selectedDecision,
        managerRemarks: this.decisionRemarks
      });

      this.dispatchEvent(
        new ShowToastEvent({
          title: 'Decision saved',
          message: `Request ${this.selectedRow.requestNumber} marked as ${this.selectedDecision}.`,
          variant: 'success'
        })
      );

      this.closeDecisionModal();
      this.isLoading = true;
      await refreshApex(this.wiredRequestsResult);
    } catch (error) {
      this.dispatchEvent(
        new ShowToastEvent({
          title: 'Unable to save decision',
          message: this.reduceError(error),
          variant: 'error'
        })
      );
    } finally {
      this.isSubmittingDecision = false;
      this.isLoading = false;
    }
  }

  async handleRefresh() {
    this.isLoading = true;
    try {
      await refreshApex(this.wiredRequestsResult);
    } finally {
      this.isLoading = false;
    }
  }

  applyFiltersAndSort() {
    let rows = [...this.allRows];

    if (this.typeFilter !== 'ALL') {
      rows = rows.filter((row) => row.type === this.typeFilter);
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
          row.reason,
          row.reference,
          row.requestedByName
        ]
          .filter((value) => value)
          .join(' ')
          .toLowerCase();

        return searchable.includes(search);
      });
    }

    rows.sort((left, right) => this.compareRows(left, right, this.sortedBy, this.sortDirection));
    this.displayRows = rows;

    if (this.currentPage > this.totalPages) {
      this.currentPage = this.totalPages;
    }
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

  navigateToRecord(recordId) {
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

  reduceError(error) {
    const rawMessage = this.extractErrorMessage(error);
    if (!rawMessage) {
      return 'Unable to process request due to an unexpected error.';
    }

    const cleanedMessage = this.cleanPlatformMessage(rawMessage);
    return this.toFriendlyError(cleanedMessage);
  }

  getApprovalBlockedReason(row) {
    if (!row || row.type !== 'Transfer') {
      return null;
    }

    if (!row.warehouseName || !row.destinationWarehouseName) {
      return 'Transfer approval needs both source and destination warehouses. Please update the request record and try again.';
    }

    return null;
  }

  extractErrorMessage(error) {
    if (!error) {
      return null;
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

    return null;
  }

  cleanPlatformMessage(message) {
    let cleaned = String(message || '').trim();

    // Strip Salesforce wrapper text and stack traces.
    cleaned = cleaned.replace(/^.*FIELD_CUSTOM_VALIDATION_EXCEPTION,\s*/i, '');
    cleaned = cleaned.replace(/:\s*\[\]\s*Class\..*$/i, '');
    cleaned = cleaned.replace(/\s*Class\..*$/i, '');
    cleaned = cleaned.replace(/\s*Trigger\..*$/i, '');

    return cleaned.trim();
  }

  toFriendlyError(message) {
    const normalized = (message || '').toLowerCase();

    if (normalized.includes('source warehouse and destination warehouse are required for transfer transactions')) {
      return 'Transfer approval failed because source or destination warehouse details are missing. Open the request and complete warehouse details, then approve again.';
    }

    if (
      normalized.includes('no inventory found for product') ||
      normalized.includes('destination inventory') ||
      normalized.includes('cannot approve this transfer because destination inventory')
    ) {
      return 'Transfer approval needs a destination inventory record for the same product in the destination warehouse. Create/select destination inventory on the request and try again.';
    }

    if (normalized.includes('transfer approval needs both source and destination warehouses')) {
      return message;
    }

    if (normalized.includes('manager remarks are required')) {
      return 'Please enter manager remarks before submitting the decision.';
    }

    if (normalized.includes('only submitted requests can be approved or rejected')) {
      return 'This request was already processed. Refresh the portal to view the latest queue.';
    }

    if (normalized.includes('only inventory manager or system administrator can approve or reject requests')) {
      return 'You do not have permission to approve or reject requests. Please contact an Inventory Manager.';
    }

    return message || 'Unable to process request due to an unexpected error.';
  }
}
