import { LightningElement, api } from "lwc";
import { NavigationMixin } from "lightning/navigation";
import {
  SALES_STATUS_TONE_MAP,
  sortRows,
  getHeaderLabel,
  getStatusToneClass
} from "c/imsManagerOpsUtils";

export default class ImsManagerSalesOps extends NavigationMixin(
  LightningElement
) {
  @api requestRows = [];
  @api pipelineRows = [];
  @api canApproveStockRequests;
  @api canCreateStockTransactions;
  @api canReadOrders;
  requestSortBy = "name";
  requestSortDirection = "asc";
  pipelineSortBy = "orderNumber";
  pipelineSortDirection = "asc";

  get hasRequests() {
    return (this.requestRows || []).length > 0;
  }

  get hasPipeline() {
    return (this.pipelineRows || []).length > 0;
  }

  get requestCountLabel() {
    return `${(this.requestRows || []).length} pending`;
  }

  get pipelineCountLabel() {
    return `${(this.pipelineRows || []).length} active`;
  }

  get disableOrderListAction() {
    return !this.canReadOrders;
  }

  get disableNewTransactionAction() {
    return !this.canCreateStockTransactions;
  }

  get sortedRequestRows() {
    return sortRows(
      this.requestRows,
      this.requestSortBy,
      this.requestSortDirection
    );
  }

  get sortedPipelineRows() {
    return sortRows(
      this.pipelineRows,
      this.pipelineSortBy,
      this.pipelineSortDirection
    ).map((row) => ({
      ...row,
      statusClass: `status-chip ${getStatusToneClass(row.status, SALES_STATUS_TONE_MAP)}`
    }));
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

  get requestReasonHeader() {
    return getHeaderLabel(
      "Reason",
      "outReason",
      this.requestSortBy,
      this.requestSortDirection
    );
  }

  get pipelineOrderHeader() {
    return getHeaderLabel(
      "Order",
      "orderNumber",
      this.pipelineSortBy,
      this.pipelineSortDirection
    );
  }

  get pipelineCustomerHeader() {
    return getHeaderLabel(
      "Customer",
      "customerName",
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
        getStatusToneClass(row.status, SALES_STATUS_TONE_MAP) === "tone-pending"
    ).length;
  }

  get pipelineApprovedCount() {
    return (this.pipelineRows || []).filter(
      (row) =>
        getStatusToneClass(row.status, SALES_STATUS_TONE_MAP) ===
        "tone-approved"
    ).length;
  }

  get pipelineDraftCount() {
    return (this.pipelineRows || []).filter(
      (row) =>
        getStatusToneClass(row.status, SALES_STATUS_TONE_MAP) === "tone-draft"
    ).length;
  }

  get pipelineRejectedCount() {
    return (this.pipelineRows || []).filter(
      (row) =>
        getStatusToneClass(row.status, SALES_STATUS_TONE_MAP) ===
        "tone-rejected"
    ).length;
  }

  get pipelineOtherCount() {
    return (this.pipelineRows || []).filter(
      (row) =>
        getStatusToneClass(row.status, SALES_STATUS_TONE_MAP) === "tone-neutral"
    ).length;
  }

  handleSortRequest(event) {
    const field = event.currentTarget.dataset.field;
    this.requestSortDirection =
      this.requestSortBy === field && this.requestSortDirection === "asc"
        ? "desc"
        : "asc";
    this.requestSortBy = field;
  }

  handleSortPipeline(event) {
    const field = event.currentTarget.dataset.field;
    this.pipelineSortDirection =
      this.pipelineSortBy === field && this.pipelineSortDirection === "asc"
        ? "desc"
        : "asc";
    this.pipelineSortBy = field;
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

  handleOpenOrders() {
    this.navigateToObjectList("Order__c");
  }

  handleViewRequest(event) {
    this.navigateToRecord(event.currentTarget.dataset.id, "view");
  }

  handleApproveRequest(event) {
    this.navigateToRecord(event.currentTarget.dataset.id, "edit");
  }

  handleViewOrder(event) {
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
