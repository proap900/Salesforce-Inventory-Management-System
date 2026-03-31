const STATUS_CLASS_BY_VALUE = {
    approved: 'status status-approved',
    submitted: 'status status-submitted',
    draft: 'status status-draft'
};

const LANE_CLASS_BY_KEY = {
    draft: 'lane lane-draft',
    submitted: 'lane lane-submitted',
    approved: 'lane lane-approved',
    received: 'lane lane-received'
};

const PO_STATUS_TONE_MAP = {
    draft: 'tone-draft',
    submitted: 'tone-pending',
    approved: 'tone-approved',
    received: 'tone-approved',
    closed: 'tone-approved',
    cancelled: 'tone-rejected'
};

export function getStatusToneClass(status) {
    if (!status) {
        return 'tone-neutral';
    }
    const normalized = status.toLowerCase().trim();
    return PO_STATUS_TONE_MAP[normalized] || 'tone-neutral';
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

export function getStatusClassFromMap(status) {
    const value = (status || '').toLowerCase();
    return STATUS_CLASS_BY_VALUE[value] || 'status';
}

export function getLaneClassFromMap(key) {
    const value = (key || '').toLowerCase();
    return LANE_CLASS_BY_KEY[value] || 'lane';
}

export function isOverdue(expectedDate, status) {
    if (!expectedDate) {
        return false;
    }

    const normalizedStatus = (status || '').toLowerCase();
    if (normalizedStatus === 'received' || normalizedStatus === 'closed' || normalizedStatus === 'cancelled') {
        return false;
    }

    const dueDate = new Date(expectedDate);
    dueDate.setHours(0, 0, 0, 0);

    const today = new Date();
    today.setHours(0, 0, 0, 0);

    return dueDate < today;
}

export function getLaneCardClass(expectedDate, status) {
    return isOverdue(expectedDate, status) ? 'lane-card overdue-card' : 'lane-card';
}

export function getPoRowClass(expectedDate, status) {
    return isOverdue(expectedDate, status) ? 'overdue-row' : '';
}

export function matchesFilter(po, activeFilter) {
    if (!po) {
        return false;
    }

    if (activeFilter === 'OVERDUE') {
        return !!po.isOverdue;
    }

    const status = (po.status || '').toLowerCase();
    if (activeFilter === 'SUBMITTED') {
        return status === 'submitted';
    }
    if (activeFilter === 'APPROVED') {
        return status === 'approved';
    }

    return true;
}

export function buildAutoName(prefix) {
    return `${prefix}-${Date.now()}`;
}

export function buildReceivingWorklist(lines = []) {
    return lines.map((line) => {
        const orderedQty = line.quantity || 0;
        const receivedQty = line.receivedQty || 0;
        const remainingQty = Math.max(orderedQty - receivedQty, 0);
        const isFullyReceived = remainingQty === 0 && orderedQty > 0;

        return {
            ...line,
            orderedQty,
            receivedQty,
            remainingQty,
            isFullyReceived,
            receiveStatusClass: isFullyReceived ? 'tone-approved' : 'tone-pending',
            markReceivedButtonClass: isFullyReceived ? 'btn-received' : ''
        };
    });
}

export function getFilterChipClass(activeFilter, chipFilter) {
    return activeFilter === chipFilter ? 'filter-chip active' : 'filter-chip';
}

export function formatLastRefreshedLabel(lastRefreshedAt) {
    if (!lastRefreshedAt) {
        return 'Not refreshed yet';
    }

    return new Intl.DateTimeFormat(undefined, {
        year: 'numeric',
        month: 'short',
        day: '2-digit',
        hour: '2-digit',
        minute: '2-digit'
    }).format(lastRefreshedAt);
}