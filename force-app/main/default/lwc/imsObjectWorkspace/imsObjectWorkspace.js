import { LightningElement, api, wire, track } from 'lwc';
import getObjectRecords from '@salesforce/apex/IMSUiController.getObjectRecords';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { deleteRecord } from 'lightning/uiRecordApi';
import { refreshApex } from '@salesforce/apex';
import { buildColumns } from 'c/imsObjectWorkspaceUtils';

export default class ImsObjectWorkspace extends NavigationMixin(LightningElement) {
    @api objectApiName;
    @api title;
    @api subtitle;

    @track columns = [];
    @track records = [];
    error;
    wiredResult;

    @wire(getObjectRecords, { objectApiName: '$objectApiName', limitSize: 100 })
    wiredRecords({ error, data }) {
        this.wiredResult = { error, data };
        if (data) {
            this.error = undefined;
            this.records = data;
            this.columns = buildColumns(data);
        } else if (error) {
            this.error = error;
            this.records = [];
            this.columns = [];
        }
    }

    handleNewRecord() {
        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: {
                objectApiName: this.objectApiName,
                actionName: 'new'
            }
        });
    }

    handleRowAction(event) {
        const actionName = event.detail.action.name;
        const row = event.detail.row;
        const recordId = row?.Id;

        if (!recordId) {
            return;
        }

        if (actionName === 'view') {
            this.navigateToRecord(recordId, 'view');
            return;
        }

        if (actionName === 'edit') {
            this.navigateToRecord(recordId, 'edit');
            return;
        }

        if (actionName === 'delete') {
            this.deleteRow(recordId);
        }
    }

    navigateToRecord(recordId, actionName) {
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId,
                objectApiName: this.objectApiName,
                actionName
            }
        });
    }

    async deleteRow(recordId) {
        try {
            await deleteRecord(recordId);
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Record deleted',
                    message: 'The record was deleted successfully.',
                    variant: 'success'
                })
            );
            await refreshApex(this.wiredResult);
        } catch (e) {
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Delete failed',
                    message: e?.body?.message || 'You may not have permission to delete this record.',
                    variant: 'error'
                })
            );
        }
    }

    get effectiveTitle() {
        return this.title || this.objectApiName;
    }

    get effectiveSubtitle() {
        return this.subtitle || 'Operational workspace with sortable records.';
    }

    get countLabel() {
        return `${this.records.length} records`;
    }

    get hasRows() {
        return this.records.length > 0;
    }

}