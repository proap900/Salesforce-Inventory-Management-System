import { LightningElement, api } from 'lwc';

export default class ManagerDashboardAlerts extends LightningElement {
  @api alerts = [];
  @api lowStockItems = [];

  get hasAlerts() {
    return this.alerts.length > 0;
  }

  get hasLowStockItems() {
    return this.lowStockItems.length > 0;
  }

  get lowStockColumns() {
    return [
      {
        label: 'Inventory',
        fieldName: 'recordUrl',
        type: 'url',
        typeAttributes: {
          label: { fieldName: 'inventoryLabel' },
          target: '_self'
        }
      },
      { label: 'Product', fieldName: 'productName', type: 'text' },
      { label: 'Warehouse', fieldName: 'warehouseName', type: 'text' },
      { label: 'Qty', fieldName: 'quantity', type: 'number' },
      { label: 'Available', fieldName: 'availableQty', type: 'number' },
      { label: 'Reorder', fieldName: 'reorderLevel', type: 'number' },
      { label: 'Status', fieldName: 'stockStatus', type: 'text' }
    ];
  }
}
