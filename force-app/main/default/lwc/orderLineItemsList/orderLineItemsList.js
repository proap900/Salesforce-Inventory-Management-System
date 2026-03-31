import { LightningElement, api, track } from 'lwc';
import getOrderLineItems from '@salesforce/apex/IMSOrderService.getOrderLineItems';
import { NavigationMixin } from 'lightning/navigation';

export default class OrderLineItemsList extends NavigationMixin(LightningElement) {
    @api recordId;
    
    @track lineItems = [];
    @track isLoading = false;
    @track errorMessage = '';

    get hasLineItems() {
        return this.lineItems && this.lineItems.length > 0;
    }

    connectedCallback() {
        this.loadLineItems();
    }

    loadLineItems() {
        if (!this.recordId) {
            this.errorMessage = 'Order ID is not available.';
            return;
        }

        this.isLoading = true;
        this.errorMessage = '';

        getOrderLineItems({ orderId: this.recordId })
            .then(result => {
                this.lineItems = result.map(item => ({
                    ...item,
                    Shipped_Qty__c: item.Shipped_Qty__c || 0,
                    Remaining__c: (item.Quantity__c || 0) - (item.Shipped_Qty__c || 0)
                }));
            })
            .catch(error => {
                this.errorMessage = 'Error loading order line items: ' + 
                    (error.body?.message || error.message);
            })
            .finally(() => {
                this.isLoading = false;
            });
    }

    handleNavigateToLineItem(event) {
        const lineItemId = event.target.dataset.lineId || event.currentTarget.dataset.lineId;
        if (!lineItemId) {
            return;
        }

        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: lineItemId,
                objectApiName: 'Order_Line_Item__c',
                actionName: 'view'
            }
        });
    }

    handleEditLineItem(event) {
        const lineItemId = event.target.dataset.lineId || event.currentTarget.dataset.lineId;
        if (!lineItemId) {
            return;
        }

        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: lineItemId,
                objectApiName: 'Order_Line_Item__c',
                actionName: 'edit'
            }
        });
    }
}