import { LightningElement, wire, track } from "lwc";
import { NavigationMixin } from "lightning/navigation";
import getProcurementDashboard from "@salesforce/apex/IMSUiController.getProcurementDashboard";
import updatePoLineReceivedQty from "@salesforce/apex/IMSUiController.updatePoLineReceivedQty";
import getPOLineItems from "@salesforce/apex/IMSProcurementService.getPOLineItems";
import { refreshApex } from "@salesforce/apex";
import { encodeDefaultFieldValues } from "lightning/pageReferenceUtils";
import {
  getStatusToneClass,
  sortRows,
  getSortableHeaderLabel,
  getStatusClassFromMap,
  getLaneClassFromMap,
  isOverdue,
  getLaneCardClass,
  getPoRowClass,
  matchesFilter,
  buildAutoName,
  buildReceivingWorklist,
  getFilterChipClass,
  formatLastRefreshedLabel
} from "c/imsProcurementHubUtils";

export default class ImsProcurementHub extends NavigationMixin(
  LightningElement
) {
  dashboard;
  error;
  wiredDashboardResult;
  isInitialLoad = true;
  isRefreshing = false;
  lastRefreshedAt;
  activeFilter = "ALL";
  urgentSortBy = "expectedDate";
  urgentSortDirection = "asc";
  poLinesSortBy = "createdDate";
  poLinesSortDirection = "desc";
  isReceiveQtyModalOpen = false;
  selectedPoLineId;
  selectedPoLineName;
  selectedPoLineOrderedQty = 0;
  receiveQtyInput = 0;
  receiptUpdateError;
  actionError;
  @track expandedPoIds = new Set();
  @track poLineItems = {};
  @track urgentPageNumber = 1;
  urgentPageSize = 10;
  @track receivingPageNumber = 1;
  receivingPageSize = 10;
  receivingSortBy = "poNumber";
  receivingSortDirection = "asc";

  @wire(getProcurementDashboard, { limitSize: 8 })
  wiredDashboard(value) {
    this.wiredDashboardResult = value;
    const { data, error } = value;

    if (data) {
      this.isInitialLoad = false;
      this.isRefreshing = false;
      this.lastRefreshedAt = new Date();
      this.dashboard = {
        ...data,
        urgentPurchaseOrders: (data.urgentPurchaseOrders || []).map((row) => ({
          ...row,
          statusClass: getStatusClassFromMap(row.status),
          isOverdue: isOverdue(row.expectedDate, row.status),
          rowClass: getPoRowClass(row.expectedDate, row.status)
        })),
        statusLanes: (data.statusLanes || []).map((lane) => ({
          ...lane,
          laneClass: getLaneClassFromMap(lane.key),
          records: (lane.records || []).map((row) => ({
            ...row,
            statusClass: getStatusClassFromMap(row.status),
            isOverdue: isOverdue(row.expectedDate, row.status),
            laneCardClass: getLaneCardClass(row.expectedDate, row.status)
          }))
        }))
      };
      this.error = undefined;
    } else if (error) {
      this.isInitialLoad = false;
      this.isRefreshing = false;
      this.error = error;
      this.dashboard = undefined;
    }
  }

  get isLoading() {
    return this.isInitialLoad || this.isRefreshing;
  }

  get sortedUrgentPurchaseOrders() {
    const sorted = sortRows(
      this.urgentPurchaseOrders,
      this.urgentSortBy,
      this.urgentSortDirection
    );
    
    const startIndex = (this.urgentPageNumber - 1) * this.urgentPageSize;
    const endIndex = startIndex + this.urgentPageSize;
    const paginated = sorted.slice(startIndex, endIndex);
    
    return paginated.map((row) => {
      const isExpanded = this.isPoExpanded(row.id);
      const lineItems = this.getPoLineItemsForPo(row.id);
      return {
        ...row,
        statusToneClass: getStatusToneClass(row.status),
        isExpanded,
        expandIconClass: isExpanded ? 'expanded' : '',
        expandIconName: isExpanded ? 'utility:chevrondown' : 'utility:chevronright',
        lineItems,
        hasLineItems: lineItems.length > 0,
        poLineItemsCount: lineItems.length,
        expandedRowKey: row.id + '-expanded'
      };
    });
  }

  get sortedPoLines() {
    return sortRows(
      this.recentPoLines,
      this.poLinesSortBy,
      this.poLinesSortDirection
    ).map((row) => ({
      ...row,
      statusToneClass: getStatusToneClass(row.status)
    }));
  }

  get receivingWorklist() {
    const allItems = buildReceivingWorklist(this.sortedPoLines);
    
    // Sort receiving worklist
    const sorted = allItems.sort((a, b) => {
      let aVal, bVal;
      
      if (this.receivingSortBy === "poNumber") {
        aVal = a.poNumber || "";
        bVal = b.poNumber || "";
      } else if (this.receivingSortBy === "status") {
        aVal = a.receiveStatusClass || "";
        bVal = b.receiveStatusClass || "";
      } else {
        aVal = a[this.receivingSortBy] || "";
        bVal = b[this.receivingSortBy] || "";
      }
      
      if (typeof aVal === "string") {
        aVal = aVal.toLowerCase();
        bVal = bVal.toLowerCase();
      }
      
      if (aVal < bVal) return this.receivingSortDirection === "asc" ? -1 : 1;
      if (aVal > bVal) return this.receivingSortDirection === "asc" ? 1 : -1;
      return 0;
    });
    
    // Apply pagination
    const startIndex = (this.receivingPageNumber - 1) * this.receivingPageSize;
    const endIndex = startIndex + this.receivingPageSize;
    return sorted.slice(startIndex, endIndex);
  }

  get sortedReceivingWorklist() {
    return buildReceivingWorklist(this.sortedPoLines);
  }

  get hasReceivingWorklist() {
    return this.sortedReceivingWorklist.length > 0;
  }

  get receivingTotalRecords() {
    return this.sortedReceivingWorklist.length;
  }

  get receivingTotalPages() {
    return Math.ceil(this.receivingTotalRecords / this.receivingPageSize);
  }

  get canPreviousReceivingPage() {
    return this.receivingPageNumber > 1;
  }

  get canNextReceivingPage() {
    return this.receivingPageNumber < this.receivingTotalPages;
  }

  get canPreviousReceivingPaginationDisabled() {
    return !this.canPreviousReceivingPage;
  }

  get canNextReceivingPaginationDisabled() {
    return !this.canNextReceivingPage;
  }

  get receivingStartRecord() {
    return this.receivingTotalRecords === 0 ? 0 : (this.receivingPageNumber - 1) * this.receivingPageSize + 1;
  }

  get receivingEndRecord() {
    return Math.min(this.receivingPageNumber * this.receivingPageSize, this.receivingTotalRecords);
  }

  get urgentDraftCount() {
    return this.urgentPurchaseOrders.filter(
      (r) => getStatusToneClass(r.status) === "tone-draft"
    ).length;
  }

  get urgentPendingCount() {
    return this.urgentPurchaseOrders.filter(
      (r) => getStatusToneClass(r.status) === "tone-pending"
    ).length;
  }

  get urgentApprovedCount() {
    return this.urgentPurchaseOrders.filter(
      (r) => getStatusToneClass(r.status) === "tone-approved"
    ).length;
  }

  get urgentTotalAmount() {
    return this.urgentPurchaseOrders.reduce(
      (sum, r) => sum + (r.totalAmount || 0),
      0
    );
  }

  get urgentHeaderPo() {
    return getSortableHeaderLabel(
      "PO",
      this.urgentSortBy,
      "poNumber",
      this.urgentSortDirection
    );
  }

  get urgentHeaderStatus() {
    return getSortableHeaderLabel(
      "Status",
      this.urgentSortBy,
      "status",
      this.urgentSortDirection
    );
  }

  get poLinesHeaderName() {
    return getSortableHeaderLabel(
      "Line Item",
      this.poLinesSortBy,
      "name",
      this.poLinesSortDirection
    );
  }

  get poLinesHeaderStatus() {
    return getSortableHeaderLabel(
      "Status",
      this.poLinesSortBy,
      "status",
      this.poLinesSortDirection
    );
  }

  get openPurchaseOrders() {
    return this.dashboard?.openPurchaseOrders ?? 0;
  }

  get pendingApprovals() {
    return this.dashboard?.pendingApprovals ?? 0;
  }

  get lowStockItems() {
    return this.dashboard?.lowStockItems ?? 0;
  }

  get activeSuppliers() {
    return this.dashboard?.activeSuppliers ?? 0;
  }

  get urgentPurchaseOrders() {
    const rows = this.dashboard?.urgentPurchaseOrders || [];
    return rows.filter((row) => matchesFilter(row, this.activeFilter));
  }

  get criticalInventory() {
    return this.dashboard?.criticalInventory || [];
  }

  get recentPoLines() {
    return this.dashboard?.recentPoLines || [];
  }

  get statusLanes() {
    const lanes = this.dashboard?.statusLanes || [];
    return lanes.map((lane) => {
      const filteredRecords = (lane.records || []).filter((row) =>
        matchesFilter(row, this.activeFilter)
      );
      return {
        ...lane,
        records: filteredRecords,
        displayedCount: filteredRecords.length
      };
    });
  }

  get hasStatusLanes() {
    return this.statusLanes.length > 0;
  }

  get allFilterClass() {
    return getFilterChipClass(this.activeFilter, "ALL");
  }

  get overdueFilterClass() {
    return getFilterChipClass(this.activeFilter, "OVERDUE");
  }

  get submittedFilterClass() {
    return getFilterChipClass(this.activeFilter, "SUBMITTED");
  }

  get approvedFilterClass() {
    return getFilterChipClass(this.activeFilter, "APPROVED");
  }

  get capabilities() {
    return this.dashboard?.capabilities || {};
  }

  get canCreatePurchaseOrder() {
    return !!this.capabilities.canCreatePurchaseOrders;
  }

  get canCreateSupplier() {
    return !!this.capabilities.canCreateSuppliers;
  }

  get canCreatePoLine() {
    return !!this.capabilities.canCreatePoLines;
  }

  get canReadPurchaseOrders() {
    return !!this.capabilities.canReadPurchaseOrders;
  }

  get canReadSuppliers() {
    return !!this.capabilities.canReadSuppliers;
  }

  get canReadInventory() {
    return !!this.capabilities.canReadInventory;
  }

  get canReadPoLines() {
    return !!this.capabilities.canReadPoLines;
  }

  get canEditPurchaseOrders() {
    return !!this.capabilities.canEditPurchaseOrders;
  }

  get canEditPoLines() {
    return !!this.capabilities.canEditPoLines;
  }

  get hasAnyQuickActions() {
    return (
      this.canCreateSupplier ||
      this.canReadPurchaseOrders ||
      this.canCreatePoLine
    );
  }

  get hasUrgentPurchaseOrders() {
    return this.urgentPurchaseOrders.length > 0;
  }

  get urgentPoTotalPages() {
    return Math.ceil(this.urgentPurchaseOrders.length / this.urgentPageSize);
  }

  get urgentPoStartRecord() {
    return (this.urgentPageNumber - 1) * this.urgentPageSize + 1;
  }

  get urgentPoEndRecord() {
    return Math.min(this.urgentPageNumber * this.urgentPageSize, this.urgentPurchaseOrders.length);
  }

  get canPreviousUrgentPage() {
    return this.urgentPageNumber > 1;
  }

  get canNextUrgentPage() {
    return this.urgentPageNumber < this.urgentPoTotalPages;
  }

  get canPreviousPaginationDisabled() {
    return !this.canPreviousUrgentPage;
  }

  get canNextPaginationDisabled() {
    return !this.canNextUrgentPage;
  }

  get hasCriticalInventory() {
    return this.criticalInventory.length > 0;
  }

  get hasRecentPoLines() {
    return this.recentPoLines.length > 0;
  }

  get hasError() {
    return !!this.error;
  }

  get showSkeleton() {
    return this.isInitialLoad && !this.dashboard;
  }

  get hasDashboardData() {
    return !!this.dashboard;
  }

  get lastRefreshedLabel() {
    return formatLastRefreshedLabel(this.lastRefreshedAt);
  }

  get urgentEmptyMessage() {
    return this.canReadPurchaseOrders
      ? "No open purchase orders found."
      : "Purchase order list is hidden due to access permissions.";
  }

  get criticalInventoryEmptyMessage() {
    return this.canReadInventory
      ? "No low stock alerts at the moment."
      : "Inventory alerts are hidden due to access permissions.";
  }

  get poLinesEmptyMessage() {
    return this.canReadPoLines
      ? "No purchase order lines found yet."
      : "PO lines are hidden due to access permissions.";
  }

  get laneEmptyMessage() {
    return this.canReadPurchaseOrders
      ? "No records in this stage."
      : "Records are hidden due to access permissions.";
  }

  async handleRefresh() {
    if (this.wiredDashboardResult && !this.isRefreshing) {
      this.isRefreshing = true;
      try {
        await refreshApex(this.wiredDashboardResult);
      } finally {
        // Guard against stuck spinner if wire callback does not fire.
        this.isRefreshing = false;
      }
    }
  }

  handleFilterChange(event) {
    this.activeFilter = event.currentTarget.dataset.filter || "ALL";
  }

  handleSortUrgent(event) {
    const newSort = event.currentTarget.dataset.sort;
    this.urgentSortBy = newSort;
    this.urgentSortDirection =
      this.urgentSortDirection === "asc" ? "desc" : "asc";
  }

  handleSortPoLines(event) {
    const newSort = event.currentTarget.dataset.sort;
    this.poLinesSortBy = newSort;
    this.poLinesSortDirection =
      this.poLinesSortDirection === "asc" ? "desc" : "asc";
  }

  handleNewPurchaseOrder() {
    const defaultValues = encodeDefaultFieldValues({
      Name: buildAutoName("PO-AUTO")
    });

    this[NavigationMixin.Navigate]({
      type: "standard__objectPage",
      attributes: {
        objectApiName: "Purchase_Order__c",
        actionName: "new"
      },
      state: {
        defaultFieldValues: defaultValues
      }
    });
  }

  handleNewSupplier() {
    this.navigateToObjectAction("Supplier__c", "new");
  }

  handleNewPoLine() {
    const defaultValues = encodeDefaultFieldValues({
      Name: buildAutoName("POL-AUTO")
    });

    this[NavigationMixin.Navigate]({
      type: "standard__objectPage",
      attributes: {
        objectApiName: "PO_Line__c",
        actionName: "new"
      },
      state: {
        defaultFieldValues: defaultValues
      }
    });
  }

  handleOpenPurchaseOrders() {
    this.navigateToObjectAction("Purchase_Order__c", "list");
  }

  handleOpenInventory() {
    this.navigateToObjectAction("Inventory__c", "list");
  }

  handleOpenSuppliers() {
    this.navigateToObjectAction("Supplier__c", "list");
  }

  handleOpenPoLines() {
    this.navigateToObjectAction("PO_Line__c", "list");
  }

  handleViewPo(event) {
    const recordId = event.currentTarget.dataset.id;
    this.navigateToRecord(recordId, "view");
  }

  handleEditPo(event) {
    const recordId = event.currentTarget.dataset.id;
    this.navigateToRecord(recordId, "edit");
  }

  handleAddLineFromPo(event) {
    const purchaseOrderId = event.currentTarget.dataset.id;
    const defaultValues = encodeDefaultFieldValues({
      Purchase_Order__c: purchaseOrderId,
      Name: buildAutoName("POL-AUTO")
    });

    this[NavigationMixin.Navigate]({
      type: "standard__objectPage",
      attributes: {
        objectApiName: "PO_Line__c",
        actionName: "new"
      },
      state: {
        defaultFieldValues: defaultValues
      }
    });
  }

  handleViewInventory(event) {
    const recordId = event.currentTarget.dataset.id;
    this.navigateToRecord(recordId, "view");
  }

  handleViewPoLine(event) {
    const recordId = event.currentTarget.dataset.id;
    this.navigateToRecord(recordId, "view");
  }

  async handleIncrementReceivedQty(event) {
    const poLineId = event.currentTarget.dataset.id;
    const currentQty = Number(event.currentTarget.dataset.current || 0);
    const maxQty = Number(event.currentTarget.dataset.max || 0);

    // Check if we can increment
    if (currentQty >= maxQty) {
      this.actionError = "Received quantity cannot exceed ordered quantity";
      return;
    }

    const newQty = currentQty + 1;
    this.actionError = undefined;

    try {
      await this.updateReceivedQtyAndRefresh(poLineId, newQty);
    } catch (error) {
      this.actionError =
        error?.body?.message ||
        "Unable to update received quantity. " + error.message;
    }
  }

  handleEditPoLine(event) {
    const recordId = event.currentTarget.dataset.id;
    this.navigateToRecord(recordId, "edit");
  }

  async handleMarkLineReceived(event) {
    const recordId = event.currentTarget.dataset.id;
    const orderedQty = Number(event.currentTarget.dataset.ordered || 0);
    this.actionError = undefined;
    try {
      await this.updateReceivedQtyAndRefresh(recordId, orderedQty);
    } catch (error) {
      this.actionError =
        error?.body?.message ||
        "Unable to mark line as received. " + error.message;
    }
  }

  handleOpenReceiveQtyModal(event) {
    this.receiptUpdateError = undefined;
    this.selectedPoLineId = event.currentTarget.dataset.id;
    this.selectedPoLineName = event.currentTarget.dataset.name;
    this.selectedPoLineOrderedQty = Number(
      event.currentTarget.dataset.ordered || 0
    );
    this.receiveQtyInput = Number(event.currentTarget.dataset.received || 0);
    this.isReceiveQtyModalOpen = true;
  }

  handleCloseReceiveQtyModal() {
    this.isReceiveQtyModalOpen = false;
    this.receiptUpdateError = undefined;
  }

  handleReceiveQtyInputChange(event) {
    this.receiveQtyInput = Number(event.detail.value || 0);
  }

  async handleSaveReceiveQty() {
    if (this.receiveQtyInput < 0) {
      this.receiptUpdateError = "Received quantity must be zero or greater.";
      return;
    }
    if (
      this.selectedPoLineOrderedQty > 0 &&
      this.receiveQtyInput > this.selectedPoLineOrderedQty
    ) {
      this.receiptUpdateError =
        "Received quantity cannot be greater than ordered quantity.";
      return;
    }

    await this.updateReceivedQtyAndRefresh(
      this.selectedPoLineId,
      this.receiveQtyInput
    );
    this.handleCloseReceiveQtyModal();
  }

  async updateReceivedQtyAndRefresh(poLineId, receivedQty) {
    if (!poLineId) {
      return;
    }

    this.isRefreshing = true;
    this.receiptUpdateError = undefined;

    try {
      await updatePoLineReceivedQty({ poLineId, receivedQty });
      await refreshApex(this.wiredDashboardResult);
      this.actionError = undefined;
    } catch (error) {
      const errorMsg =
        error?.body?.message || "Unable to update received quantity.";
      this.receiptUpdateError = errorMsg;
      this.actionError = errorMsg;
      throw error;
    } finally {
      this.isRefreshing = false;
    }
  }

  handleViewLanePo(event) {
    const recordId = event.currentTarget.dataset.id;
    this.navigateToRecord(recordId, "view");
  }

  handleEditLanePo(event) {
    const recordId = event.currentTarget.dataset.id;
    this.navigateToRecord(recordId, "edit");
  }

  async handleTogglePoLines(event) {
    const poId = event.currentTarget.dataset.id;
    if (!poId) {
      return;
    }

    if (this.expandedPoIds.has(poId)) {
      this.expandedPoIds.delete(poId);
    } else {
      this.expandedPoIds.add(poId);
      if (!this.poLineItems[poId]) {
        await this.loadPoLineItems(poId);
      }
    }

    this.expandedPoIds = new Set(this.expandedPoIds);
  }

  async loadPoLineItems(poId) {
    try {
      const result = await getPOLineItems({ purchaseOrderId: poId });
      if (result) {
        this.poLineItems[poId] = result.map((item) => ({
          id: item.Id,
          name: item.Name,
          productName: item.Product__r?.Name || '',
          quantity: item.Quantity__c || 0,
          unitPrice: item.Unit_Price__c || 0,
          totalPrice: item.Line_Total__c || 0,
          receivedQty: item.Received_Qty__c || 0,
          lineStatus: item.Is_Fully_Received__c ? 'Fully Received' : 'Pending'
        }));
        this.poLineItems = { ...this.poLineItems };
      }
    } catch (error) {
      console.error("Error loading PO line items:", error);
    }
  }

  getPoLineItemsForPo(poId) {
    return this.poLineItems[poId] || [];
  }

  isPoExpanded(poId) {
    return this.expandedPoIds.has(poId);
  }

  handleAddPoLineToOrder(event) {
    const poId = event.currentTarget.dataset.id;
    if (!poId) {
      return;
    }

    const defaultFieldValues = encodeDefaultFieldValues({
      Purchase_Order__c: poId
    });
    this.navigateToStandardNewForm("PO_Line__c", defaultFieldValues);
  }

  handlePreviousUrgentPage() {
    if (this.canPreviousUrgentPage) {
      this.urgentPageNumber--;
    }
  }

  handleNextUrgentPage() {
    if (this.canNextUrgentPage) {
      this.urgentPageNumber++;
    }
  }

  handlePreviousReceivingPage() {
    if (this.canPreviousReceivingPage) {
      this.receivingPageNumber--;
    }
  }

  handleNextReceivingPage() {
    if (this.canNextReceivingPage) {
      this.receivingPageNumber++;
    }
  }

  handleSortReceivingWorklist(event) {
    const sortField = event.currentTarget.dataset.sort;
    if (this.receivingSortBy === sortField) {
      this.receivingSortDirection = this.receivingSortDirection === "asc" ? "desc" : "asc";
    } else {
      this.receivingSortBy = sortField;
      this.receivingSortDirection = "asc";
    }
    this.receivingPageNumber = 1;
  }

  navigateToStandardNewForm(objectApiName, defaultFieldValues) {
    this[NavigationMixin.Navigate]({
      type: "standard__objectPage",
      attributes: {
        objectApiName,
        actionName: "new"
      },
      state: {
        nooverride: "1",
        defaultFieldValues: defaultFieldValues
      }
    });
  }

  navigateToObjectAction(objectApiName, actionName) {
    this[NavigationMixin.Navigate]({
      type: "standard__objectPage",
      attributes: {
        objectApiName,
        actionName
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
