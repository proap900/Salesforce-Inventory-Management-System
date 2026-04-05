import { LightningElement, api, wire } from 'lwc';
import { getObjectInfo } from 'lightning/uiObjectInfoApi';
import { getRecord, getFieldValue, updateRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class StatusIndicator extends LightningElement {
  @api recordId;
  @api objectApiName;
  @api statusFieldApiName = 'Status__c';

  record;
  objectInfo;
  statusValue;
  pendingStatusValue;
  statusOptions = [];
  loadError;
  isEditing = false;
  isSaving = false;
  errorMessage = '';

  @wire(getObjectInfo, { objectApiName: '$objectApiName' })
  wiredObjectInfo({ data, error }) {
    if (data) {
      this.objectInfo = data;
      this.extractStatusOptions();
      this.loadError = null;
    } else if (error) {
      this.loadError = 'Failed to load object information';
    }
  }

  @wire(getRecord, { recordId: '$recordId', fields: '$recordFields' })
  wiredRecord({ data, error }) {
    if (data) {
      this.record = data;
      this.updateStatus();
      this.loadError = null;
    } else if (error) {
      this.loadError = 'Failed to load record';
    }
  }

  get recordFields() {
    return [`${this.objectApiName}.${this.statusFieldApiName}`, `${this.objectApiName}.Id`];
  }

  extractStatusOptions() {
    if (!this.objectInfo || !this.objectInfo.fields) return;
    
    const field = this.objectInfo.fields[this.statusFieldApiName];
    if (field && field.picklistValues) {
      this.statusOptions = field.picklistValues
        .filter(val => val.valid)
        .map(val => ({
          label: val.label,
          value: val.value
        }));
    }
  }

  updateStatus() {
    if (!this.record) return;
    this.statusValue = getFieldValue(this.record, `${this.objectApiName}.${this.statusFieldApiName}`);
    this.pendingStatusValue = this.statusValue;
  }

  get statusLabel() {
    if (!this.statusValue) return 'Unknown';
    const option = this.statusOptions.find(opt => opt.value === this.statusValue);
    return option ? option.label : this.statusValue;
  }

  get statusIndicatorClass() {
    const baseClass = 'status-badge';
    if (!this.statusValue) return baseClass;
    const statusClass = `status-${this.statusValue.toLowerCase().replace(/\s+/g, '-')}`;
    return `${baseClass} ${statusClass}`;
  }

  get objectLabel() {
    return this.objectInfo?.label || this.objectApiName || 'Record';
  }

  get hasError() {
    return !!this.loadError || !!this.errorMessage;
  }

  get displayError() {
    return this.errorMessage || this.loadError;
  }

  get isSaveDisabled() {
    return this.isSaving || this.pendingStatusValue === this.statusValue;
  }

  handleEditClick() {
    this.isEditing = true;
    this.pendingStatusValue = this.statusValue;
    this.errorMessage = '';
  }

  handleCancel() {
    this.isEditing = false;
    this.pendingStatusValue = this.statusValue;
    this.errorMessage = '';
  }

  handleStatusChange(event) {
    this.pendingStatusValue = event.detail.value;
    this.errorMessage = '';
  }

  handleSave() {
    if (!this.pendingStatusValue || this.pendingStatusValue === this.statusValue) {
      this.isEditing = false;
      return;
    }

    this.isSaving = true;
    this.errorMessage = '';

    const fields = {
      Id: this.recordId,
      [this.statusFieldApiName]: this.pendingStatusValue
    };

    updateRecord({ fields })
      .then(() => {
        this.isSaving = false;
        this.isEditing = false;
        this.showToast('Success', 'Status updated successfully', 'success');
      })
      .catch(error => {
        this.isSaving = false;
        this.errorMessage = this.formatErrorMessage(error);
        this.showToast('Error', this.errorMessage, 'error');
      });
  }

  formatErrorMessage(error) {
    if (!error) return 'An unknown error occurred';

    if (error.body) {
      if (error.body.message) {
        return error.body.message;
      }
      if (error.body.pageErrors && error.body.pageErrors.length > 0) {
        return error.body.pageErrors[0].message;
      }
      if (error.body.fieldErrors) {
        const fieldErrors = Object.values(error.body.fieldErrors).flat();
        if (fieldErrors.length > 0) {
          return fieldErrors.map(e => e.message).join(', ');
        }
      }
    }
    return error.message || 'Failed to update status';
  }

  showToast(title, message, variant) {
    this.dispatchEvent(
      new ShowToastEvent({
        title,
        message,
        variant
      })
    );
  }
}
