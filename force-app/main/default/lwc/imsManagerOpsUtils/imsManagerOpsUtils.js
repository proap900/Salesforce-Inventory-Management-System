export const PROCUREMENT_STATUS_TONE_MAP = {
    draft: 'tone-draft',
    submitted: 'tone-pending',
    approved: 'tone-approved',
    received: 'tone-approved',
    closed: 'tone-approved',
    cancelled: 'tone-rejected'
};

export const SALES_STATUS_TONE_MAP = {
    draft: 'tone-draft',
    confirmed: 'tone-pending',
    fulfilled: 'tone-approved',
    partiallyfulfilled: 'tone-pending',
    cancelled: 'tone-rejected'
};

export function sortRows(rows, sortBy, sortDirection) {
    const list = [...(rows || [])];
    const multiplier = sortDirection === 'desc' ? -1 : 1;

    list.sort((a, b) => {
        const aVal = a?.[sortBy];
        const bVal = b?.[sortBy];

        if (typeof aVal === 'number' || typeof bVal === 'number') {
            return ((Number(aVal) || 0) - (Number(bVal) || 0)) * multiplier;
        }

        return String(aVal || '').localeCompare(String(bVal || ''), undefined, { sensitivity: 'base' }) * multiplier;
    });

    return list;
}

export function getHeaderLabel(baseLabel, field, activeField, direction) {
    if (field !== activeField) {
        return `${baseLabel} ↕`;
    }
    return `${baseLabel} ${direction === 'asc' ? '▲' : '▼'}`;
}

export function getStatusToneClass(statusValue, statusToneMap) {
    const status = String(statusValue || '').toLowerCase().replace(/[^a-z]/g, '');
    return statusToneMap[status] || 'tone-neutral';
}