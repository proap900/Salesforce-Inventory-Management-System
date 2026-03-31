export const ORDER_STATUS_TONE_MAP = {
    draft: 'tone-draft',
    confirmed: 'tone-pending',
    fulfilled: 'tone-approved',
    partiallyfulfilled: 'tone-pending',
    cancelled: 'tone-rejected'
};

export const INVOICE_STATUS_TONE_MAP = {
    draft: 'tone-draft',
    submitted: 'tone-pending',
    approved: 'tone-pending',
    paid: 'tone-approved',
    overdue: 'tone-rejected',
    cancelled: 'tone-rejected'
};

export const STOCK_STATUS_TONE_MAP = {
    critical: 'tone-rejected',
    low: 'tone-pending',
    warning: 'tone-pending',
    healthy: 'tone-approved',
    available: 'tone-approved',
    outofstock: 'tone-rejected'
};

export function sortRows(rows, sortBy, sortDirection) {
    const list = [...(rows || [])];
    const multiplier = sortDirection === 'desc' ? -1 : 1;
    list.sort((a, b) => {
        const aVal = a?.[sortBy];
        const bVal = b?.[sortBy];

        const aDate = Date.parse(aVal);
        const bDate = Date.parse(bVal);
        if (!Number.isNaN(aDate) && !Number.isNaN(bDate)) {
            return (aDate - bDate) * multiplier;
        }

        if (typeof aVal === 'number' || typeof bVal === 'number') {
            return ((Number(aVal) || 0) - (Number(bVal) || 0)) * multiplier;
        }

        return String(aVal || '').localeCompare(String(bVal || ''), undefined, { sensitivity: 'base' }) * multiplier;
    });
    return list;
}

export function getHeaderLabel(baseLabel, field, activeField, direction) {
    if (field !== activeField) {
        return `${baseLabel}`;
    }
    return `${baseLabel} (${direction === 'asc' ? 'asc' : 'desc'})`;
}

export function getStatusToneClass(statusValue, toneMap) {
    const normalizedStatus = String(statusValue || '').toLowerCase().replace(/[^a-z]/g, '');
    return toneMap[normalizedStatus] || 'tone-neutral';
}