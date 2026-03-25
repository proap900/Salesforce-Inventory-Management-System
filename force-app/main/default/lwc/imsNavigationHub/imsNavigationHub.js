import { LightningElement } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import getObjectRecords from '@salesforce/apex/IMSUiController.getObjectRecords';

const FAVORITES_STORAGE_KEY = 'ims-navigation-hub-favorites';

const OBJECT_SECTIONS = [
    {
        objectApiName: 'Order__c',
        label: 'Orders',
        keyField: 'Order_Number__c',
        secondaryField: 'Status__c'
    },
    {
        objectApiName: 'Order_Line_Item__c',
        label: 'Order Lines',
        keyField: 'Name',
        secondaryField: 'Is_Fulfilled__c'
    },
    {
        objectApiName: 'Invoice__c',
        label: 'Invoices',
        keyField: 'Invoice_Number__c',
        secondaryField: 'Status__c'
    },
    {
        objectApiName: 'Purchase_Order__c',
        label: 'Purchase Orders',
        keyField: 'PO_Number__c',
        secondaryField: 'Status__c'
    },
    {
        objectApiName: 'PO_Line__c',
        label: 'PO Lines',
        keyField: 'Name',
        secondaryField: 'Is_Fully_Received__c'
    },
    {
        objectApiName: 'Supplier__c',
        label: 'Suppliers',
        keyField: 'Name',
        secondaryField: 'Rating__c'
    },
    {
        objectApiName: 'Inventory__c',
        label: 'Inventory',
        keyField: 'Name',
        secondaryField: 'Stock_Status__c'
    },
    {
        objectApiName: 'Warehouse__c',
        label: 'Warehouses',
        keyField: 'Name',
        secondaryField: 'Is_Active__c'
    },
    {
        objectApiName: 'Stock_Transaction_Request__c',
        label: 'Stock Requests',
        keyField: 'Name',
        secondaryField: 'Approval_Status__c'
    },
    {
        objectApiName: 'Stock_Transaction__c',
        label: 'Stock Transactions',
        keyField: 'Transaction_Number__c',
        secondaryField: 'Type__c'
    },
    {
        objectApiName: 'Product__c',
        label: 'Products',
        keyField: 'Name',
        secondaryField: 'Category__c'
    }
];

const PANEL_GROUPS = [
    {
        key: 'sales',
        label: 'Sales Panel',
        description: 'Orders, order lines, and invoices relevant to sales execution.',
        objects: ['Order__c', 'Order_Line_Item__c', 'Invoice__c']
    },
    {
        key: 'procurement',
        label: 'Procurement Panel',
        description: 'Purchase operations, suppliers, and inbound processing.',
        objects: ['Purchase_Order__c', 'PO_Line__c', 'Supplier__c']
    },
    {
        key: 'warehouse',
        label: 'Warehouse Panel',
        description: 'Inventory and stock movement operations.',
        objects: ['Inventory__c', 'Warehouse__c', 'Stock_Transaction_Request__c', 'Stock_Transaction__c']
    },
    {
        key: 'catalog',
        label: 'Catalog Panel',
        description: 'Core product master records.',
        objects: ['Product__c']
    }
];

export default class ImsNavigationHub extends NavigationMixin(LightningElement) {
    isLoading = true;
    hasError = false;
    sections = [];
    groupedPanels = [];
    selectedRecord;
    searchTerm = '';
    expandedPanelKeys = [];
    favoriteObjectApiNames = [];

    connectedCallback() {
        this.loadFavorites();
        this.loadData();
    }

    get navItems() {
        const byObject = new Map(this.sections.map((section) => [section.objectApiName, section]));
        const items = OBJECT_SECTIONS
            .map((item) => byObject.get(item.objectApiName) || item)
            .map((item) => ({
                label: item.label,
                objectApiName: item.objectApiName,
                isFavorite: this.favoriteObjectApiNames.includes(item.objectApiName),
                favoriteIcon: this.favoriteObjectApiNames.includes(item.objectApiName) ? 'utility:favorite' : 'utility:bookmark'
            }));

        items.sort((a, b) => {
            if (a.isFavorite !== b.isFavorite) {
                return a.isFavorite ? -1 : 1;
            }
            return a.label.localeCompare(b.label);
        });
        return items;
    }

    get displayedNavItems() {
        return this.navItems;
    }

    get favoriteItems() {
        const byObject = new Map(this.sections.map((section) => [section.objectApiName, section]));
        return this.favoriteObjectApiNames
            .map((objectApiName) => byObject.get(objectApiName))
            .filter((item) => !!item)
            .map((item) => ({
                objectApiName: item.objectApiName,
                label: item.label
            }));
    }

    get hasFavorites() {
        return this.favoriteItems.length > 0;
    }

    get hasSelection() {
        return !!this.selectedRecord;
    }

    get displayedPanels() {
        const term = (this.searchTerm || '').trim().toLowerCase();
        if (!term) {
            return this.groupedPanels;
        }

        return this.groupedPanels
            .map((panel) => {
                const filteredSections = panel.sections
                    .map((section) => {
                        const filteredRows = section.rows.filter((row) => {
                            const haystack = `${section.label} ${row.primary} ${row.secondary}`.toLowerCase();
                            return haystack.includes(term);
                        });
                        return {
                            ...section,
                            rows: filteredRows,
                            count: filteredRows.length,
                            hasRows: filteredRows.length > 0
                        };
                    })
                    .filter((section) => section.hasRows || section.label.toLowerCase().includes(term));

                return {
                    ...panel,
                    sections: filteredSections,
                    hasSections: filteredSections.length > 0
                };
            })
            .filter((panel) => panel.hasSections || panel.label.toLowerCase().includes(term));
    }

    async loadData() {
        this.isLoading = true;
        this.hasError = false;

        try {
            const responses = await Promise.allSettled(
                OBJECT_SECTIONS.map((section) =>
                    getObjectRecords({ objectApiName: section.objectApiName, limitSize: 5 })
                )
            );

            this.sections = OBJECT_SECTIONS.map((section, index) => {
                const result = responses[index];
                const data = result.status === 'fulfilled' ? result.value : [];

                const rows = (data || []).map((row) => ({
                    id: row.Id,
                    primary: row[section.keyField] || row.Name || 'Untitled',
                    secondary: this.getSecondaryDisplay(row[section.secondaryField]),
                    row
                }));

                return {
                    ...section,
                    isAccessible: result.status === 'fulfilled',
                    count: rows.length,
                    rows,
                    hasRows: rows.length > 0
                };
            });

            this.groupedPanels = PANEL_GROUPS.map((group) => {
                const panelSections = this.sections.filter(
                    (section) => group.objects.includes(section.objectApiName) && section.isAccessible
                );
                return {
                    ...group,
                    sections: panelSections,
                    hasSections: panelSections.length > 0
                };
            }).filter((panel) => panel.hasSections);

            this.setDefaultExpandedPanel();

            this.selectedRecord = undefined;
            this.autoSelectFirstRecord();
        } catch (e) {
            this.hasError = true;
            this.sections = [];
            this.groupedPanels = [];
            this.selectedRecord = undefined;
        } finally {
            this.isLoading = false;
        }
    }

    handleRefresh() {
        this.loadData();
    }

    handleOpenObject(event) {
        const objectApiName = event.currentTarget.dataset.object;
        this.navigateToObjectList(objectApiName);
    }

    handleSearchChange(event) {
        this.searchTerm = event.target.value || '';
    }

    handleToggleFavorite(event) {
        const objectApiName = event.currentTarget.dataset.object;
        if (!objectApiName) {
            return;
        }

        if (this.favoriteObjectApiNames.includes(objectApiName)) {
            this.favoriteObjectApiNames = this.favoriteObjectApiNames.filter((item) => item !== objectApiName);
        } else {
            this.favoriteObjectApiNames = [...this.favoriteObjectApiNames, objectApiName];
        }

        this.saveFavorites();
    }

    handleOpenFavorite(event) {
        const objectApiName = event.currentTarget.dataset.object;
        this.navigateToObjectList(objectApiName);
    }

    handleTogglePanel(event) {
        const key = event.currentTarget.dataset.key;
        if (!key) {
            return;
        }

        if (this.expandedPanelKeys.includes(key)) {
            this.expandedPanelKeys = this.expandedPanelKeys.filter((item) => item !== key);
        } else {
            this.expandedPanelKeys = [...this.expandedPanelKeys, key];
        }
        this.groupedPanels = this.groupedPanels.map((panel) => ({
            ...panel,
            isExpanded: this.expandedPanelKeys.includes(panel.key),
            toggleLabel: this.expandedPanelKeys.includes(panel.key) ? 'Collapse' : 'Expand'
        }));
    }

    handleOpenSection(event) {
        const objectApiName = event.currentTarget.dataset.object;
        this.navigateToObjectList(objectApiName);
    }

    handleCreateRecord(event) {
        const objectApiName = event.currentTarget.dataset.object;
        if (!objectApiName) {
            return;
        }

        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: {
                url: `/lightning/o/${objectApiName}/new?nooverride=1&useRecordTypeCheck=1`
            }
        });
    }

    handleViewRecord(event) {
        const recordId = event.currentTarget.dataset.id;
        const objectApiName = event.currentTarget.dataset.object;
        if (!recordId) {
            return;
        }

        const section = this.sections.find((item) => item.objectApiName === objectApiName);
        const rowItem = section?.rows.find((item) => item.id === recordId);
        if (rowItem) {
            this.selectedRecord = this.toSelectedRecord(section, rowItem);
        }
    }

    handleOpenSelectedRecord() {
        if (!this.selectedRecord?.id) {
            return;
        }

        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: this.selectedRecord.id,
                actionName: 'view'
            }
        });
    }

    navigateToObjectList(objectApiName) {
        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: {
                objectApiName,
                actionName: 'list'
            }
        });
    }

    autoSelectFirstRecord() {
        for (const panel of this.groupedPanels) {
            if (!panel.isExpanded) {
                continue;
            }
            for (const section of panel.sections) {
                if (section.rows.length > 0) {
                    this.selectedRecord = this.toSelectedRecord(section, section.rows[0]);
                    return;
                }
            }
        }
    }

    toSelectedRecord(section, rowItem) {
        const detailEntries = Object.keys(rowItem.row || {})
            .filter((key) =>
                key !== 'Id' &&
                key !== 'Image__c' &&
                rowItem.row[key] !== null &&
                rowItem.row[key] !== undefined &&
                rowItem.row[key] !== ''
            )
            .map((key) => ({
                key,
                label: this.toFieldLabel(key),
                value: this.formatFieldValue(rowItem.row[key])
            }));

        let imageUrl;
        if (section.objectApiName === 'Product__c' && rowItem.row.Image__c) {
            imageUrl = this.extractImageUrl(rowItem.row.Image__c);
        }

        return {
            id: rowItem.id,
            objectApiName: section.objectApiName,
            objectLabel: section.label,
            title: rowItem.primary,
            subtitle: rowItem.secondary,
            imageUrl,
            hasImage: !!imageUrl,
            entries: detailEntries
        };
    }

    formatFieldValue(value) {
        if (value === null || value === undefined || value === '') {
            return '';
        }

        if (typeof value === 'boolean') {
            return value ? 'Yes' : 'No';
        }

        if (typeof value === 'string') {
            const imageUrl = this.extractImageUrl(value);
            if (imageUrl) {
                return imageUrl;
            }

            const textOnly = value.replace(/<[^>]*>/g, '').trim();
            if (textOnly.length > 0) {
                return this.decodeHtmlEntities(textOnly);
            }
        }

        return String(value);
    }

    extractImageUrl(value) {
        if (!value || typeof value !== 'string') {
            return undefined;
        }

        const directUrlMatch = value.match(/https?:\/\/[^\s"']+/i);
        if (directUrlMatch && !value.includes('<img')) {
            return this.decodeHtmlEntities(directUrlMatch[0]);
        }

        const imgMatch = value.match(/<img[^>]*src=["']([^"']+)["']/i);
        if (!imgMatch || !imgMatch[1]) {
            return undefined;
        }

        return this.decodeHtmlEntities(imgMatch[1]);
    }

    decodeHtmlEntities(value) {
        return value
            .replace(/&amp;/g, '&')
            .replace(/&quot;/g, '"')
            .replace(/&#39;/g, "'")
            .replace(/&lt;/g, '<')
            .replace(/&gt;/g, '>');
    }

    getSecondaryDisplay(value) {
        if (value === null || value === undefined || value === '') {
            return '';
        }
        if (typeof value === 'boolean') {
            return value ? 'Yes' : 'No';
        }
        return String(value);
    }

    toFieldLabel(apiName) {
        return apiName
            .replace(/__c$/, '')
            .replace(/_/g, ' ')
            .replace(/\b\w/g, (char) => char.toUpperCase());
    }

    loadFavorites() {
        try {
            const raw = window.localStorage.getItem(FAVORITES_STORAGE_KEY);
            if (!raw) {
                this.favoriteObjectApiNames = [];
                return;
            }
            const parsed = JSON.parse(raw);
            this.favoriteObjectApiNames = Array.isArray(parsed) ? parsed : [];
        } catch (e) {
            this.favoriteObjectApiNames = [];
        }
    }

    saveFavorites() {
        try {
            window.localStorage.setItem(FAVORITES_STORAGE_KEY, JSON.stringify(this.favoriteObjectApiNames));
        } catch (e) {
            // Ignore storage failures in restricted browser contexts.
        }
    }

    setDefaultExpandedPanel() {
        const panelKeys = this.groupedPanels.map((panel) => panel.key);
        if (!panelKeys.length) {
            this.expandedPanelKeys = [];
            return;
        }

        const hasSales = panelKeys.includes('sales');
        const hasProcurement = panelKeys.includes('procurement');
        const hasWarehouse = panelKeys.includes('warehouse');

        let defaultKey = panelKeys[0];
        if (hasSales && !hasProcurement && !hasWarehouse) {
            defaultKey = 'sales';
        } else if (hasProcurement && !hasSales && !hasWarehouse) {
            defaultKey = 'procurement';
        } else if (hasWarehouse && !hasSales && !hasProcurement) {
            defaultKey = 'warehouse';
        } else if (hasSales) {
            defaultKey = 'sales';
        }

        this.expandedPanelKeys = [defaultKey];
        this.groupedPanels = this.groupedPanels.map((panel) => ({
            ...panel,
            isExpanded: panel.key === defaultKey,
            toggleLabel: panel.key === defaultKey ? 'Collapse' : 'Expand'
        }));
    }
}
