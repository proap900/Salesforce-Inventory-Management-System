import { LightningElement, api } from "lwc";
import { NavigationMixin } from "lightning/navigation";
import {
  PROCUREMENT_STATUS_TONE_MAP,
  sortRows,
  getHeaderLabel,
  getStatusToneClass
} from "c/imsManagerOpsUtils";

export default class ImsManagerProcurementOps extends NavigationMixin(
  LightningElement
) {
  @api requestRows = [];
  @api pipelineRows = [];
  @api canApproveStockRequests;
  @api canCreateStockTransactions;
  @api canReadPurchaseOrders;
  requestSortBy = "name";
  requestSortDirection = "asc";
  requestPageNumber = 1;
  requestPageSize = 10;
  transferSortBy = "name";
  transferSortDirection = "asc";
  transferPageNumber = 1;
  transferPageSize = 10;
  pipelineSortBy = "poNumber";
  pipelineSortDirection = "asc";
  pipelinePageNumber = 1;
  pipelinePageSize = 10;

  get hasRequests() {
    return (this.nonTransferRequestRows || []).length > 0;
  }

  get nonTransferRequestRows() {
    return (this.requestRows || []).filter((row) => row.type !== "Transfer");
  }

  get hasTransfersToApprove() {
    return (this.transferRequestRows || []).length > 0;
  }

  get transferRequestRows() {
    return (this.requestRows || []).filter((row) => row.type === "Transfer");
  }

  get hasPipeline() {
    return (this.pipelineRows || []).length > 0;
  }

  get requestCountLabel() {
    return `${(this.nonTransferRequestRows || []).length} pending`;
  }

  get transferCountLabel() {
    return `${(this.transferRequestRows || []).length} pending transfer`;
  }

  get pipelineCountLabel() {
    return `${(this.pipelineRows || []).length} active`;
  }

  get disablePurchaseOrderListAction() {
    return !this.canReadPurchaseOrders;
  }

  get disableNewTransactionAction() {
    return !this.canCreateStockTransactions;
  }

  get requestTotalRecords() {
    return (this.nonTransferRequestRows || []).length;
  }

  get requestTotalPages() {
    return Math.ceil(this.requestTotalRecords / this.requestPageSize);
  }

  get canPreviousRequestPage() {
    return this.requestPageNumber > 1;
  }

  get canNextRequestPage() {
    return this.requestPageNumber < this.requestTotalPages;
  }

  get canPreviousRequestPaginationDisabled() {
    return !this.canPreviousRequestPage;
  }

  get canNextRequestPaginationDisabled() {
    return !this.canNextRequestPage;
  }

  get requestStartRecord() {
    return this.requestTotalRecords === 0 ? 0 : (this.requestPageNumber - 1) * this.requestPageSize + 1;
  }

  get requestEndRecord() {
    return Math.min(this.requestPageNumber * this.requestPageSize, this.requestTotalRecords);
  }

  get sortedRequestRows() {
    const sorted = sortRows(
      this.nonTransferRequestRows,
      this.requestSortBy,
      this.requestSortDirection
    );

    const startIndex = (this.requestPageNumber - 1) * this.requestPageSize;
    const endIndex = startIndex + this.requestPageSize;
    return sorted.slice(startIndex, endIndex);
  }

  get transferTotalRecords() {
    return (this.transferRequestRows || []).length;
  }

  get transferTotalPages() {
    return Math.ceil(this.transferTotalRecords / this.transferPageSize);
  }

  get canPreviousTransferPage() {
    return this.transferPageNumber > 1;
  }

  get canNextTransferPage() {
    return this.transferPageNumber < this.transferTotalPages;
  }

  get canPreviousTransferPaginationDisabled() {
    return !this.canPreviousTransferPage;
  }

  get canNextTransferPaginationDisabled() {
    return !this.canNextTransferPage;
  }

  get transferStartRecord() {
    return this.transferTotalRecords === 0 ? 0 : (this.transferPageNumber - 1) * this.transferPageSize + 1;
  }

  get transferEndRecord() {
    return Math.min(this.transferPageNumber * this.transferPageSize, this.transferTotalRecords);
  }

  get sortedTransferRows() {
    const sorted = sortRows(
      this.transferRequestRows,
      this.transferSortBy,
      this.transferSortDirection
    );

    const startIndex = (this.transferPageNumber - 1) * this.transferPageSize;
    const endIndex = startIndex + this.transferPageSize;
    return sorted.slice(startIndex, endIndex);
  }

  get pipelineTotalRecords() {
    return (this.pipelineRows || []).length;
  }

  get pipelineTotalPages() {
    return Math.ceil(this.pipelineTotalRecords / this.pipelinePageSize);
  }

  get canPreviousPipelinePage() {
    return this.pipelinePageNumber > 1;
  }

  get canNextPipelinePage() {
    return this.pipelinePageNumber < this.pipelineTotalPages;
  }

  get canPreviousPipelinePaginationDisabled() {
    return !this.canPreviousPipelinePage;
  }

  get canNextPipelinePaginationDisabled() {
    return !this.canNextPipelinePage;
  }

  get pipelineStartRecord() {
    return this.pipelineTotalRecords === 0 ? 0 : (this.pipelinePageNumber - 1) * this.pipelinePageSize + 1;
  }

  get pipelineEndRecord() {
    return Math.min(this.pipelinePageNumber * this.pipelinePageSize, this.pipelineTotalRecords);
  }

  get sortedPipelineRows() {
    const sorted = sortRows(
      this.pipelineRows,
      this.pipelineSortBy,
      this.pipelineSortDirection
    ).map((row) => ({
      ...row,
      statusClass: `status-chip ${getStatusToneClass(row.status, PROCUREMENT_STATUS_TONE_MAP)}`
    }));

    const startIndex = (this.pipelinePageNumber - 1) * this.pipelinePageSize;
    const endIndex = startIndex + this.pipelinePageSize;
    return sorted.slice(startIndex, endIndex);
  }

  get requestNameHeader() {
    return getHeaderLabel(
      "Request",
      "name",
      this.requestSortBy,
      this.requestSortDirection
    );
  }

  get requestInventoryHeader() {
    return getHeaderLabel(
      "Inventory",
      "inventoryName",
      this.requestSortBy,
      this.requestSortDirection
    );
  }

  get requestQtyHeader() {
    return getHeaderLabel(
      "Qty",
      "quantity",
      this.requestSortBy,
      this.requestSortDirection
    );
  }

  get requestSourceHeader() {
    return getHeaderLabel(
      "Source",
      "sourceType",
      this.requestSortBy,
      this.requestSortDirection
    );
  }

  get transferNameHeader() {
    return getHeaderLabel(
      "Transfer",
      "name",
      this.transferSortBy,
      this.transferSortDirection
    );
  }

  get transferInventoryHeader() {
    return getHeaderLabel(
      "From",
      "inventoryName",
      this.transferSortBy,
      this.transferSortDirection
    );
  }

  get transferDestWarehouseHeader() {
    return getHeaderLabel(
      "To Warehouse",
      "destWarehouseName",
      this.transferSortBy,
      this.transferSortDirection
    );
  }

  get transferQtyHeader() {
    return getHeaderLabel(
      "Qty",
      "quantity",
      this.transferSortBy,
      this.transferSortDirection
    );
  }

  get pipelinePoHeader() {
    return getHeaderLabel(
      "PO",
      "poNumber",
      this.pipelineSortBy,
      this.pipelineSortDirection
    );
  }

  get pipelineSupplierHeader() {
    return getHeaderLabel(
      "Supplier",
      "supplierName",
      this.pipelineSortBy,
      this.pipelineSortDirection
    );
  }

  get pipelineStatusHeader() {
    return getHeaderLabel(
      "Status",
      "status",
      this.pipelineSortBy,
      this.pipelineSortDirection
    );
  }

  get pipelineTotalHeader() {
    return getHeaderLabel(
      "Total",
      "totalAmount",
      this.pipelineSortBy,
      this.pipelineSortDirection
    );
  }

  get pipelineTotalAmount() {
    return (this.pipelineRows || []).reduce(
      (sum, row) => sum + (Number(row.totalAmount) || 0),
      0
    );
  }

  get pipelinePendingCount() {
    return (this.pipelineRows || []).filter(
      (row) =>
        getStatusToneClass(row.status, PROCUREMENT_STATUS_TONE_MAP) ===
        "tone-pending"
    ).length;
  }

  get pipelineApprovedCount() {
    return (this.pipelineRows || []).filter(
      (row) =>
        getStatusToneClass(row.status, PROCUREMENT_STATUS_TONE_MAP) ===
        "tone-approved"
    ).length;
  }

  get pipelineDraftCount() {
    return (this.pipelineRows || []).filter(
      (row) =>
        getStatusToneClass(row.status, PROCUREMENT_STATUS_TONE_MAP) ===
        "tone-draft"
    ).length;
  }

  get pipelineRejectedCount() {
    return (this.pipelineRows || []).filter(
      (row) =>
        getStatusToneClass(row.status, PROCUREMENT_STATUS_TONE_MAP) ===
        "tone-rejected"
    ).length;
  }

  get pipelineOtherCount() {
    return (this.pipelineRows || []).filter(
      (row) =>
        getStatusToneClass(row.status, PROCUREMENT_STATUS_TONE_MAP) ===
        "tone-neutral"
    ).length;
  }

  handleSortRequest(event) {
    const field = event.currentTarget.dataset.field;
    this.requestSortDirection =
      this.requestSortBy === field && this.requestSortDirection === "asc"
        ? "desc"
        : "asc";
    this.requestSortBy = field;
    this.requestPageNumber = 1;
  }

  handleSortTransfer(event) {
    const field = event.currentTarget.dataset.field;
    this.transferSortDirection =
      this.transferSortBy === field && this.transferSortDirection === "asc"
        ? "desc"
        : "asc";
    this.transferSortBy = field;
    this.transferPageNumber = 1;
  }

  handleSortPipeline(event) {
    const field = event.currentTarget.dataset.field;
    this.pipelineSortDirection =
      this.pipelineSortBy === field && this.pipelineSortDirection === "asc"
        ? "desc"
        : "asc";
    this.pipelineSortBy = field;
    this.pipelinePageNumber = 1;
  }

  handlePreviousRequestPage() {
    if (this.canPreviousRequestPage) {
      this.requestPageNumber--;
    }
  }

  handleNextRequestPage() {
    if (this.canNextRequestPage) {
      this.requestPageNumber++;
    }
  }

  handlePreviousTransferPage() {
    if (this.canPreviousTransferPage) {
      this.transferPageNumber--;
    }
  }

  handleNextTransferPage() {
    if (this.canNextTransferPage) {
      this.transferPageNumber++;
    }
  }

  handlePreviousPipelinePage() {
    if (this.canPreviousPipelinePage) {
      this.pipelinePageNumber--;
    }
  }

  handleNextPipelinePage() {
    if (this.canNextPipelinePage) {
      this.pipelinePageNumber++;
    }
  }

  handleOpenRequests() {
    this.navigateToObjectList("Stock_Transaction_Request__c");
  }

  handleNewTransaction() {
    this[NavigationMixin.Navigate]({
      type: "standard__objectPage",
      attributes: {
        objectApiName: "Stock_Transaction__c",
        actionName: "new"
      }
    });
  }

  handleOpenPurchaseOrders() {
    this.navigateToObjectList("Purchase_Order__c");
  }

  handleViewRequest(event) {
    this.navigateToRecord(event.currentTarget.dataset.id, "view");
  }

  handleApproveRequest(event) {
    this.navigateToRecord(event.currentTarget.dataset.id, "edit");
  }

  handleViewPo(event) {
    this.navigateToRecord(event.currentTarget.dataset.id, "view");
  }

  navigateToObjectList(objectApiName) {
    this[NavigationMixin.Navigate]({
      type: "standard__objectPage",
      attributes: {
        objectApiName,
        actionName: "list"
      }
    });
  }

  navigateToRecord(recordId, actionName) {
    if (!recordId) {
      return;
    }

    this[NavigationMixin.Navigate]({
      type: "standard__recordPage",
      attributes: {
        recordId,
        actionName
      }
    });
  }
}
