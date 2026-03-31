const ROW_ACTIONS = [
    { label: 'View', name: 'view' },
    { label: 'Edit', name: 'edit' },
    { label: 'Delete', name: 'delete' }
];

export function guessType(value) {
    if (typeof value === 'boolean') {
        return 'boolean';
    }
    if (typeof value === 'number') {
        return 'number';
    }
    if (typeof value === 'string' && /^\d{4}-\d{2}-\d{2}/.test(value)) {
        return 'date';
    }
    return 'text';
}

export function buildColumns(data) {
    if (!data || data.length === 0) {
        return [{ label: 'Record Id', fieldName: 'Id', type: 'text' }];
    }

    const sample = data[0];
    const baseColumns = Object.keys(sample)
        .filter((key) => key !== 'Id')
        .map((key) => ({
            label: key.replaceAll('__c', '').replaceAll('_', ' '),
            fieldName: key,
            type: guessType(sample[key])
        }));

    return [
        ...baseColumns,
        {
            type: 'action',
            typeAttributes: { rowActions: ROW_ACTIONS }
        }
    ];
}