import { LightningElement, api, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import getOrderProducts from '@salesforce/apex/ProductGridController.getOrderProducts';

export default class ProductGrid extends NavigationMixin(LightningElement) {
  @api recordId;
  @api objectApiName;

  isLoading = true;
  error = null;
  products = [];
  hasProducts = false;

  @wire(getOrderProducts, {
    recordId: '$recordId',
    objectApiName: '$objectApiName'
  })
  wiredProducts({ error, data }) {
    if (data) {
      this.products = data.map(product => ({
        ...product,
        formattedPrice: this.formatCurrency(product.price),
        formattedCost: this.formatCurrency(product.costPrice)
      }));
      this.hasProducts = data.length > 0;
      this.error = null;
      this.isLoading = false;
    } else if (error) {
      console.error('Error loading products:', error);
      this.error = 'Failed to load products';
      this.isLoading = false;
    }
  }

  formatCurrency(value) {
    if (!value) {
      return 'N/A';
    }
    return new Intl.NumberFormat('en-US', {
      style: 'currency',
      currency: 'USD'
    }).format(value);
  }

  get productCount() {
    return this.products.length;
  }

  get quantityLabel() {
    if (this.objectApiName === 'Purchase_Order__c') {
      return 'Ordered';
    } else if (this.objectApiName === 'Warehouse__c') {
      return 'Available';
    }
    return 'Qty';
  }

  navigateToProduct(event) {
    const productId = event.currentTarget.dataset.productId;
    this[NavigationMixin.Navigate]({
      type: 'standard__recordPage',
      attributes: {
        recordId: productId,
        objectApiName: 'Product__c',
        actionName: 'view'
      }
    });
  }

  get formattedPrice() {
    const firstProduct = this.products[0];
    return firstProduct ? firstProduct.formattedPrice : 'N/A';
  }

  get formattedCost() {
    const firstProduct = this.products[0];
    return firstProduct ? firstProduct.formattedCost : 'N/A';
  }
}
