import { LightningElement, api, wire } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import getInventoryDetails from '@salesforce/apex/InventoryDetailController.getInventoryDetails';

const INVENTORY_FIELDS = [
  'Inventory__c.Id',
  'Inventory__c.Product__c',
  'Inventory__c.Warehouse__c',
  'Inventory__c.Quantity__c',
  'Inventory__c.Reserved_Qty__c',
  'Inventory__c.Reorder_Level__c'
];

export default class ImsInventoryDetailView extends LightningElement {
  @api recordId; // Inventory record ID
  @api inventoryId; // Alternative: pass inventory ID directly

  inventory = {};
  product = {};
  warehouse = {};
  productImage;
  availableQty = 0;
  isOutOfStock = false;
  isLoading = false;
  error;
  hasData = false;

  @wire(getRecord, { recordId: '$recordId', fields: INVENTORY_FIELDS })
  wiredRecord({ data, error }) {
    if (data) {
      this.loadInventoryDetails(data.id);
    } else if (error) {
      this.error = error;
    }
  }

  connectedCallback() {
    // If inventoryId was passed as property, load details
    if (this.inventoryId && !this.recordId) {
      this.loadInventoryDetails(this.inventoryId);
    }
  }

  loadInventoryDetails(invId) {
    if (!invId) {
      return;
    }

    this.isLoading = true;
    this.error = null;
    this.hasData = false;

    getInventoryDetails({ inventoryId: invId })
      .then((result) => {
        console.log('=== Inventory Details Result ===');
        console.log('Full Result:', JSON.stringify(result));
        
        this.inventory = result.inventory || {};
        this.product = result.product || {};
        this.warehouse = result.warehouse || {};
        
        // Handle product image from product object
        // Note: Apex returns product.productImage, not result.productImage
        const imageUrl = this.product.productImage;
        console.log('Image URL from Apex:', imageUrl);
        
        if (imageUrl) {
          // Decode HTML entities (e.g., &amp; to &)
          let decodedUrl = imageUrl.replace(/&amp;/g, '&')
                                     .replace(/&lt;/g, '<')
                                     .replace(/&gt;/g, '>')
                                     .replace(/&quot;/g, '"')
                                     .replace(/&#39;/g, "'");
          console.log('Decoded URL:', decodedUrl);
          this.productImage = decodedUrl;
        } else {
          console.log('No product image found');
          this.productImage = null;
        }

        console.log('Final productImage value:', this.productImage);

        // Calculate available quantity
        const quantity = this.inventory.quantity || 0;
        const reserved = this.inventory.reservedQty || 0;
        this.availableQty = quantity - reserved;

        // Check if out of stock
        this.isOutOfStock = quantity <= 0;
        this.hasData = true;

        this.isLoading = false;
      })
      .catch((error) => {
        console.error('Error loading inventory details:', error);
        this.error = error;
        this.hasData = false;
        this.isLoading = false;
      });
  }

  get stockStatus() {
    if (this.isOutOfStock) {
      return 'Out of Stock';
    }
    return `${this.availableQty} Available`;
  }

  get stockStatusClass() {
    return this.isOutOfStock ? 'status-out-of-stock' : 'status-in-stock';
  }

  get warehouseLocationDisplay() {
    if (!this.warehouse || !this.warehouse.location) {
      return this.warehouse?.warehouseName || 'N/A';
    }
    return this.warehouse.location;
  }
}
