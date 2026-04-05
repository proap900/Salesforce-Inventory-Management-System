import { LightningElement, api, wire } from 'lwc';
import { getObjectInfo } from 'lightning/uiObjectInfoApi';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';

export default class StatusIndicator extends LightningElement {
  @api recordId;
  @api objectApiName;
  @api statusFieldApiName = 'Status__c';

  record;
  objectInfo;
  statusValue;
  loadError;

  @wire(getObjectInfo, { objectApiName: '$objectApiName' })
  wiredObjectInfo({ data, error }) {
    if (data) {
      this.objectInfo = data;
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
    return [`${this.objectApiName}.${this.statusFieldApiName}`];
  }

  updateStatus() {
    if (!this.record) return;
    
    this.statusValue = getFieldValue(this.record, `${this.objectApiName}.${this.statusFieldApiName}`);
  }

  get statusLabel() {
    return this.statusValue || 'Unknown';
  }

  get statusIndicatorClass() {
    const baseClass = 'status-indicator';
    if (!this.statusValue) return baseClass;
    const statusClass = `status-${this.statusValue.toLowerCase().replace(/\s+/g, '-')}`;
    return `${baseClass} ${statusClass}`;
  }

  get objectLabel() {
    return this.objectInfo?.label || this.objectApiName || 'Record';
  }

  get hasError() {
    return !!this.loadError;
  }
}
