import { LightningElement, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { refreshApex } from '@salesforce/apex';
import { encodeDefaultFieldValues } from 'lightning/pageReferenceUtils';
import getWarehouseStaffDashboard from '@salesforce/apex/IMSUiController.getWarehouseStaffDashboard';
import {
    getRequestStatusTone,
    sortRows,
    getSortableHeaderLabel
} from 'c/imsWarehouseStaffHubUtils';

export default class ImsWarehouseStaffHub extends NavigationMixin(LightningElement) {
    dashboard;
    error;
    wiredResult;
    isLoading = true;
    pendingQueueSortBy = 'requestedDate';
    pendingQueueSortDirection = 'desc';
    recentDecisionsSortBy = 'requestedDate';
    recentDecisionsSortDirection = 'desc';

    @wire(getWarehouseStaffDashboard, { limitSize: 10 })
    wiredDashboard(value) {
        this.wiredResult = value;
        const { data, error } = value;

        if (data) {
            this.dashboard = data;
            this.error = undefined;
            this.isLoading = false;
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

    get myDraftRequests() {
        return this.dashboard?.myDraftRequests ?? 0;
    }

    get mySubmittedRequests() {
        return this.dashboard?.mySubmittedRequests ?? 0;
    }

    get myRejectedRequests() {
        return this.dashboard?.myRejectedRequests ?? 0;
    }

    get lowStockItems() {
        return this.dashboard?.lowStockItems ?? 0;
    }

    get inRequests30d() {
        return this.dashboard?.inRequests30d ?? 0;
    }

    get outRequests30d() {
        return this.dashboard?.outRequests30d ?? 0;
    }

    get requestApprovalRatePct() {
        return this.dashboard?.requestApprovalRatePct ?? 0;
    }

    get myPendingQueue() {
        return this.dashboard?.myPendingQueue || [];
    }

    get recentDecisions() {
        return this.dashboard?.recentDecisions || [];
    }

    get criticalInventory() {
        return this.dashboard?.criticalInventory || [];
    }

    get inventoryMonitor() {
        return this.dashboard?.inventoryMonitor || [];
    }

    get hasPendingQueue() {
        return this.myPendingQueue.length > 0;
    }

    get hasRecentDecisions() {
        return this.recentDecisions.length > 0;
    }

    get hasCriticalInventory() {
        return this.criticalInventory.length > 0;
    }

    get hasInventoryMonitor() {
        return this.inventoryMonitor.length > 0;
    }

    get canCreateRequest() {
        return !!this.capabilities.canCreateRequests;
    }

    get canReadRequests() {
        return !!this.capabilities.canReadRequests;
    }

    get canReadInventory() {
        return !!this.capabilities.canReadInventory;
    }

    get canEditInventory() {
        return !!this.capabilities.canEditInventory;
    }

    get sortedPendingQueue() {
        return sortRows(this.myPendingQueue, this.pendingQueueSortBy, this.pendingQueueSortDirection).map(row => ({
            ...row,
            statusClass: getRequestStatusTone(row.status)
        }));
    }

    get sortedRecentDecisions() {
        return sortRows(this.recentDecisions, this.recentDecisionsSortBy, this.recentDecisionsSortDirection).map(row => ({
            ...row,
            statusClass: getRequestStatusTone(row.status)
        }));
    }

    get pendingDraftCount() {
        return this.myPendingQueue.filter(r => getRequestStatusTone(r.status) === 'tone-draft').length;
    }

    get recentApprovedCount() {
        return this.recentDecisions.filter(r => getRequestStatusTone(r.status) === 'tone-approved').length;
    }

    get recentRejectedCount() {
        return this.recentDecisions.filter(r => getRequestStatusTone(r.status) === 'tone-rejected').length;
    }

    get pendingQueueHeaderRequest() {
        return getSortableHeaderLabel('Request', this.pendingQueueSortBy, 'name', this.pendingQueueSortDirection);
    }

    get pendingQueueHeaderStatus() {
        return getSortableHeaderLabel('Status', this.pendingQueueSortBy, 'status', this.pendingQueueSortDirection);
    }

    get recentDecisionsHeaderRequest() {
        return getSortableHeaderLabel('Request', this.recentDecisionsSortBy, 'name', this.recentDecisionsSortDirection);
    }

    get recentDecisionsHeaderStatus() {
        return getSortableHeaderLabel('Status', this.recentDecisionsSortBy, 'status', this.recentDecisionsSortDirection);
    }

    async handleRefresh() {
        if (!this.wiredResult) {
            return;
        }

        this.isLoading = true;
        try {
            await refreshApex(this.wiredResult);
        } finally {
            this.isLoading = false;
        }
    }

    handleSortPendingQueue(event) {
        const newSort = event.currentTarget.dataset.sort;
        this.pendingQueueSortBy = newSort;
        this.pendingQueueSortDirection = this.pendingQueueSortDirection === 'asc' ? 'desc' : 'asc';
    }

    handleSortRecentDecisions(event) {
        const newSort = event.currentTarget.dataset.sort;
        this.recentDecisionsSortBy = newSort;
        this.recentDecisionsSortDirection = this.recentDecisionsSortDirection === 'asc' ? 'desc' : 'asc';
    }

    handleNewInRequest() {
        const defaultFieldValues = encodeDefaultFieldValues({
            Type__c: 'In',
            Approval_Status__c: 'Draft'
        });
        this.navigateToNewRequest(defaultFieldValues);
    }

    handleNewOutRequest() {
        const defaultFieldValues = encodeDefaultFieldValues({
            Type__c: 'Out',
            Approval_Status__c: 'Draft'
        });
        this.navigateToNewRequest(defaultFieldValues);
    }

    handleNewTransferRequest() {
        const defaultFieldValues = encodeDefaultFieldValues({
            Type__c: 'Transfer',
            Approval_Status__c: 'Draft'
        });
        this.navigateToNewRequest(defaultFieldValues);
    }

    navigateToNewRequest(defaultFieldValues) {
        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: {
                objectApiName: 'Stock_Transaction_Request__c',
                actionName: 'new'
            },
            state: {
                defaultFieldValues
            }
        });
    }

    handleOpenRequests() {
        this.navigateToObjectList('Stock_Transaction_Request__c');
    }

    handleOpenInventory() {
        this.navigateToObjectList('Inventory__c');
    }

    handleViewRequest(event) {
        this.navigateToRecord(event.currentTarget.dataset.id, 'view');
    }

    handleEditRequest(event) {
        this.navigateToRecord(event.currentTarget.dataset.id, 'edit');
    }

    handleViewInventory(event) {
        this.navigateToRecord(event.currentTarget.dataset.id, 'view');
    }

    handleEditInventory(event) {
        this.navigateToRecord(event.currentTarget.dataset.id, 'edit');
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
}