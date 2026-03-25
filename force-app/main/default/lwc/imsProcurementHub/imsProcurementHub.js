import { LightningElement, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import getProcurementDashboard from '@salesforce/apex/IMSUiController.getProcurementDashboard';
import { refreshApex } from '@salesforce/apex';
import { encodeDefaultFieldValues } from 'lightning/pageReferenceUtils';

export default class ImsProcurementHub extends NavigationMixin(LightningElement) {
    dashboard;
    error;
    wiredDashboardResult;

    @wire(getProcurementDashboard, { limitSize: 8 })
    wiredDashboard(value) {
        this.wiredDashboardResult = value;
        const { data, error } = value;

        if (data) {
            this.dashboard = {
                ...data,
                urgentPurchaseOrders: (data.urgentPurchaseOrders || []).map((row) => ({
                    ...row,
                    statusClass: this.getStatusClass(row.status)
                })),
                statusLanes: (data.statusLanes || []).map((lane) => ({
                    ...lane,
                    laneClass: this.getLaneClass(lane.key),
                    records: (lane.records || []).map((row) => ({
                        ...row,
                        statusClass: this.getStatusClass(row.status)
                    }))
                }))
            };
            this.error = undefined;
        } else if (error) {
            this.error = error;
            this.dashboard = undefined;
        }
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
        return this.dashboard?.urgentPurchaseOrders || [];
    }

    get criticalInventory() {
        return this.dashboard?.criticalInventory || [];
    }

    get recentPoLines() {
        return this.dashboard?.recentPoLines || [];
    }

    get statusLanes() {
        return this.dashboard?.statusLanes || [];
    }

    get hasStatusLanes() {
        return this.statusLanes.length > 0;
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

    get canCreateStockRequest() {
        return !!this.capabilities.canCreateStockRequests;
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
        return this.canCreateSupplier || this.canCreateStockRequest || this.canReadPurchaseOrders || this.canCreatePoLine;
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

    async handleRefresh() {
        if (this.wiredDashboardResult) {
            await refreshApex(this.wiredDashboardResult);
        }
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

    handleNewStockRequest() {
        this.navigateToObjectAction('Stock_Transaction_Request__c', 'new');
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

    getStatusClass(status) {
        const value = (status || '').toLowerCase();
        if (value === 'approved') {
            return 'status status-approved';
        }
        if (value === 'submitted') {
            return 'status status-submitted';
        }
        if (value === 'draft') {
            return 'status status-draft';
        }
        return 'status';
    }

    getLaneClass(key) {
        const value = (key || '').toLowerCase();
        if (value === 'draft') {
            return 'lane lane-draft';
        }
        if (value === 'submitted') {
            return 'lane lane-submitted';
        }
        if (value === 'approved') {
            return 'lane lane-approved';
        }
        if (value === 'received') {
            return 'lane lane-received';
        }
        return 'lane';
    }
}
