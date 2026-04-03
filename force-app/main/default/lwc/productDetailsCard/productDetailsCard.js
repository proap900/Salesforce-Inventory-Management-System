import { LightningElement, api, wire } from 'lwc';
import getProductDetails from '@salesforce/apex/ProductDetailsCardController.getProductDetails';
import { getRecord } from 'lightning/uiRecordApi';

export default class ProductDetailsCard extends LightningElement {
  @api recordId;
  @api objectApiName;

  isLoading = true;
  error = null;
  hasData = false;

  productDetails = {};

  @wire(getProductDetails, { recordId: '$recordId', objectApiName: '$objectApiName' })
  wiredProductDetails({ error, data }) {
    if (data) {
      this.productDetails = data;
      this.error = null;
      this.hasData = !!this.productDetails.productId;
      this.isLoading = false;
    } else if (error) {
      console.error('Error loading product details:', error);
      this.error = 'Failed to load product details';
      this.isLoading = false;
    }
  }

  get formattedPrice() {
    return this.productDetails.productPrice
      ? new Intl.NumberFormat('en-US', { style: 'currency', currency: 'USD' }).format(
          this.productDetails.productPrice
        )
      : 'N/A';
  }

  get formattedCost() {
    return this.productDetails.productCost
      ? new Intl.NumberFormat('en-US', { style: 'currency', currency: 'USD' }).format(
          this.productDetails.productCost
        )
      : 'N/A';
  }

  get formattedUnitPrice() {
    return this.productDetails.unitPrice
      ? new Intl.NumberFormat('en-US', { style: 'currency', currency: 'USD' }).format(
          this.productDetails.unitPrice
        )
      : 'N/A';
  }

  get isPoLine() {
    return this.objectApiName === 'PO_Line__c';
  }

  get isOrderLine() {
    return this.objectApiName === 'Order_Line_Item__c';
  }

  get parentLabel() {
    return this.isPoLine ? 'Purchase Order' : 'Order';
  }

  get quantityLabel() {
    return this.isPoLine ? 'Ordered Qty' : 'Order Qty';
  }

  get fulfillmentLabel() {
    return this.isPoLine ? 'Received Qty' : 'Shipped Qty';
  }

  get fulfillmentQty() {
    return this.isPoLine ? this.productDetails.receivedQty : this.productDetails.shippedQty;
  }

  get fulfillmentComplete() {
    const qty = this.productDetails.quantity || 0;
    const fulfillment = this.fulfillmentQty || 0;
    return qty > 0 && fulfillment >= qty;
  }

  get statusBadgeClass() {
    if (this.fulfillmentComplete) {
      return 'status-complete';
    }
    const fulfillment = this.fulfillmentQty || 0;
    if (fulfillment > 0) {
      return 'status-partial';
    }
    return 'status-pending';
  }

  get statusBadgeClassFull() {
    return `status-badge ${this.statusBadgeClass}`;
  }

  get statusBadgeText() {
    if (this.fulfillmentComplete) {
      return this.isPoLine ? 'Fully Received' : 'Fully Shipped';
    }
    const fulfillment = this.fulfillmentQty || 0;
    if (fulfillment > 0) {
      return this.isPoLine ? 'Partially Received' : 'Partially Shipped';
    }
    return this.isPoLine ? 'Pending Receipt' : 'Pending Shipment';
  }
}
