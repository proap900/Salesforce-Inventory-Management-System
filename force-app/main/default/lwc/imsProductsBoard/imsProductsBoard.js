import { LightningElement, wire, track } from 'lwc';
import getProducts from '@salesforce/apex/IMSUiController.getProducts';
import { NavigationMixin } from 'lightning/navigation';
import { deleteRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';

const PLACEHOLDER_IMAGE =
    'https://images.unsplash.com/photo-1585161710834-f58d6e1f4f6f?auto=format&fit=crop&w=800&q=60';

export default class ImsProductsBoard extends NavigationMixin(LightningElement) {
    @track products = [];
    @track visibleProducts = [];
    searchTerm = '';
    activeFilter = 'all';
    wiredProductsResult;

    @wire(getProducts, { limitSize: 150 })
    wiredProducts({ error, data }) {
        this.wiredProductsResult = { error, data };
        if (data) {
            this.products = data.map((p) => ({
                ...p,
                imageUrl: p.imageUrl || PLACEHOLDER_IMAGE,
                cardClass: `product-card ${p.isActive ? 'is-active' : 'is-inactive'}`,
                statusLabel: p.isActive ? 'Active' : 'Inactive'
            }));
            this.applyFilters();
        } else if (error) {
            // Keep UI resilient; handled by computed getters.
            this.products = [];
            this.visibleProducts = [];
        }
    }

    get productCountLabel() {
        return `${this.visibleProducts.length} products shown`;
    }

    get hasProducts() {
        return this.visibleProducts.length > 0;
    }

    get allButtonClass() {
        return this.activeFilter === 'all' ? 'slds-button slds-button_brand' : 'slds-button slds-button_neutral';
    }

    get activeButtonClass() {
        return this.activeFilter === 'active' ? 'slds-button slds-button_brand' : 'slds-button slds-button_neutral';
    }

    get inactiveButtonClass() {
        return this.activeFilter === 'inactive' ? 'slds-button slds-button_brand' : 'slds-button slds-button_neutral';
    }

    handleSearch(event) {
        this.searchTerm = (event.target.value || '').toLowerCase();
        this.applyFilters();
    }

    showAll() {
        this.activeFilter = 'all';
        this.applyFilters();
    }

    showActive() {
        this.activeFilter = 'active';
        this.applyFilters();
    }

    showInactive() {
        this.activeFilter = 'inactive';
        this.applyFilters();
    }

    handleNewProduct() {
        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: {
                objectApiName: 'Product__c',
                actionName: 'new'
            }
        });
    }

    handleViewProduct(event) {
        this.navigateToProduct(event.currentTarget.dataset.id, 'view');
    }

    handleEditProduct(event) {
        this.navigateToProduct(event.currentTarget.dataset.id, 'edit');
    }

    async handleDeleteProduct(event) {
        const recordId = event.currentTarget.dataset.id;
        if (!recordId) {
            return;
        }
        try {
            await deleteRecord(recordId);
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Product deleted',
                    message: 'The product was deleted successfully.',
                    variant: 'success'
                })
            );
            await refreshApex(this.wiredProductsResult);
        } catch (e) {
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Delete failed',
                    message: e?.body?.message || 'You may not have permission to delete this product.',
                    variant: 'error'
                })
            );
        }
    }

    navigateToProduct(recordId, actionName) {
        if (!recordId) {
            return;
        }
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId,
                objectApiName: 'Product__c',
                actionName
            }
        });
    }

    applyFilters() {
        const search = this.searchTerm;
        this.visibleProducts = this.products.filter((product) => {
            const matchesStatus =
                this.activeFilter === 'all' ||
                (this.activeFilter === 'active' && product.isActive) ||
                (this.activeFilter === 'inactive' && !product.isActive);

            const haystack = [
                product.name,
                product.sku,
                product.category,
                product.unitOfMeasure,
                product.description
            ]
                .filter(Boolean)
                .join(' ')
                .toLowerCase();

            return matchesStatus && haystack.includes(search);
        });
    }
}
