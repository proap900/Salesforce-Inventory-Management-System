import { LightningElement, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import getProcurementDashboard from '@salesforce/apex/IMSUiController.getProcurementDashboard';
import updatePoLineReceivedQty from '@salesforce/apex/IMSUiController.updatePoLineReceivedQty';
import { refreshApex } from '@salesforce/apex';
import { encodeDefaultFieldValues } from 'lightning/pageReferenceUtils';

const STATUS_CLASS_BY_VALUE = {
    approved: 'status status-approved',
    submitted: 'status status-submitted',
    draft: 'status status-draft'
};

const LANE_CLASS_BY_KEY = {
    draft: 'lane lane-draft',
    submitted: 'lane lane-submitted',
    approved: 'lane lane-approved',
    received: 'lane lane-received'
};

const PO_STATUS_TONE_MAP = {
    'draft': 'tone-draft',
    'submitted': 'tone-pending',
    'approved': 'tone-approved',
    'received': 'tone-approved',
    'closed': 'tone-approved',
    'cancelled': 'tone-rejected'
};

export default class ImsProcurementHub extends NavigationMixin(LightningElement) {
    dashboard;
    error;
    wiredDashboardResult;
    isInitialLoad = true;
    isRefreshing = false;
    lastRefreshedAt;
    activeFilter = 'ALL';
    urgentSortBy = 'expectedDate';
    urgentSortDirection = 'asc';
    poLinesSortBy = 'createdDate';
    poLinesSortDirection = 'desc';
    isReceiveQtyModalOpen = false;
    selectedPoLineId;
    selectedPoLineName;
    selectedPoLineOrderedQty = 0;
    receiveQtyInput = 0;
    receiptUpdateError;
    actionError;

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
                    statusClass: this.getStatusClassFromMap(row.status),
                    isOverdue: this.isOverdue(row.expectedDate, row.status),
                    rowClass: this.getPoRowClass(row.expectedDate, row.status)
                })),
                statusLanes: (data.statusLanes || []).map((lane) => ({
                    ...lane,
                    laneClass: this.getLaneClassFromMap(lane.key),
                    records: (lane.records || []).map((row) => ({
                        ...row,
                        statusClass: this.getStatusClassFromMap(row.status),
                        isOverdue: this.isOverdue(row.expectedDate, row.status),
                        laneCardClass: this.getLaneCardClass(row.expectedDate, row.status)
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

    getStatusToneClass(status) {
        if (!status) return 'tone-neutral';
        const normalized = status.toLowerCase().trim();
        return PO_STATUS_TONE_MAP[normalized] || 'tone-neutral';
    }

    sortRows(rows, sortBy, sortDirection) {
        if (!rows || rows.length === 0) return rows;
        const sorted = [...rows].sort((a, b) => {
            let aVal = a[sortBy];
            let bVal = b[sortBy];

            if (typeof aVal === 'string') {
                aVal = aVal.toLowerCase();
                bVal = bVal.toLowerCase();
                return sortDirection === 'asc' 
                    ? aVal.localeCompare(bVal)
                    : bVal.localeCompare(aVal);
            }

            if (typeof aVal === 'number') {
                return sortDirection === 'asc' ? aVal - bVal : bVal - aVal;
            }

            return 0;
        });
        return sorted;
    }

    get sortedUrgentPurchaseOrders() {
        return this.sortRows(this.urgentPurchaseOrders, this.urgentSortBy, this.urgentSortDirection).map(row => ({
            ...row,
            statusToneClass: this.getStatusToneClass(row.status)
        }));
    }

    get sortedPoLines() {
        return this.sortRows(this.recentPoLines, this.poLinesSortBy, this.poLinesSortDirection).map(row => ({
            ...row,
            statusToneClass: this.getStatusToneClass(row.status)
        }));
    }

    get receivingWorklist() {
        return this.sortedPoLines.map((line) => {
            const orderedQty = line.quantity || 0;
            const receivedQty = line.receivedQty || 0;
            const remainingQty = Math.max(orderedQty - receivedQty, 0);
            const isFullyReceived = remainingQty === 0 && orderedQty > 0;
            return {
                ...line,
                orderedQty,
                receivedQty,
                remainingQty,
                isFullyReceived,
                receiveStatusClass: isFullyReceived ? 'tone-approved' : 'tone-pending',
                markReceivedButtonClass: isFullyReceived ? 'btn-received' : ''
            };
        });
    }

    get hasReceivingWorklist() {
        return this.receivingWorklist.length > 0;
    }

    get urgentDraftCount() {
        return this.urgentPurchaseOrders.filter(r => this.getStatusToneClass(r.status) === 'tone-draft').length;
    }

    get urgentPendingCount() {
        return this.urgentPurchaseOrders.filter(r => this.getStatusToneClass(r.status) === 'tone-pending').length;
    }

    get urgentApprovedCount() {
        return this.urgentPurchaseOrders.filter(r => this.getStatusToneClass(r.status) === 'tone-approved').length;
    }

    get urgentTotalAmount() {
        return this.urgentPurchaseOrders.reduce((sum, r) => sum + (r.totalAmount || 0), 0);
    }

    get urgentHeaderPo() {
        const dir = this.urgentSortBy === 'poNumber'
            ? (this.urgentSortDirection === 'asc' ? ' ▲' : ' ▼')
            : ' ↕';
        return `PO${dir}`;
    }

    get urgentHeaderStatus() {
        const dir = this.urgentSortBy === 'status'
            ? (this.urgentSortDirection === 'asc' ? ' ▲' : ' ▼')
            : ' ↕';
        return `Status${dir}`;
    }

    get poLinesHeaderName() {
        const dir = this.poLinesSortBy === 'name'
            ? (this.poLinesSortDirection === 'asc' ? ' ▲' : ' ▼')
            : ' ↕';
        return `Line Item${dir}`;
    }

    get poLinesHeaderStatus() {
        const dir = this.poLinesSortBy === 'status'
            ? (this.poLinesSortDirection === 'asc' ? ' ▲' : ' ▼')
            : ' ↕';
        return `Status${dir}`;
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
        return rows.filter((row) => this.matchesFilter(row));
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
            const filteredRecords = (lane.records || []).filter((row) => this.matchesFilter(row));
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
        return this.activeFilter === 'ALL' ? 'filter-chip active' : 'filter-chip';
    }

    get overdueFilterClass() {
        return this.activeFilter === 'OVERDUE' ? 'filter-chip active' : 'filter-chip';
    }

    get submittedFilterClass() {
        return this.activeFilter === 'SUBMITTED' ? 'filter-chip active' : 'filter-chip';
    }

    get approvedFilterClass() {
        return this.activeFilter === 'APPROVED' ? 'filter-chip active' : 'filter-chip';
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
        return this.canCreateSupplier || this.canReadPurchaseOrders || this.canCreatePoLine;
    }

    get hasUrgentPurchaseOrders() {
        return this.urgentPurchaseOrders.length > 0;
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
        if (!this.lastRefreshedAt) {
            return 'Not refreshed yet';
        }

        return new Intl.DateTimeFormat(undefined, {
            year: 'numeric',
            month: 'short',
            day: '2-digit',
            hour: '2-digit',
            minute: '2-digit'
        }).format(this.lastRefreshedAt);
    }

    get urgentEmptyMessage() {
        return this.canReadPurchaseOrders
            ? 'No open purchase orders found.'
            : 'Purchase order list is hidden due to access permissions.';
    }

    get criticalInventoryEmptyMessage() {
        return this.canReadInventory
            ? 'No low stock alerts at the moment.'
            : 'Inventory alerts are hidden due to access permissions.';
    }

    get poLinesEmptyMessage() {
        return this.canReadPoLines
            ? 'No purchase order lines found yet.'
            : 'PO lines are hidden due to access permissions.';
    }

    get laneEmptyMessage() {
        return this.canReadPurchaseOrders
            ? 'No records in this stage.'
            : 'Records are hidden due to access permissions.';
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
        this.activeFilter = event.currentTarget.dataset.filter || 'ALL';
    }

    handleSortUrgent(event) {
        const newSort = event.currentTarget.dataset.sort;
        this.urgentSortBy = newSort;
        this.urgentSortDirection = this.urgentSortDirection === 'asc' ? 'desc' : 'asc';
    }

    handleSortPoLines(event) {
        const newSort = event.currentTarget.dataset.sort;
        this.poLinesSortBy = newSort;
        this.poLinesSortDirection = this.poLinesSortDirection === 'asc' ? 'desc' : 'asc';
    }

    handleNewPurchaseOrder() {
        const defaultValues = encodeDefaultFieldValues({
            Name: this.buildAutoName('PO-AUTO')
        });

        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: {
                objectApiName: 'Purchase_Order__c',
                actionName: 'new'
            },
            state: {
                defaultFieldValues: defaultValues
            }
        });
    }

    handleNewSupplier() {
        this.navigateToObjectAction('Supplier__c', 'new');
    }

    handleNewPoLine() {
        const defaultValues = encodeDefaultFieldValues({
            Name: this.buildAutoName('POL-AUTO')
        });

        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: {
                objectApiName: 'PO_Line__c',
                actionName: 'new'
            },
            state: {
                defaultFieldValues: defaultValues
            }
        });
    }

    handleOpenPurchaseOrders() {
        this.navigateToObjectAction('Purchase_Order__c', 'list');
    }

    handleOpenInventory() {
        this.navigateToObjectAction('Inventory__c', 'list');
    }

    handleOpenSuppliers() {
        this.navigateToObjectAction('Supplier__c', 'list');
    }

    handleOpenPoLines() {
        this.navigateToObjectAction('PO_Line__c', 'list');
    }

    handleViewPo(event) {
        const recordId = event.currentTarget.dataset.id;
        this.navigateToRecord(recordId, 'view');
    }

    handleEditPo(event) {
        const recordId = event.currentTarget.dataset.id;
        this.navigateToRecord(recordId, 'edit');
    }

    handleAddLineFromPo(event) {
        const purchaseOrderId = event.currentTarget.dataset.id;
        const defaultValues = encodeDefaultFieldValues({
            Purchase_Order__c: purchaseOrderId,
            Name: this.buildAutoName('POL-AUTO')
        });

        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: {
                objectApiName: 'PO_Line__c',
                actionName: 'new'
            },
            state: {
                defaultFieldValues: defaultValues
            }
        });
    }

    buildAutoName(prefix) {
        return `${prefix}-${Date.now()}`;
    }

    handleViewInventory(event) {
        const recordId = event.currentTarget.dataset.id;
        this.navigateToRecord(recordId, 'view');
    }

    handleViewPoLine(event) {
        const recordId = event.currentTarget.dataset.id;
        this.navigateToRecord(recordId, 'view');
    }

    handleEditPoLine(event) {
        const recordId = event.currentTarget.dataset.id;
        this.navigateToRecord(recordId, 'edit');
    }

    async handleMarkLineReceived(event) {
        const recordId = event.currentTarget.dataset.id;
        const orderedQty = Number(event.currentTarget.dataset.ordered || 0);
        this.actionError = undefined;
        try {
            await this.updateReceivedQtyAndRefresh(recordId, orderedQty);
        } catch (error) {
            this.actionError = error?.body?.message || 'Unable to mark line as received. ' + error.message;
        }
    }

    handleOpenReceiveQtyModal(event) {
        this.receiptUpdateError = undefined;
        this.selectedPoLineId = event.currentTarget.dataset.id;
        this.selectedPoLineName = event.currentTarget.dataset.name;
        this.selectedPoLineOrderedQty = Number(event.currentTarget.dataset.ordered || 0);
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
            this.receiptUpdateError = 'Received quantity must be zero or greater.';
            return;
        }
        if (this.selectedPoLineOrderedQty > 0 && this.receiveQtyInput > this.selectedPoLineOrderedQty) {
            this.receiptUpdateError = 'Received quantity cannot be greater than ordered quantity.';
            return;
        }

        await this.updateReceivedQtyAndRefresh(this.selectedPoLineId, this.receiveQtyInput);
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
            const errorMsg = error?.body?.message || 'Unable to update received quantity.';
            this.receiptUpdateError = errorMsg;
            this.actionError = errorMsg;
            throw error;
        } finally {
            this.isRefreshing = false;
        }
    }

    handleViewLanePo(event) {
        const recordId = event.currentTarget.dataset.id;
        this.navigateToRecord(recordId, 'view');
    }

    handleEditLanePo(event) {
        const recordId = event.currentTarget.dataset.id;
        this.navigateToRecord(recordId, 'edit');
    }

    navigateToObjectAction(objectApiName, actionName) {
        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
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
            type: 'standard__recordPage',
            attributes: {
                recordId,
                actionName
            }
        });
    }

    getStatusClassFromMap(status) {
        const value = (status || '').toLowerCase();
        return STATUS_CLASS_BY_VALUE[value] || 'status';
    }

    getLaneClassFromMap(key) {
        const value = (key || '').toLowerCase();
        return LANE_CLASS_BY_KEY[value] || 'lane';
    }

    getLaneCardClass(expectedDate, status) {
        return this.isOverdue(expectedDate, status) ? 'lane-card overdue-card' : 'lane-card';
    }

    getPoRowClass(expectedDate, status) {
        return this.isOverdue(expectedDate, status) ? 'overdue-row' : '';
    }

    isOverdue(expectedDate, status) {
        if (!expectedDate) {
            return false;
        }

        const normalizedStatus = (status || '').toLowerCase();
        if (normalizedStatus === 'received' || normalizedStatus === 'closed' || normalizedStatus === 'cancelled') {
            return false;
        }

        const dueDate = new Date(expectedDate);
        dueDate.setHours(0, 0, 0, 0);

        const today = new Date();
        today.setHours(0, 0, 0, 0);

        return dueDate < today;
    }

    matchesFilter(po) {
        if (!po) {
            return false;
        }

        if (this.activeFilter === 'OVERDUE') {
            return !!po.isOverdue;
        }

        const status = (po.status || '').toLowerCase();
        if (this.activeFilter === 'SUBMITTED') {
            return status === 'submitted';
        }
        if (this.activeFilter === 'APPROVED') {
            return status === 'approved';
        }

        return true;
    }
}
