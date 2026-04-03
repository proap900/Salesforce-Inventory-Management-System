import { LightningElement, api, wire } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import getProductInventories from '@salesforce/apex/ProductInventoryController.getProductInventories';

const PRODUCT_FIELDS = ['Product__c.Id', 'Product__c.Name'];

export default class ImsProductInventoryView extends LightningElement {
  @api recordId; // Product record ID from record page
  @api productId; // Alternative: pass product ID directly
  
  productName;
  inventories = [];
  isLoading = false;
  error;

  // Get product name if on product record page
  @wire(getRecord, { recordId: '$recordId', fields: PRODUCT_FIELDS })
  wiredProduct({ data, error }) {
    if (data) {
      this.productName = data.fields.Name.value;
      this.productId = data.fields.Id.value;
      this.loadInventories();
    } else if (error) {
      this.error = error;
    }
  }

  connectedCallback() {
    // If productId was passed as property, load inventories
    if (this.productId && !this.recordId) {
      this.loadInventories();
    }
  }

  loadInventories() {
    if (!this.productId) {
      return;
    }

    this.isLoading = true;
    this.error = null;

    getProductInventories({ productId: this.productId })
      .then((result) => {
        this.inventories = result.map((inv) => ({
          ...inv,
          remainingQty: (inv.quantity || 0) - (inv.reservedQty || 0),
          statusClass: this.getStatusClass(inv)
        }));
        this.isLoading = false;
      })
      .catch((error) => {
        this.error = error;
        this.isLoading = false;
      });
  }

  getStatusClass(inventory) {
    const quantity = inventory.quantity || 0;
    const reorderLevel = inventory.reorderLevel || 0;
    const maxLevel = inventory.maxLevel || 0;

    if (quantity <= 0) {
      return 'status-critical';
    } else if (quantity <= reorderLevel) {
      return 'status-warning';
    } else if (quantity >= maxLevel) {
      return 'status-optimal';
    }
    return 'status-normal';
  }

  get hasInventories() {
    return this.inventories && this.inventories.length > 0;
  }

  get totalStock() {
    return this.inventories.reduce((sum, inv) => sum + (inv.quantity || 0), 0);
  }

  get totalReserved() {
    return this.inventories.reduce((sum, inv) => sum + (inv.reservedQty || 0), 0);
  }

  get totalAvailable() {
    return this.totalStock - this.totalReserved;
  }

  get isOutOfStock() {
    return this.hasInventories && this.totalStock === 0;
  }
}
