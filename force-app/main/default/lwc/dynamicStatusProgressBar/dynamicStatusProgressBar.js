import { LightningElement, api, wire } from 'lwc';
import { getObjectInfo, getPicklistValuesByRecordType } from 'lightning/uiObjectInfoApi';
import { getRecord } from 'lightning/uiRecordApi';

const DEFAULT_TRACKING_FIELDS = [
  'Status__c',
  'Approval_Status__c',
  'Fulfillment_Status__c',
  'Stock_Status__c'
];

export default class DynamicStatusProgressBar extends LightningElement {
  @api recordId;
  @api objectApiName;
  @api statusFieldApiName;
  @api title = 'Progress Tracker';

  objectInfo;
  picklistPayload;
  recordPayload;

  loadError;
  resolvedFieldApiName;

  @wire(getObjectInfo, { objectApiName: '$objectApiName' })
  wiredObjectInfo({ data, error }) {
    if (data) {
      this.objectInfo = data;
      this.loadError = null;
      this.resolveTrackingField();
    } else if (error) {
      this.loadError = this.normalizeError(error);
    }
  }

  @wire(getPicklistValuesByRecordType, {
    objectApiName: '$objectApiName',
    recordTypeId: '$recordTypeId'
  })
  wiredPicklists({ data, error }) {
    if (data) {
      this.picklistPayload = data;
      this.loadError = null;
    } else if (error) {
      this.loadError = this.normalizeError(error);
    }
  }

  @wire(getRecord, { recordId: '$recordId', fields: '$recordFields' })
  wiredRecord({ data, error }) {
    if (data) {
      this.recordPayload = data;
      this.loadError = null;
    } else if (error) {
      this.loadError = this.normalizeError(error);
    }
  }

  get recordTypeId() {
    return this.objectInfo?.defaultRecordTypeId;
  }

  get recordFields() {
    if (!this.objectApiName) {
      return [];
    }
    if (!this.resolvedFieldApiName) {
      return [`${this.objectApiName}.Id`];
    }
    return [`${this.objectApiName}.${this.resolvedFieldApiName}`];
  }

  get hasError() {
    return Boolean(this.loadError);
  }

  get errorMessage() {
    return this.loadError;
  }

  get isReady() {
    return (
      !!this.objectInfo &&
      !!this.recordPayload &&
      !!this.picklistPayload &&
      !!this.resolvedFieldApiName
    );
  }

  get hasTrackableField() {
    return !!this.resolvedFieldApiName;
  }

  get objectLabel() {
    return this.objectInfo?.label || this.objectApiName || 'Record';
  }

  get trackingFieldLabel() {
    if (!this.objectInfo || !this.resolvedFieldApiName) {
      return null;
    }
    return this.objectInfo.fields?.[this.resolvedFieldApiName]?.label || this.resolvedFieldApiName;
  }

  get steps() {
    if (!this.isReady) {
      return [];
    }

    const values =
      this.picklistPayload.picklistFieldValues?.[this.resolvedFieldApiName]?.values || [];

    const stepsArray = values.map((entry) => ({
      label: entry.label,
      value: entry.value
    }));

    // Determine which steps are completed based on currentValue (not currentStep to avoid circular dependency)
    const currentValueIndex = stepsArray.findIndex((step) => step.value === this.currentValue);
    
    return stepsArray.map((step, index) => {
      const completed = index < currentValueIndex && currentValueIndex !== -1;
      const isCurrent = index === currentValueIndex;
      let stepClass = 'step-indicator';
      if (completed) {
        stepClass = 'step-indicator completed';
      } else if (isCurrent) {
        stepClass = 'step-indicator current';
      }
      return {
        ...step,
        completed,
        isCurrent,
        stepClass
      };
    });
  }

  get currentValue() {
    if (!this.isReady || !this.resolvedFieldApiName) {
      return null;
    }
    return this.recordPayload.fields?.[this.resolvedFieldApiName]?.value || null;
  }

  get currentStep() {
    if (!this.currentValue || this.steps.length === 0) {
      return null;
    }

    const exists = this.steps.some((step) => step.value === this.currentValue);
    return exists ? this.currentValue : this.steps[0]?.value;
  }

  get showProgress() {
    return this.steps.length > 0;
  }

  get currentLabel() {
    if (!this.currentValue) {
      return 'N/A';
    }
    const matched = this.steps.find((step) => step.value === this.currentValue);
    return matched ? matched.label : this.currentValue;
  }

  get emptyMessage() {
    if (!this.hasTrackableField) {
      return 'No trackable status field found on this object. Configure Status Field API Name in component properties.';
    }
    return 'No picklist values were found for the tracking field.';
  }

  resolveTrackingField() {
    if (!this.objectInfo) {
      this.resolvedFieldApiName = null;
      return;
    }

    const fields = this.objectInfo.fields || {};

    if (this.statusFieldApiName && fields[this.statusFieldApiName]) {
      this.resolvedFieldApiName = this.statusFieldApiName;
      return;
    }

    const discovered = DEFAULT_TRACKING_FIELDS.find((field) => fields[field]);
    this.resolvedFieldApiName = discovered || null;
  }

  normalizeError(error) {
    if (Array.isArray(error?.body)) {
      return error.body.map((e) => e.message).join(', ');
    }
    return error?.body?.message || error?.message || 'Failed to load progress tracker.';
  }
}
