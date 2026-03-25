import { LightningElement, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { refreshApex } from '@salesforce/apex';
import getManagerDashboard from '@salesforce/apex/IMSUiController.getManagerDashboard';

export default class ImsManagerHub extends NavigationMixin(LightningElement) {
    dashboard;
    error;
    isLoading = true;
    wiredResult;
    lastRefreshedAt;

    @wire(getManagerDashboard, { limitSize: 10 })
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

    get hasData() {
        return !!this.dashboard;
    }

    get capabilities() {
        return this.dashboard?.capabilities || {};
    }

    get pendingApprovals() {
        return this.dashboard?.pendingApprovals ?? 0;
    }

    get pendingProcurementApprovals() {
        return this.dashboard?.pendingProcurementApprovals ?? 0;
    }

    get pendingSalesApprovals() {
        return this.dashboard?.pendingSalesApprovals ?? 0;
    }

    get openPurchaseOrders() {
        return this.dashboard?.openPurchaseOrders ?? 0;
    }

    get openSalesOrders() {
        return this.dashboard?.openSalesOrders ?? 0;
    }

    get lowStockItems() {
        return this.dashboard?.lowStockItems ?? 0;
    }

    get purchaseValue30d() {
        return this.dashboard?.purchaseValue30d ?? 0;
    }

    get salesValue30d() {
        return this.dashboard?.salesValue30d ?? 0;
    }

    get supplyOpenQty() {
        return this.dashboard?.supplyOpenQty ?? 0;
    }

    get demandOpenQty() {
        return this.dashboard?.demandOpenQty ?? 0;
    }

    get fulfillmentRatePct() {
        return this.dashboard?.fulfillmentRatePct ?? 0;
    }

    get purchaseVsSalesPct() {
        return this.dashboard?.purchaseVsSalesPct ?? 0;
    }

    get supplyVsDemandPct() {
        return this.dashboard?.supplyVsDemandPct ?? 0;
    }

    get salesOpsRows() {
        return this.dashboard?.salesApprovalQueue || [];
    }

    get procurementOpsRows() {
        return this.dashboard?.procurementApprovalQueue || [];
    }

    get salesPipeline() {
        return this.dashboard?.salesPipeline || [];
    }

    get procurementPipeline() {
        return this.dashboard?.procurementPipeline || [];
    }

    get headerChips() {
        return [
            {
                key: 'approvals',
                label: 'Pending Approvals',
                value: this.pendingApprovals,
                chipClass: 'hero-chip tone-blue'
            },
            {
                key: 'salesOrders',
                label: 'Open Sales Orders',
                value: this.openSalesOrders,
                chipClass: 'hero-chip tone-green'
            },
            {
                key: 'purchaseOrders',
                label: 'Open Purchase Orders',
                value: this.openPurchaseOrders,
                chipClass: 'hero-chip tone-amber'
            },
            {
                key: 'lowStock',
                label: 'Low Stock Items',
                value: this.lowStockItems,
                chipClass: 'hero-chip tone-red'
            }
        ];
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

    handleOpenOrders() {
        this.navigateToObjectList('Order__c');
    }

    handleOpenPurchaseOrders() {
        this.navigateToObjectList('Purchase_Order__c');
    }

    handleOpenInventory() {
        this.navigateToObjectList('Inventory__c');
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
}
