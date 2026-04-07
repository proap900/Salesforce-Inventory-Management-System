import { LightningElement, api } from 'lwc';

export default class ManagerDashboardActivity extends LightningElement {
  @api pendingRequests = [];
  @api recentTransactions = [];

  get hasPendingRequests() {
    return this.pendingRequests.length > 0;
  }

  get hasRecentTransactions() {
    return this.recentTransactions.length > 0;
  }

  get pendingTabLabel() {
    return `Pending Requests (${this.pendingRequests.length})`;
  }

  get transactionTabLabel() {
    return `Recent Transactions (${this.recentTransactions.length})`;
  }

  get pendingColumns() {
    return [
      {
        label: 'Request',
        fieldName: 'recordUrl',
        type: 'url',
        typeAttributes: {
          label: { fieldName: 'requestLabel' },
          target: '_self'
        }
      },
      { label: 'Type', fieldName: 'type', type: 'text' },
      { label: 'Inventory', fieldName: 'inventoryName', type: 'text' },
      { label: 'Qty', fieldName: 'quantity', type: 'number' },
      { label: 'Requested By', fieldName: 'requestedByName', type: 'text' },
      { label: 'Waiting', fieldName: 'waitingLabel', type: 'text' },
      { label: 'Reference', fieldName: 'reference', type: 'text' }
    ];
  }

  get transactionColumns() {
    return [
      {
        label: 'Transaction',
        fieldName: 'recordUrl',
        type: 'url',
        typeAttributes: {
          label: { fieldName: 'transactionLabel' },
          target: '_self'
        }
      },
      { label: 'Type', fieldName: 'type', type: 'text' },
      { label: 'Inventory', fieldName: 'inventoryName', type: 'text' },
      { label: 'Qty', fieldName: 'quantity', type: 'number' },
      { label: 'Performed By', fieldName: 'performedByName', type: 'text' },
      { label: 'Date', fieldName: 'transactionDateLabel', type: 'text' },
      { label: 'Notes', fieldName: 'notes', type: 'text' }
    ];
  }
}
