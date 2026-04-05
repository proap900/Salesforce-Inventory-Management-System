import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';

export default class OrderTracker extends LightningElement {
  @api recordId;
  @api objectApiName;
  @api statusFieldApiName = 'Status__c';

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

  get workflowStages() {
    if (!this.statusValue) {
      return [];
    }

    // Define workflows for each object
    const workflows = {
      'Order__c': [
        { label: 'Draft' },
        { label: 'Confirmed' },
        { label: 'Partially Fulfilled' },
        { label: 'Fulfilled' }
      ],
      'Purchase_Order__c': [
        { label: 'Draft' },
        { label: 'Submitted' },
        { label: 'Approved' },
        { label: 'Received' },
        { label: 'Closed' }
      ],
      'Invoice__c': [
        { label: 'Draft' },
        { label: 'Sent' },
        { label: 'Paid' }
      ]
    };

    const stages = workflows[this.objectApiName] || [];
    const currentIndex = stages.findIndex(s => s.label === this.statusValue);

    return stages.map((stage, index) => ({
      ...stage,
      index,
      isCompleted: index < currentIndex,
      isCurrent: index === currentIndex,
      isUpcoming: index > currentIndex,
      statusClass: index < currentIndex ? 'completed' : index === currentIndex ? 'current' : 'upcoming'
    }));
  }
}
