import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import { getObjectInfo } from 'lightning/uiObjectInfoApi';

export default class OrderTracker extends LightningElement {
  @api recordId;
  @api objectApiName;
  @api statusFieldApiName = 'Status__c';

  @wire(getObjectInfo, { objectApiName: '$objectApiName' })
  objectInfo;

  @wire(getRecord, {
    recordId: '$recordId',
    fields: '$recordFields'
  })
  record;

  loadError = '';
  hasError = false;

  get recordFields() {
    return [this.objectApiName + '.' + this.statusFieldApiName];
  }

  get statusValue() {
    return getFieldValue(this.record.data, this.objectApiName + '.' + this.statusFieldApiName);
  }

  get objectLabel() {
    return this.objectInfo && this.objectInfo.data ? this.objectInfo.data.label : '';
  }

  get workflowStages() {
    if (!this.statusValue) {
      return [];
    }

    // Define workflows for each object
    const workflows = {
      'Order__c': [
        { name: 'Draft', icon: 'utility:edit' },
        { name: 'Confirmed', icon: 'utility:check' },
        { name: 'Partially Fulfilled', icon: 'utility:package' },
        { name: 'Fulfilled', icon: 'utility:success' }
      ],
      'Purchase_Order__c': [
        { name: 'Draft', icon: 'utility:edit' },
        { name: 'Submitted', icon: 'utility:send' },
        { name: 'Approved', icon: 'utility:where_to_check' },
        { name: 'Received', icon: 'utility:package' },
        { name: 'Closed', icon: 'utility:success' }
      ],
      'Invoice__c': [
        { name: 'Draft', icon: 'utility:edit' },
        { name: 'Sent', icon: 'utility:send' },
        { name: 'Paid', icon: 'utility:success' }
      ]
    };

    const stages = workflows[this.objectApiName] || [];
    
    // Find current stage index
    const currentIndex = stages.findIndex(s => s.name === this.statusValue);
    
    // Add completion status
    return stages.map((stage, index) => ({
      ...stage,
      completed: index < currentIndex,
      current: index === currentIndex,
      index: index + 1,
      cssClass: `stage ${index < currentIndex ? 'completed' : ''} ${index === currentIndex ? 'current' : ''} ${index > currentIndex ? 'upcoming' : ''}`
    }));
  }

  get currentStageName() {
    return this.statusValue || 'Unknown';
  }

  get progressPercentage() {
    if (!this.workflowStages.length) return 0;
    const currentIndex = this.workflowStages.findIndex(s => s.current);
    return ((currentIndex + 1) / this.workflowStages.length) * 100;
  }

  get progressBarStyle() {
    return `width: ${this.progressPercentage}%;`;
  }

  handleError(error) {
    this.hasError = true;
    this.loadError = 'Error loading record: ' + error.message;
  }
}
