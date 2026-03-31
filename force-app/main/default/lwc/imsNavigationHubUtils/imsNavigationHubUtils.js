export const FAVORITES_STORAGE_KEY = 'ims-navigation-hub-favorites';

export const OBJECT_SECTIONS = [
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

export const PANEL_GROUPS = [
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

export function getSecondaryDisplay(value) {
    if (value === null || value === undefined || value === '') {
        return '';
    }
    if (typeof value === 'boolean') {
        return value ? 'Yes' : 'No';
    }
    return String(value);
}

export function toFieldLabel(apiName) {
    return apiName
        .replace(/__c$/, '')
        .replace(/_/g, ' ')
        .replace(/\b\w/g, (char) => char.toUpperCase());
}

export function decodeHtmlEntities(value) {
    return value
        .replace(/&amp;/g, '&')
        .replace(/&quot;/g, '"')
        .replace(/&#39;/g, "'")
        .replace(/&lt;/g, '<')
        .replace(/&gt;/g, '>');
}

export function extractImageUrl(value) {
    if (!value || typeof value !== 'string') {
        return undefined;
    }

    const directUrlMatch = value.match(/https?:\/\/[^\s"']+/i);
    if (directUrlMatch && !value.includes('<img')) {
        return decodeHtmlEntities(directUrlMatch[0]);
    }

    const imgMatch = value.match(/<img[^>]*src=["']([^"']+)["']/i);
    if (!imgMatch || !imgMatch[1]) {
        return undefined;
    }

    return decodeHtmlEntities(imgMatch[1]);
}

export function formatFieldValue(value) {
    if (value === null || value === undefined || value === '') {
        return '';
    }

    if (typeof value === 'boolean') {
        return value ? 'Yes' : 'No';
    }

    if (typeof value === 'string') {
        const imageUrl = extractImageUrl(value);
        if (imageUrl) {
            return imageUrl;
        }

        const textOnly = value.replace(/<[^>]*>/g, '').trim();
        if (textOnly.length > 0) {
            return decodeHtmlEntities(textOnly);
        }
    }

    return String(value);
}

export function toSelectedRecord(section, rowItem) {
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
            label: toFieldLabel(key),
            value: formatFieldValue(rowItem.row[key])
        }));

    let imageUrl;
    if (section.objectApiName === 'Product__c' && rowItem.row.Image__c) {
        imageUrl = extractImageUrl(rowItem.row.Image__c);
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

export function buildSections(objectSections, responses) {
    return objectSections.map((section, index) => {
        const result = responses[index];
        const data = result.status === 'fulfilled' ? result.value : [];

        const rows = (data || []).map((row) => ({
            id: row.Id,
            primary: row[section.keyField] || row.Name || 'Untitled',
            secondary: getSecondaryDisplay(row[section.secondaryField]),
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
}

export function buildGroupedPanels(panelGroups, sections) {
    return panelGroups.map((group) => {
        const panelSections = sections.filter(
            (section) => group.objects.includes(section.objectApiName) && section.isAccessible
        );
        return {
            ...group,
            sections: panelSections,
            hasSections: panelSections.length > 0
        };
    }).filter((panel) => panel.hasSections);
}

export function getDefaultPanelKey(groupedPanels) {
    const panelKeys = groupedPanels.map((panel) => panel.key);
    if (!panelKeys.length) {
        return null;
    }

    const hasSales = panelKeys.includes('sales');
    const hasProcurement = panelKeys.includes('procurement');
    const hasWarehouse = panelKeys.includes('warehouse');

    if (hasSales && !hasProcurement && !hasWarehouse) {
        return 'sales';
    }
    if (hasProcurement && !hasSales && !hasWarehouse) {
        return 'procurement';
    }
    if (hasWarehouse && !hasSales && !hasProcurement) {
        return 'warehouse';
    }
    if (hasSales) {
        return 'sales';
    }

    return panelKeys[0];
}