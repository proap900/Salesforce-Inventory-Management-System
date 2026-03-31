const REQUEST_STATUS_TONE_MAP = {
    draft: 'tone-draft',
    submitted: 'tone-pending',
    approved: 'tone-approved',
    rejected: 'tone-rejected'
};

export function getRequestStatusTone(status) {
    if (!status) {
        return 'tone-neutral';
    }
    const normalized = status.toLowerCase().trim();
    return REQUEST_STATUS_TONE_MAP[normalized] || 'tone-neutral';
}

export function sortRows(rows, sortBy, sortDirection) {
    if (!rows || rows.length === 0) {
        return rows || [];
    }

    return [...rows].sort((a, b) => {
        let aVal = a[sortBy];
        let bVal = b[sortBy];

        if (typeof aVal === 'string') {
            aVal = aVal.toLowerCase();
            bVal = bVal.toLowerCase();
            return sortDirection === 'asc'
                ? aVal.localeCompare(bVal)
                : bVal.localeCompare(aVal);
        }

        if (typeof aVal === 'number') {
            return sortDirection === 'asc' ? aVal - bVal : bVal - aVal;
        }

        return 0;
    });
}

export function getSortableHeaderLabel(label, activeSortBy, currentSortBy, sortDirection) {
    const dir = activeSortBy === currentSortBy
        ? (sortDirection === 'asc' ? ' ▲' : ' ▼')
        : ' ↕';
    return `${label}${dir}`;
}