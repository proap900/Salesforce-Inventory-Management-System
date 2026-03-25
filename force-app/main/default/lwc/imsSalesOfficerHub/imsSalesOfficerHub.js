import { LightningElement, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { refreshApex } from '@salesforce/apex';
import { encodeDefaultFieldValues } from 'lightning/pageReferenceUtils';
import getSalesOfficerDashboard from '@salesforce/apex/IMSUiController.getSalesOfficerDashboard';

const ORDER_STATUS_TONE_MAP = {
    draft: 'tone-draft',
    confirmed: 'tone-pending',
    fulfilled: 'tone-approved',
    partiallyfulfilled: 'tone-pending',
    cancelled: 'tone-rejected'
};

const INVOICE_STATUS_TONE_MAP = {
    draft: 'tone-draft',
    submitted: 'tone-pending',
    approved: 'tone-pending',
    paid: 'tone-approved',
    overdue: 'tone-rejected',
    cancelled: 'tone-rejected'
};

const STOCK_STATUS_TONE_MAP = {
    critical: 'tone-rejected',
    low: 'tone-pending',
    warning: 'tone-pending',
    healthy: 'tone-approved',
    available: 'tone-approved',
    outofstock: 'tone-rejected'
};

export default class ImsSalesOfficerHub extends NavigationMixin(LightningElement) {
    dashboard;
    error;
    wiredResult;
    isLoading = true;
    orderSortBy = 'orderDate';
    orderSortDirection = 'desc';
    invoiceSortBy = 'dueDate';
    invoiceSortDirection = 'asc';
    lastRefreshedAt;

    @wire(getSalesOfficerDashboard, { limitSize: 10 })
    wiredDashboard(value) {
        this.wiredResult = value;
        const { data, error } = value;

        if (data) {
            this.dashboard = data;
            this.error = undefined;
            this.isLoading = false;
            this.lastRefreshedAt = new Date();
        } else if (error) {
            this.dashboard = undefined;
            this.error = error;
            this.isLoading = false;
        }
    }

    get capabilities() {
        return this.dashboard?.capabilities || {};
    }

    get hasData() {
        return !!this.dashboard;
    }

    get openOrders() {
        return this.dashboard?.openOrders ?? 0;
    }

    get partiallyFulfilledOrders() {
        return this.dashboard?.partiallyFulfilledOrders ?? 0;
    }

    get draftInvoices() {
        return this.dashboard?.draftInvoices ?? 0;
    }

    get overdueInvoices() {
        return this.dashboard?.overdueInvoices ?? 0;
    }

    get lowStockRiskItems() {
        return this.dashboard?.lowStockRiskItems ?? 0;
    }

    get salesValue30d() {
        return this.dashboard?.salesValue30d ?? 0;
    }

    get invoicedValue30d() {
        return this.dashboard?.invoicedValue30d ?? 0;
    }

    get pipelineAmount() {
        return this.dashboard?.pipelineAmount ?? 0;
    }

    get openDemandQty() {
        return this.dashboard?.openDemandQty ?? 0;
    }

    get availableStockQty() {
        return this.dashboard?.availableStockQty ?? 0;
    }

    get fulfillmentRatePct() {
        return this.dashboard?.fulfillmentRatePct ?? 0;
    }

    get invoiceCollectionPct() {
        return this.dashboard?.invoiceCollectionPct ?? 0;
    }

    get orderPipeline() {
        return this.dashboard?.orderPipeline || [];
    }

    get sortedOrderPipeline() {
        return this.sortRows(this.orderPipeline, this.orderSortBy, this.orderSortDirection).map((row) => ({
            ...row,
            statusClass: `status-chip ${this.getStatusToneClass(row.status, ORDER_STATUS_TONE_MAP)}`
        }));
    }

    get invoiceWorklist() {
        return this.dashboard?.invoiceWorklist || [];
    }

    get sortedInvoiceWorklist() {
        return this.sortRows(this.invoiceWorklist, this.invoiceSortBy, this.invoiceSortDirection).map((row) => ({
            ...row,
            statusClass: `status-chip ${this.getStatusToneClass(row.status, INVOICE_STATUS_TONE_MAP)}`
        }));
    }

    get lowStockRisk() {
        return this.dashboard?.lowStockRisk || [];
    }

    get lowStockRiskRows() {
        return this.lowStockRisk.map((row) => ({
            ...row,
            stockStatusClass: `status-chip ${this.getStatusToneClass(row.stockStatus, STOCK_STATUS_TONE_MAP)}`
        }));
    }

    get hasOrderPipeline() {
        return this.orderPipeline.length > 0;
    }

    get hasInvoiceWorklist() {
        return this.invoiceWorklist.length > 0;
    }

    get hasLowStockRisk() {
        return this.lowStockRisk.length > 0;
    }

    get lastRefreshedLabel() {
        if (!this.lastRefreshedAt) {
            return 'Not synced yet';
        }
        return this.lastRefreshedAt.toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' });
    }

    get orderTotalAmount() {
        return this.orderPipeline.reduce((sum, row) => sum + (Number(row.totalAmount) || 0), 0);
    }

    get invoiceTotalAmount() {
        return this.invoiceWorklist.reduce((sum, row) => sum + (Number(row.total) || 0), 0);
    }

    get invoiceOverdueWorklistCount() {
        return this.invoiceWorklist.filter((row) => this.getStatusToneClass(row.status, INVOICE_STATUS_TONE_MAP) === 'tone-rejected').length;
    }

    get orderHeaderOrder() {
        return this.getHeaderLabel('Order', 'orderNumber', this.orderSortBy, this.orderSortDirection);
    }

    get orderHeaderCustomer() {
        return this.getHeaderLabel('Customer', 'customerName', this.orderSortBy, this.orderSortDirection);
    }

    get orderHeaderStatus() {
        return this.getHeaderLabel('Status', 'status', this.orderSortBy, this.orderSortDirection);
    }

    get orderHeaderDate() {
        return this.getHeaderLabel('Date', 'orderDate', this.orderSortBy, this.orderSortDirection);
    }

    get orderHeaderTotal() {
        return this.getHeaderLabel('Total', 'totalAmount', this.orderSortBy, this.orderSortDirection);
    }

    get invoiceHeaderNumber() {
        return this.getHeaderLabel('Invoice', 'invoiceNumber', this.invoiceSortBy, this.invoiceSortDirection);
    }

    get invoiceHeaderStatus() {
        return this.getHeaderLabel('Status', 'status', this.invoiceSortBy, this.invoiceSortDirection);
    }

    get invoiceHeaderDueDate() {
        return this.getHeaderLabel('Due Date', 'dueDate', this.invoiceSortBy, this.invoiceSortDirection);
    }

    get invoiceHeaderTotal() {
        return this.getHeaderLabel('Total', 'total', this.invoiceSortBy, this.invoiceSortDirection);
    }

    get invoiceHeaderOrder() {
        return this.getHeaderLabel('Order', 'orderNumber', this.invoiceSortBy, this.invoiceSortDirection);
    }

    get canCreateOrders() {
        return !!this.capabilities.canCreateOrders;
    }

    get canCreateInvoices() {
        return !!this.capabilities.canCreateInvoices;
    }

    get canReadOrders() {
        return !!this.capabilities.canReadOrders;
    }

    get canReadInvoices() {
        return !!this.capabilities.canReadInvoices;
    }

    get canReadInventory() {
        return !!this.capabilities.canReadInventory;
    }

    get canCreateOrderLines() {
        return !!this.capabilities.canCreateOrderLines;
    }

    get canReadOrderLines() {
        return !!this.capabilities.canReadOrderLines;
    }

    async handleRefresh() {
        if (!this.wiredResult) {
            return;
        }

        this.isLoading = true;
        try {
            await refreshApex(this.wiredResult);
            this.lastRefreshedAt = new Date();
        } finally {
            this.isLoading = false;
        }
    }

    handleSortOrders(event) {
        const field = event.currentTarget.dataset.field;
        this.orderSortDirection = this.orderSortBy === field && this.orderSortDirection === 'asc' ? 'desc' : 'asc';
        this.orderSortBy = field;
    }

    handleSortInvoices(event) {
        const field = event.currentTarget.dataset.field;
        this.invoiceSortDirection = this.invoiceSortBy === field && this.invoiceSortDirection === 'asc' ? 'desc' : 'asc';
        this.invoiceSortBy = field;
    }

    handleNewOrder() {
        const defaultFieldValues = encodeDefaultFieldValues({
            Status__c: 'Draft'
        });
        this.navigateToStandardNewForm('Order__c', defaultFieldValues);
    }

    handleNewInvoice() {
        this.navigateToStandardNewForm('Invoice__c');
    }

    handleNewOrderLineItem() {
        this.navigateToStandardNewForm('Order_Line_Item__c');
    }

    handleOpenOrders() {
        this.navigateToObjectAction('Order__c', 'list');
    }

    handleOpenInvoices() {
        this.navigateToObjectAction('Invoice__c', 'list');
    }

    handleOpenInventory() {
        this.navigateToObjectAction('Inventory__c', 'list');
    }

    handleOpenOrderLineItems() {
        this.navigateToObjectAction('Order_Line_Item__c', 'list');
    }

    handleViewOrder(event) {
        this.navigateToRecord(event.currentTarget.dataset.id, 'view');
    }

    handleEditOrder(event) {
        this.navigateToRecord(event.currentTarget.dataset.id, 'edit');
    }

    handleViewInvoice(event) {
        this.navigateToRecord(event.currentTarget.dataset.id, 'view');
    }

    handleEditInvoice(event) {
        this.navigateToRecord(event.currentTarget.dataset.id, 'edit');
    }

    handleViewInventory(event) {
        this.navigateToRecord(event.currentTarget.dataset.id, 'view');
    }

    navigateToObjectAction(objectApiName, actionName, state = undefined) {
        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: {
                objectApiName,
                actionName
            },
            state
        });
    }

    navigateToStandardNewForm(objectApiName, defaultFieldValues) {
        let url = `/lightning/o/${objectApiName}/new?nooverride=1&useRecordTypeCheck=1`;
        if (defaultFieldValues) {
            url += `&defaultFieldValues=${defaultFieldValues}`;
        }

        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: {
                url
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

            const aDate = Date.parse(aVal);
            const bDate = Date.parse(bVal);
            if (!Number.isNaN(aDate) && !Number.isNaN(bDate)) {
                return (aDate - bDate) * multiplier;
            }

            if (typeof aVal === 'number' || typeof bVal === 'number') {
                return ((Number(aVal) || 0) - (Number(bVal) || 0)) * multiplier;
            }

            return String(aVal || '').localeCompare(String(bVal || ''), undefined, { sensitivity: 'base' }) * multiplier;
        });
        return list;
    }

    getHeaderLabel(baseLabel, field, activeField, direction) {
        if (field !== activeField) {
            return `${baseLabel}`;
        }
        return `${baseLabel} (${direction === 'asc' ? 'asc' : 'desc'})`;
    }

    getStatusToneClass(statusValue, toneMap) {
        const normalizedStatus = String(statusValue || '').toLowerCase().replace(/[^a-z]/g, '');
        return toneMap[normalizedStatus] || 'tone-neutral';
    }
}
