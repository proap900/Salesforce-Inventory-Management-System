import { LightningElement, wire, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { refreshApex } from '@salesforce/apex';
import { encodeDefaultFieldValues } from 'lightning/pageReferenceUtils';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getSalesOfficerDashboard from '@salesforce/apex/IMSUiController.getSalesOfficerDashboard';
import getOrderLineItems from '@salesforce/apex/IMSOrderService.getOrderLineItems';
import updateShippedQuantity from '@salesforce/apex/IMSOrderService.updateShippedQuantity';
import {
    ORDER_STATUS_TONE_MAP,
    INVOICE_STATUS_TONE_MAP,
    STOCK_STATUS_TONE_MAP,
    sortRows,
    getHeaderLabel,
    getStatusToneClass
} from 'c/imsSalesOfficerHubUtils';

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
    @track expandedOrderIds = new Set();
    @track orderLineItems = {}; // Map of orderId -> line items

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

    get revenueRecognitionPct() {
        return this.dashboard?.revenueRecognitionPct ?? 0;
    }

    get avgOrderValue() {
        return this.dashboard?.avgOrderValue ?? 0;
    }

    get avgPaymentDays() {
        return this.dashboard?.avgPaymentDays ?? 0;
    }

    get totalOrders30d() {
        return this.dashboard?.totalOrders30d ?? 0;
    }

    get orderPipeline() {
        return this.dashboard?.orderPipeline || [];
    }

    get sortedOrderPipeline() {
        return sortRows(this.orderPipeline, this.orderSortBy, this.orderSortDirection).map((row) => {
            const lineItems = this.orderLineItems[row.id] || [];
            return {
                ...row,
                statusClass: `status-chip ${getStatusToneClass(row.status, ORDER_STATUS_TONE_MAP)}`,
                expandIconName: this.isOrderExpanded(row.id) ? 'utility:chevrondown' : 'utility:chevronright',
                isExpanded: this.isOrderExpanded(row.id),
                expandedRowKey: `${row.id}_expanded`,
                lineItems,
                lineItemsCount: lineItems.length
            };
        });
    }

    get invoiceWorklist() {
        return this.dashboard?.invoiceWorklist || [];
    }

    get sortedInvoiceWorklist() {
        return sortRows(this.invoiceWorklist, this.invoiceSortBy, this.invoiceSortDirection).map((row) => ({
            ...row,
            statusClass: `status-chip ${getStatusToneClass(row.status, INVOICE_STATUS_TONE_MAP)}`
        }));
    }

    get lowStockRisk() {
        return this.dashboard?.lowStockRisk || [];
    }

    get lowStockRiskRows() {
        return this.lowStockRisk.map((row) => ({
            ...row,
            stockStatusClass: `status-chip ${getStatusToneClass(row.stockStatus, STOCK_STATUS_TONE_MAP)}`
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
        return this.invoiceWorklist.filter((row) => getStatusToneClass(row.status, INVOICE_STATUS_TONE_MAP) === 'tone-rejected').length;
    }

    get orderHeaderOrder() {
        return getHeaderLabel('Order', 'orderNumber', this.orderSortBy, this.orderSortDirection);
    }

    get orderHeaderCustomer() {
        return getHeaderLabel('Customer', 'customerName', this.orderSortBy, this.orderSortDirection);
    }

    get orderHeaderStatus() {
        return getHeaderLabel('Status', 'status', this.orderSortBy, this.orderSortDirection);
    }

    get orderHeaderDate() {
        return getHeaderLabel('Date', 'orderDate', this.orderSortBy, this.orderSortDirection);
    }

    get orderHeaderTotal() {
        return getHeaderLabel('Total', 'totalAmount', this.orderSortBy, this.orderSortDirection);
    }

    get invoiceHeaderNumber() {
        return getHeaderLabel('Invoice', 'invoiceNumber', this.invoiceSortBy, this.invoiceSortDirection);
    }

    get invoiceHeaderStatus() {
        return getHeaderLabel('Status', 'status', this.invoiceSortBy, this.invoiceSortDirection);
    }

    get invoiceHeaderDueDate() {
        return getHeaderLabel('Due Date', 'dueDate', this.invoiceSortBy, this.invoiceSortDirection);
    }

    get invoiceHeaderTotal() {
        return getHeaderLabel('Total', 'total', this.invoiceSortBy, this.invoiceSortDirection);
    }

    get invoiceHeaderOrder() {
        return getHeaderLabel('Order', 'orderNumber', this.invoiceSortBy, this.invoiceSortDirection);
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
            // Collapse all expanded orders
            this.expandedOrderIds = new Set();
            
            // Clear cached line items to force fresh load
            this.orderLineItems = {};
            
            // Reset sorting to defaults
            this.orderSortBy = 'orderDate';
            this.orderSortDirection = 'desc';
            this.invoiceSortBy = 'dueDate';
            this.invoiceSortDirection = 'asc';
            
            // Refresh main dashboard data
            await refreshApex(this.wiredResult);
            
            this.lastRefreshedAt = new Date();
            
            // Show success notification
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Dashboard Refreshed',
                    message: 'All data has been updated from the server.',
                    variant: 'success'
                })
            );
        } catch (error) {
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Refresh Failed',
                    message: error?.body?.message || 'Failed to refresh dashboard',
                    variant: 'error'
                })
            );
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

    handleAddOrderLineToOrder(event) {
        const orderId = event.currentTarget.dataset.id;
        if (!orderId) {
            return;
        }

        const defaultFieldValues = encodeDefaultFieldValues({
            Order__c: orderId
        });
        this.navigateToStandardNewForm('Order_Line_Item__c', defaultFieldValues);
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
        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: {
                objectApiName,
                actionName: 'new'
            },
            state: {
                nooverride: '1',
                useRecordTypeCheck: '1',
                defaultFieldValues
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

    async handleToggleOrderLines(event) {
        const orderId = event.currentTarget.dataset.id;
        if (!orderId) {
            return;
        }

        if (this.expandedOrderIds.has(orderId)) {
            this.expandedOrderIds.delete(orderId);
        } else {
            this.expandedOrderIds.add(orderId);
            if (!this.orderLineItems[orderId]) {
                await this.loadOrderLineItems(orderId);
            }
        }

        this.expandedOrderIds = new Set(this.expandedOrderIds);
    }

    async loadOrderLineItems(orderId) {
        try {
            const result = await getOrderLineItems({ orderId });
            if (result) {
                this.orderLineItems[orderId] = result.map(item => ({
                    ...item,
                    Shipped_Qty__c: item.Shipped_Qty__c || 0,
                    Remaining__c: (item.Quantity__c || 0) - (item.Shipped_Qty__c || 0)
                }));
                this.orderLineItems = { ...this.orderLineItems };
            }
        } catch (error) {
            console.error('Error loading order line items:', error);
        }
    }

    getOrderLineItemsForOrder(orderId) {
        return this.orderLineItems[orderId] || [];
    }

    isOrderExpanded(orderId) {
        return this.expandedOrderIds.has(orderId);
    }

    handleEditLineItem(event) {
        const lineItemId = event.currentTarget.dataset.id;
        this.navigateToRecord(lineItemId, 'edit');
    }

    handleViewLineItem(event) {
        const lineItemId = event.currentTarget.dataset.id;
        this.navigateToRecord(lineItemId, 'view');
    }

    handleIncrementShippedQty(event) {
        event.stopPropagation();
        const btn = event.currentTarget;
        const lineItemId = btn.dataset.id;
        const currentQty = Number(btn.dataset.current) || 0;
        const maxQty = Number(btn.dataset.max) || 0;

        // Don't allow incrementing beyond total quantity
        if (currentQty >= maxQty) {
            this.showToast('Info', 'Cannot exceed order quantity', 'info');
            return;
        }

        const newQty = currentQty + 1;
        btn.disabled = true;
        btn.classList.add('processing');

        // Find and update the line item locally first for instant feedback
        const orderId = this.findOrderIdForLineItem(lineItemId);
        const updatedLocally = this.updateLineItemLocally(lineItemId, newQty, orderId);

        // Call Apex to persist the update
        updateShippedQuantity({ lineItemId, newShippedQty: newQty })
            .then((result) => {
                if (result.success) {
                    this.showToast('Success', 'Shipped quantity updated', 'success');
                } else {
                    // Revert local update if Apex failed
                    if (updatedLocally && orderId) {
                        this.updateLineItemLocally(lineItemId, currentQty, orderId);
                    }
                    this.showToast('Error', result.message, 'error');
                }
            })
            .catch((error) => {
                // Revert local update if Apex failed
                if (updatedLocally && orderId) {
                    this.updateLineItemLocally(lineItemId, currentQty, orderId);
                }
                this.showToast('Error', 'Failed to update: ' + (error.body?.message || error.message), 'error');
            })
            .finally(() => {
                btn.disabled = false;
                btn.classList.remove('processing');
            });
    }

    updateLineItemLocally(lineItemId, newShippedQty, orderId) {
        if (!orderId || !this.orderLineItems[orderId]) {
            return false;
        }

        const lineItems = this.orderLineItems[orderId];
        const lineItem = lineItems.find(item => item.Id === lineItemId);

        if (lineItem) {
            // Update the shipped qty and calculated fields
            lineItem.Shipped_Qty__c = newShippedQty;
            lineItem.Remaining__c = (lineItem.Quantity__c || 0) - newShippedQty;
            lineItem.Is_Fulfilled__c = newShippedQty >= (lineItem.Quantity__c || 0);

            // Trigger reactivity by reassigning the array
            this.orderLineItems[orderId] = [...lineItems];
            this.orderLineItems = { ...this.orderLineItems };

            return true;
        }

        return false;
    }

    showToast(title, message, variant) {
        const event = new ShowToastEvent({
            title,
            message,
            variant
        });
        this.dispatchEvent(event);
    }

    findOrderIdForLineItem(lineItemId) {
        for (const orderId in this.orderLineItems) {
            const lineItems = this.orderLineItems[orderId];
            if (lineItems.some(item => item.Id === lineItemId)) {
                return orderId;
            }
        }
        return null;
    }

}