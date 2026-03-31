import { LightningElement } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import getObjectRecords from '@salesforce/apex/IMSUiController.getObjectRecords';
import {
    FAVORITES_STORAGE_KEY,
    OBJECT_SECTIONS,
    PANEL_GROUPS,
    toSelectedRecord,
    buildSections,
    buildGroupedPanels,
    getDefaultPanelKey
} from 'c/imsNavigationHubUtils';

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

            this.sections = buildSections(OBJECT_SECTIONS, responses);
            this.groupedPanels = buildGroupedPanels(PANEL_GROUPS, this.sections);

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
            type: 'standard__objectPage',
            attributes: {
                objectApiName,
                actionName: 'new'
            },
            state: {
                nooverride: '1',
                useRecordTypeCheck: '1'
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
            this.selectedRecord = toSelectedRecord(section, rowItem);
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
                    this.selectedRecord = toSelectedRecord(section, section.rows[0]);
                    return;
                }
            }
        }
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
        const defaultKey = getDefaultPanelKey(this.groupedPanels);
        if (!defaultKey) {
            this.expandedPanelKeys = [];
            return;
        }

        this.expandedPanelKeys = [defaultKey];
        this.groupedPanels = this.groupedPanels.map((panel) => ({
            ...panel,
            isExpanded: panel.key === defaultKey,
            toggleLabel: panel.key === defaultKey ? 'Collapse' : 'Expand'
        }));
    }
}