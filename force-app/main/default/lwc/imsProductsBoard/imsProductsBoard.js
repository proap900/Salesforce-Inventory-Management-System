import { LightningElement, wire, track } from 'lwc';
import getProducts from '@salesforce/apex/IMSUiController.getProducts';
import { NavigationMixin } from 'lightning/navigation';
import { deleteRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import { enrichProducts, filterProducts, getFilterButtonClass } from 'c/imsProductsBoardUtils';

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
            this.products = enrichProducts(data);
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
        return getFilterButtonClass(this.activeFilter, 'all');
    }

    get activeButtonClass() {
        return getFilterButtonClass(this.activeFilter, 'active');
    }

    get inactiveButtonClass() {
        return getFilterButtonClass(this.activeFilter, 'inactive');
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
        this.visibleProducts = filterProducts(this.products, this.searchTerm, this.activeFilter);
    }
}