import { LightningElement, api, wire } from 'lwc';
import { refreshApex } from '@salesforce/apex';
import getDailyStockReport from '@salesforce/apex/IMSUiController.getWarehouseStaffDashboard';

export default class ImsDailyStockReport extends LightningElement {
    @api dashboardData;
    
    isLoading = false;
    sortBy = 'quantity';
    sortDirection = 'asc';
    wiredResult;

    get criticalItems() {
        return this.dashboardData?.criticalInventory || [];
    }

    get inventoryMonitor() {
        return this.dashboardData?.inventoryMonitor || [];
    }

    get hasCriticalItems() {
        return this.criticalItems.length > 0;
    }

    get hasMonitorItems() {
        return this.inventoryMonitor.length > 0;
    }

    get sortedCriticalItems() {
        return this.sortData(this.criticalItems);
    }

    get sortedMonitorItems() {
        return this.sortData(this.inventoryMonitor);
    }

    handleSort(event) {
        const field = event.currentTarget.dataset.field;
        this.sortDirection = this.sortBy === field && this.sortDirection === 'asc' ? 'desc' : 'asc';
        this.sortBy = field;
    }

    sortData(items) {
        if (!items || items.length === 0) return [];
        
        const sorted = [...items].sort((a, b) => {
            let aVal = a[this.sortBy];
            let bVal = b[this.sortBy];
            
            // Handle null/undefined
            if (aVal == null) aVal = '';
            if (bVal == null) bVal = '';
            
            // Numeric comparison
            if (typeof aVal === 'number' && typeof bVal === 'number') {
                return this.sortDirection === 'asc' ? aVal - bVal : bVal - aVal;
            }
            
            // String comparison
            return this.sortDirection === 'asc' 
                ? String(aVal).localeCompare(String(bVal))
                : String(bVal).localeCompare(String(aVal));
        });
        
        return sorted.map((row, index) => ({
            ...row,
            rowKey: `${row.id}-${index}`,
            statusClass: this.getStatusClass(row.stockStatus)
        }));
    }

    getStatusClass(status) {
        const classMap = {
            'Low': 'status-low',
            'Optimal': 'status-optimal',
            'Overstock': 'status-overstock'
        };
        return classMap[status] || 'status-neutral';
    }

    get reportTimestamp() {
        return new Date().toLocaleString();
    }

    get criticalItemsCount() {
        return this.criticalItems?.length || 0;
    }

    get monitorItemsCount() {
        return this.inventoryMonitor?.length || 0;
    }
}