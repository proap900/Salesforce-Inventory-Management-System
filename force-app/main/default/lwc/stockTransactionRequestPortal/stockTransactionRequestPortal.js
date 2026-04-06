import { LightningElement } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

import INVENTORY_FIELD from '@salesforce/schema/Stock_Transaction_Request__c.Inventory__c';
import QUANTITY_FIELD from '@salesforce/schema/Stock_Transaction_Request__c.Quantity__c';
import TYPE_FIELD from '@salesforce/schema/Stock_Transaction_Request__c.Type__c';
import SOURCE_TYPE_FIELD from '@salesforce/schema/Stock_Transaction_Request__c.Source_Type__c';
import OUT_REASON_FIELD from '@salesforce/schema/Stock_Transaction_Request__c.Out_Reason__c';
import DEST_WAREHOUSE_FIELD from '@salesforce/schema/Stock_Transaction_Request__c.Dest_Warehouse__c';
import TO_INVENTORY_FIELD from '@salesforce/schema/Stock_Transaction_Request__c.To_Inventory__c';
import REFERENCE_FIELD from '@salesforce/schema/Stock_Transaction_Request__c.Reference__c';
import STAFF_REASON_FIELD from '@salesforce/schema/Stock_Transaction_Request__c.Staff_Reason__c';

const TYPE_OPTIONS = [
  { label: 'Stock In Request', value: 'In' },
  { label: 'Stock Out Request', value: 'Out' },
  { label: 'Stock Transfer Request', value: 'Transfer' }
];

export default class StockTransactionRequestPortal extends LightningElement {
  objectApiName = 'Stock_Transaction_Request__c';

  selectedType = 'In';
  errorMessage;
  successMessage;

  inventoryField = INVENTORY_FIELD;
  quantityField = QUANTITY_FIELD;
  typeField = TYPE_FIELD;
  sourceTypeField = SOURCE_TYPE_FIELD;
  outReasonField = OUT_REASON_FIELD;
  destWarehouseField = DEST_WAREHOUSE_FIELD;
  toInventoryField = TO_INVENTORY_FIELD;
  referenceField = REFERENCE_FIELD;
  staffReasonField = STAFF_REASON_FIELD;

  get typeOptions() {
    return TYPE_OPTIONS;
  }

  get isStockIn() {
    return this.selectedType === 'In';
  }

  get isStockOut() {
    return this.selectedType === 'Out';
  }

  get isStockTransfer() {
    return this.selectedType === 'Transfer';
  }

  handleTypeChange(event) {
    this.selectedType = event.detail.value;
    this.clearAlerts();
  }

  handleSubmit(event) {
    event.preventDefault();
    const fields = { ...event.detail.fields };

    fields[this.typeField.fieldApiName] = this.selectedType;
    fields.Approval_Status__c = 'Submitted';

    if (this.selectedType === 'In') {
      if (!fields[this.sourceTypeField.fieldApiName]) {
        this.setInlineError('Source Type is required for Stock In requests.');
        return;
      }
      fields[this.outReasonField.fieldApiName] = null;
      fields[this.destWarehouseField.fieldApiName] = null;
      fields[this.toInventoryField.fieldApiName] = null;
    }

    if (this.selectedType === 'Out') {
      if (!fields[this.outReasonField.fieldApiName]) {
        this.setInlineError('Out Reason is required for Stock Out requests.');
        return;
      }
      if (fields[this.outReasonField.fieldApiName] === 'Sales Fulfillment') {
        this.setInlineError('Sales Fulfillment cannot be used in request flow for Stock Out.');
        return;
      }
      fields[this.sourceTypeField.fieldApiName] = null;
      fields[this.destWarehouseField.fieldApiName] = null;
      fields[this.toInventoryField.fieldApiName] = null;
    }

    if (this.selectedType === 'Transfer') {
      if (!fields[this.destWarehouseField.fieldApiName]) {
        this.setInlineError('Destination Warehouse is required for Transfer requests.');
        return;
      }
      fields[this.sourceTypeField.fieldApiName] = null;
      fields[this.outReasonField.fieldApiName] = null;
    }

    this.clearAlerts();
    this.template.querySelector('lightning-record-edit-form').submit(fields);
  }

  handleSuccess(event) {
    const requestNumber = event.detail?.fields?.Name?.value || event.detail?.id;
    this.successMessage = `Request ${requestNumber} sent successfully with Submitted status.`;
    this.errorMessage = null;

    this.dispatchEvent(
      new ShowToastEvent({
        title: 'Request sent',
        message: this.successMessage,
        variant: 'success'
      })
    );

    this.resetFormFields();
    this.selectedType = 'In';
  }

  handleError(event) {
    this.successMessage = null;
    this.errorMessage = this.reduceError(event.detail);
  }

  handleReset() {
    this.clearAlerts();
    this.resetFormFields();
    this.selectedType = 'In';
  }

  resetFormFields() {
    const fields = this.template.querySelectorAll('lightning-input-field');
    fields.forEach((field) => field.reset());
  }

  setInlineError(message) {
    this.successMessage = null;
    this.errorMessage = message;
  }

  clearAlerts() {
    this.errorMessage = null;
    this.successMessage = null;
  }

  reduceError(errorDetail) {
    if (!errorDetail) {
      return 'Unable to send request due to an unexpected error.';
    }

    const fieldErrors = errorDetail.output?.fieldErrors || {};
    for (const fieldName of Object.keys(fieldErrors)) {
      if (fieldErrors[fieldName]?.[0]?.message) {
        return fieldErrors[fieldName][0].message;
      }
    }

    const pageErrors = errorDetail.output?.errors || [];
    if (pageErrors[0]?.message) {
      return pageErrors[0].message;
    }

    if (errorDetail.message) {
      return errorDetail.message;
    }

    return 'Unable to send request due to an unexpected error.';
  }
}
