import { LightningElement, api } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';

const PROCUREMENT_STATUS_TONE_MAP = {
    draft: 'tone-draft',
    submitted: 'tone-pending',
    approved: 'tone-approved',
    received: 'tone-approved',
    closed: 'tone-approved',
    cancelled: 'tone-rejected'
};

export default class ImsManagerProcurementOps extends NavigationMixin(LightningElement) {
    @api requestRows = [];
    @api pipelineRows = [];
    @api canApproveStockRequests;
    @api canCreateStockTransactions;
    @api canReadPurchaseOrders;
    requestSortBy = 'name';
    requestSortDirection = 'asc';
    pipelineSortBy = 'poNumber';
    pipelineSortDirection = 'asc';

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

    get disablePurchaseOrderListAction() {
        return !this.canReadPurchaseOrders;
    }

    get disableNewTransactionAction() {
        return !this.canCreateStockTransactions;
    }

    get sortedRequestRows() {
        return this.sortRows(this.requestRows, this.requestSortBy, this.requestSortDirection);
    }

    get sortedPipelineRows() {
        return this.sortRows(this.pipelineRows, this.pipelineSortBy, this.pipelineSortDirection).map((row) => ({
            ...row,
            statusClass: `status-chip ${this.getStatusToneClass(row.status)}`
        }));
    }

    get requestNameHeader() {
        return this.getHeaderLabel('Request', 'name', this.requestSortBy, this.requestSortDirection);
    }

    get requestInventoryHeader() {
        return this.getHeaderLabel('Inventory', 'inventoryName', this.requestSortBy, this.requestSortDirection);
    }

    get requestQtyHeader() {
        return this.getHeaderLabel('Qty', 'quantity', this.requestSortBy, this.requestSortDirection);
    }

    get requestSourceHeader() {
        return this.getHeaderLabel('Source', 'sourceType', this.requestSortBy, this.requestSortDirection);
    }

    get pipelinePoHeader() {
        return this.getHeaderLabel('PO', 'poNumber', this.pipelineSortBy, this.pipelineSortDirection);
    }

    get pipelineSupplierHeader() {
        return this.getHeaderLabel('Supplier', 'supplierName', this.pipelineSortBy, this.pipelineSortDirection);
    }

    get pipelineStatusHeader() {
        return this.getHeaderLabel('Status', 'status', this.pipelineSortBy, this.pipelineSortDirection);
    }

    get pipelineTotalHeader() {
        return this.getHeaderLabel('Total', 'totalAmount', this.pipelineSortBy, this.pipelineSortDirection);
    }

    get pipelineTotalAmount() {
        return (this.pipelineRows || []).reduce((sum, row) => sum + (Number(row.totalAmount) || 0), 0);
    }

    get pipelinePendingCount() {
        return (this.pipelineRows || []).filter((row) => this.getStatusToneClass(row.status) === 'tone-pending').length;
    }

    get pipelineApprovedCount() {
        return (this.pipelineRows || []).filter((row) => this.getStatusToneClass(row.status) === 'tone-approved').length;
    }

    get pipelineDraftCount() {
        return (this.pipelineRows || []).filter((row) => this.getStatusToneClass(row.status) === 'tone-draft').length;
    }

    get pipelineRejectedCount() {
        return (this.pipelineRows || []).filter((row) => this.getStatusToneClass(row.status) === 'tone-rejected').length;
    }

    get pipelineOtherCount() {
        return (this.pipelineRows || []).filter((row) => this.getStatusToneClass(row.status) === 'tone-neutral').length;
    }

    handleSortRequest(event) {
        const field = event.currentTarget.dataset.field;
        this.requestSortDirection = this.requestSortBy === field && this.requestSortDirection === 'asc' ? 'desc' : 'asc';
        this.requestSortBy = field;
    }

    handleSortPipeline(event) {
        const field = event.currentTarget.dataset.field;
        this.pipelineSortDirection = this.pipelineSortBy === field && this.pipelineSortDirection === 'asc' ? 'desc' : 'asc';
        this.pipelineSortBy = field;
    }

    handleOpenRequests() {
        this.navigateToObjectList('Stock_Transaction_Request__c');
    }

    handleNewTransaction() {
        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: {
                objectApiName: 'Stock_Transaction__c',
                actionName: 'new'
            }
        });
    }

    handleOpenPurchaseOrders() {
        this.navigateToObjectList('Purchase_Order__c');
    }

    handleViewRequest(event) {
        this.navigateToRecord(event.currentTarget.dataset.id, 'view');
    }

    handleApproveRequest(event) {
        this.navigateToRecord(event.currentTarget.dataset.id, 'edit');
    }

    handleViewPo(event) {
        this.navigateToRecord(event.currentTarget.dataset.id, 'view');
    }

    navigateToObjectList(objectApiName) {
        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: {
                objectApiName,
                actionName: 'list'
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

    sortRows(rows, sortBy, sortDirection) {
        const list = [...(rows || [])];
        const multiplier = sortDirection === 'desc' ? -1 : 1;
        list.sort((a, b) => {
            const aVal = a?.[sortBy];
            const bVal = b?.[sortBy];

            if (typeof aVal === 'number' || typeof bVal === 'number') {
                return ((Number(aVal) || 0) - (Number(bVal) || 0)) * multiplier;
            }

            return String(aVal || '').localeCompare(String(bVal || ''), undefined, { sensitivity: 'base' }) * multiplier;
        });
        return list;
    }

    getHeaderLabel(baseLabel, field, activeField, direction) {
        if (field !== activeField) {
            return `${baseLabel} ↕`;
        }
        return `${baseLabel} ${direction === 'asc' ? '▲' : '▼'}`;
    }

    getStatusToneClass(statusValue) {
        const status = String(statusValue || '').toLowerCase().replace(/[^a-z]/g, '');
        return PROCUREMENT_STATUS_TONE_MAP[status] || 'tone-neutral';
    }
}
