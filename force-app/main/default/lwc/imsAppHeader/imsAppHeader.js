import { LightningElement, api } from 'lwc';

export default class ImsAppHeader extends LightningElement {
  @api pageLabel = 'Inventory Workspace';
  @api subLabel = '';

  get resolvedPageLabel() {
    const label = (this.pageLabel || '').trim();
    return label || 'Inventory Workspace';
  }

  get resolvedSubLabel() {
    const label = (this.subLabel || '').trim();
    return label || null;
  }
}
