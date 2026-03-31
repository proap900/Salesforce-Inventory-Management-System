import { LightningElement, track } from 'lwc';
import getOpenOrderLineItems from '@salesforce/apex/IMSOrderService.getOpenOrderLineItems';
import updateShippedQuantity from '@salesforce/apex/IMSOrderService.updateShippedQuantity';
import incrementShippedQuantity from '@salesforce/apex/IMSOrderService.incrementShippedQuantity';
import decrementShippedQuantity from '@salesforce/apex/IMSOrderService.decrementShippedQuantity';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class ImsOrderLinesWorklist extends NavigationMixin(LightningElement) {
    @track lineItems = [];
    @track isLoading = false;
    @track showSetQtyModal = false;
    @track editingItem = null;
    @track editingQuantity = 0;

    get openItemsCount() {
        return this.lineItems.length;
    }

    get isDecrementDisabled() {
        return this.editingItem == null || this.editingItem.Shipped_Qty__c == null || this.editingItem.Shipped_Qty__c === 0;
    }

    get isIncrementDisabled() {
        return this.editingItem == null || this.editingItem.Is_Fulfilled__c || (this.editingItem.Shipped_Qty__c >= this.editingItem.Quantity__c);
    }

    connectedCallback() {
        this.loadOrderLineItems();
    }

    loadOrderLineItems() {
        this.isLoading = true;
        getOpenOrderLineItems()
            .then(result => {
                this.lineItems = result.map(item => ({
                    ...item,
                    Shipped_Qty__c: item.Shipped_Qty__c || 0,
                    Remaining__c: (item.Quantity__c || 0) - (item.Shipped_Qty__c || 0)
                }));
            })
            .catch(error => {
                this.showToast('Error', 'Failed to load order line items: ' + error.body?.message, 'error');
            })
            .finally(() => {
                this.isLoading = false;
            });
    }

    getRemainingClass() {
        return 'slds-text-body_small';
    }

    handleIncrement(event) {
        const lineItemId = event.target.dataset.lineId;
        this.isLoading = true;
        incrementShippedQuantity({ lineItemId })
            .then(result => {
                if (result.success) {
                    this.showToast('Success', 'Shipped quantity updated', 'success');
                    this.loadOrderLineItems();
                } else {
                    this.showToast('Error', result.message, 'error');
                }
            })
            .catch(error => {
                this.showToast('Error', 'Failed to update shipped quantity: ' + error.body?.message, 'error');
            })
            .finally(() => {
                this.isLoading = false;
            });
    }

    handleDecrement(event) {
        const lineItemId = event.target.dataset.lineId;
        this.isLoading = true;
        decrementShippedQuantity({ lineItemId })
            .then(result => {
                if (result.success) {
                    this.showToast('Success', 'Shipped quantity updated', 'success');
                    this.loadOrderLineItems();
                } else {
                    this.showToast('Error', result.message, 'error');
                }
            })
            .catch(error => {
                this.showToast('Error', 'Failed to update shipped quantity: ' + error.body?.message, 'error');
            })
            .finally(() => {
                this.isLoading = false;
            });
    }

    handleSetQuantity(event) {
        const lineItemId = event.target.dataset.lineId;
        this.editingItem = this.lineItems.find(item => item.Id === lineItemId);
        this.editingQuantity = this.editingItem?.Shipped_Qty__c || 0;
        this.showSetQtyModal = true;
    }

    handleQtyInputChange(event) {
        this.editingQuantity = parseInt(event.target.value, 10) || 0;
    }

    handleConfirmSetQuantity() {
        if (this.editingItem == null) {
            return;
        }

        this.isLoading = true;
        updateShippedQuantity({ 
            lineItemId: this.editingItem.Id, 
            newShippedQty: this.editingQuantity 
        })
            .then(result => {
                if (result.success) {
                    this.showToast('Success', 'Shipped quantity updated', 'success');
                    this.handleCloseModal();
                    this.loadOrderLineItems();
                } else {
                    this.showToast('Error', result.message, 'error');
                }
            })
            .catch(error => {
                this.showToast('Error', 'Failed to update shipped quantity: ' + error.body?.message, 'error');
            })
            .finally(() => {
                this.isLoading = false;
            });
    }

    handleCloseModal() {
        this.showSetQtyModal = false;
        this.editingItem = null;
        this.editingQuantity = 0;
    }

    handleNavigateToOrder(event) {
        const orderId = event.target.dataset.orderId;
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: orderId,
                objectApiName: 'Order__c',
                actionName: 'view'
            }
        });
    }

    showToast(title, message, variant) {
        const evt = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        });
        this.dispatchEvent(evt);
    }
}