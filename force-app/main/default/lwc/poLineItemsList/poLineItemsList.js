import { LightningElement, api, track } from 'lwc';
import getPOLineItems from '@salesforce/apex/IMSProcurementService.getPOLineItems';
import { NavigationMixin } from 'lightning/navigation';

export default class PoLineItemsList extends NavigationMixin(LightningElement) {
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
            this.errorMessage = 'Purchase Order ID is not available.';
            return;
        }

        this.isLoading = true;
        this.errorMessage = '';

        getPOLineItems({ purchaseOrderId: this.recordId })
            .then(result => {
                this.lineItems = result.map(item => ({
                    ...item,
                    Received_Qty__c: item.Received_Qty__c || 0,
                    Remaining__c: (item.Quantity__c || 0) - (item.Received_Qty__c || 0)
                }));
            })
            .catch(error => {
                this.errorMessage = 'Error loading PO line items: ' + 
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
                objectApiName: 'PO_Line__c',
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
                objectApiName: 'PO_Line__c',
                actionName: 'edit'
            }
        });
    }
}