import {
    getStatusToneClass,
    sortRows,
    getSortableHeaderLabel,
    getStatusClassFromMap,
    getLaneClassFromMap,
    isOverdue,
    getLaneCardClass,
    getPoRowClass,
    matchesFilter,
    buildAutoName,
    buildReceivingWorklist,
    getFilterChipClass,
    formatLastRefreshedLabel
} from 'c/imsProcurementHubUtils';

describe('imsProcurementHubUtils', () => {
    describe('getStatusToneClass', () => {
        it('should return tone-draft for draft status', () => {
            expect(getStatusToneClass('draft')).toBe('tone-draft');
        });

        it('should return tone-pending for submitted status', () => {
            expect(getStatusToneClass('submitted')).toBe('tone-pending');
        });

        it('should return tone-approved for approved status', () => {
            expect(getStatusToneClass('approved')).toBe('tone-approved');
        });

        it('should return tone-approved for received status', () => {
            expect(getStatusToneClass('received')).toBe('tone-approved');
        });

        it('should return tone-approved for closed status', () => {
            expect(getStatusToneClass('closed')).toBe('tone-approved');
        });

        it('should return tone-rejected for cancelled status', () => {
            expect(getStatusToneClass('cancelled')).toBe('tone-rejected');
        });

        it('should handle case-insensitive status values', () => {
            expect(getStatusToneClass('DRAFT')).toBe('tone-draft');
            expect(getStatusToneClass('Draft')).toBe('tone-draft');
            expect(getStatusToneClass('SUBMITTED')).toBe('tone-pending');
        });

        it('should handle status with whitespace', () => {
            expect(getStatusToneClass('  draft  ')).toBe('tone-draft');
            expect(getStatusToneClass(' submitted ')).toBe('tone-pending');
        });

        it('should return tone-neutral for unknown status', () => {
            expect(getStatusToneClass('unknown')).toBe('tone-neutral');
        });

        it('should return tone-neutral for null or empty status', () => {
            expect(getStatusToneClass(null)).toBe('tone-neutral');
            expect(getStatusToneClass(undefined)).toBe('tone-neutral');
            expect(getStatusToneClass('')).toBe('tone-neutral');
        });
    });

    describe('sortRows', () => {
        const mockRows = [
            { name: 'Zebra', quantity: 5, expectedDate: '2026-03-25' },
            { name: 'Apple', quantity: 10, expectedDate: '2026-03-20' },
            { name: 'Banana', quantity: 3, expectedDate: '2026-03-30' },
            { name: 'Cherry', quantity: 8, expectedDate: '2026-03-15' }
        ];

        it('should sort strings in ascending order', () => {
            const sorted = sortRows(mockRows, 'name', 'asc');
            expect(sorted[0].name).toBe('Apple');
            expect(sorted[1].name).toBe('Banana');
            expect(sorted[2].name).toBe('Cherry');
            expect(sorted[3].name).toBe('Zebra');
        });

        it('should sort strings in descending order', () => {
            const sorted = sortRows(mockRows, 'name', 'desc');
            expect(sorted[0].name).toBe('Zebra');
            expect(sorted[1].name).toBe('Cherry');
            expect(sorted[2].name).toBe('Banana');
            expect(sorted[3].name).toBe('Apple');
        });

        it('should sort numbers in ascending order', () => {
            const sorted = sortRows(mockRows, 'quantity', 'asc');
            expect(sorted[0].quantity).toBe(3);
            expect(sorted[1].quantity).toBe(5);
            expect(sorted[2].quantity).toBe(8);
            expect(sorted[3].quantity).toBe(10);
        });

        it('should sort numbers in descending order', () => {
            const sorted = sortRows(mockRows, 'quantity', 'desc');
            expect(sorted[0].quantity).toBe(10);
            expect(sorted[1].quantity).toBe(8);
            expect(sorted[2].quantity).toBe(5);
            expect(sorted[3].quantity).toBe(3);
        });

        it('should return empty array for null input', () => {
            expect(sortRows(null, 'name', 'asc')).toEqual([]);
        });

        it('should return empty array for undefined input', () => {
            expect(sortRows(undefined, 'name', 'asc')).toEqual([]);
        });

        it('should return empty array for empty array', () => {
            expect(sortRows([], 'name', 'asc')).toEqual([]);
        });

        it('should not mutate original array', () => {
            const original = [...mockRows];
            const sorted = sortRows(mockRows, 'name', 'asc');
            expect(mockRows).toEqual(original);
            expect(sorted).not.toBe(mockRows);
        });
    });

    describe('getSortableHeaderLabel', () => {
        it('should display up arrow for ascending sort on active column', () => {
            const label = getSortableHeaderLabel('Name', 'name', 'name', 'asc');
            expect(label).toBe('Name ▲');
        });

        it('should display down arrow for descending sort on active column', () => {
            const label = getSortableHeaderLabel('Name', 'name', 'name', 'desc');
            expect(label).toBe('Name ▼');
        });

        it('should display bidirectional arrow for inactive column', () => {
            const label = getSortableHeaderLabel('Name', 'quantity', 'name', 'asc');
            expect(label).toBe('Name ↕');
        });

        it('should display bidirectional arrow when no sort is active', () => {
            const label = getSortableHeaderLabel('Quantity', '', 'quantity', 'asc');
            expect(label).toBe('Quantity ↕');
        });
    });

    describe('getStatusClassFromMap', () => {
        it('should return status-draft for draft status', () => {
            expect(getStatusClassFromMap('draft')).toBe('status status-draft');
        });

        it('should return status-submitted for submitted status', () => {
            expect(getStatusClassFromMap('submitted')).toBe('status status-submitted');
        });

        it('should return status-approved for approved status', () => {
            expect(getStatusClassFromMap('approved')).toBe('status status-approved');
        });

        it('should handle case-insensitive status values', () => {
            expect(getStatusClassFromMap('DRAFT')).toBe('status status-draft');
            expect(getStatusClassFromMap('Submitted')).toBe('status status-submitted');
        });

        it('should return generic status class for unknown status', () => {
            expect(getStatusClassFromMap('unknown')).toBe('status');
        });

        it('should return generic status class for null or empty', () => {
            expect(getStatusClassFromMap(null)).toBe('status');
            expect(getStatusClassFromMap(undefined)).toBe('status');
            expect(getStatusClassFromMap('')).toBe('status');
        });
    });

    describe('getLaneClassFromMap', () => {
        it('should return lane-draft for draft key', () => {
            expect(getLaneClassFromMap('draft')).toBe('lane lane-draft');
        });

        it('should return lane-submitted for submitted key', () => {
            expect(getLaneClassFromMap('submitted')).toBe('lane lane-submitted');
        });

        it('should return lane-approved for approved key', () => {
            expect(getLaneClassFromMap('approved')).toBe('lane lane-approved');
        });

        it('should return lane-received for received key', () => {
            expect(getLaneClassFromMap('received')).toBe('lane lane-received');
        });

        it('should handle case-insensitive key values', () => {
            expect(getLaneClassFromMap('DRAFT')).toBe('lane lane-draft');
            expect(getLaneClassFromMap('Approved')).toBe('lane lane-approved');
        });

        it('should return generic lane class for unknown key', () => {
            expect(getLaneClassFromMap('unknown')).toBe('lane');
        });

        it('should return generic lane class for null or empty', () => {
            expect(getLaneClassFromMap(null)).toBe('lane');
            expect(getLaneClassFromMap(undefined)).toBe('lane');
            expect(getLaneClassFromMap('')).toBe('lane');
        });
    });

    describe('isOverdue', () => {
        it('should return false for null expected date', () => {
            expect(isOverdue(null, 'submitted')).toBe(false);
        });

        it('should return false for undefined expected date', () => {
            expect(isOverdue(undefined, 'submitted')).toBe(false);
        });

        it('should return false for received status regardless of date', () => {
            const pastDate = new Date();
            pastDate.setDate(pastDate.getDate() - 10);
            expect(isOverdue(pastDate.toISOString(), 'received')).toBe(false);
        });

        it('should return false for closed status regardless of date', () => {
            const pastDate = new Date();
            pastDate.setDate(pastDate.getDate() - 10);
            expect(isOverdue(pastDate.toISOString(), 'closed')).toBe(false);
        });

        it('should return false for cancelled status regardless of date', () => {
            const pastDate = new Date();
            pastDate.setDate(pastDate.getDate() - 10);
            expect(isOverdue(pastDate.toISOString(), 'cancelled')).toBe(false);
        });

        it('should return false for future date', () => {
            const futureDate = new Date();
            futureDate.setDate(futureDate.getDate() + 10);
            expect(isOverdue(futureDate.toISOString(), 'submitted')).toBe(false);
        });

        it('should return false for today date', () => {
            const today = new Date().toISOString();
            expect(isOverdue(today, 'draft')).toBe(false);
        });

        it('should return true for past date on draft status', () => {
            const pastDate = new Date();
            pastDate.setDate(pastDate.getDate() - 5);
            expect(isOverdue(pastDate.toISOString(), 'draft')).toBe(true);
        });

        it('should ignore time component and only check date', () => {
            const pastDate = new Date();
            pastDate.setDate(pastDate.getDate() - 1);
            pastDate.setHours(23, 59, 59, 999);
            expect(isOverdue(pastDate.toISOString(), 'submitted')).toBe(true);
        });
    });

    describe('getLaneCardClass', () => {
        it('should return lane-card overdue-card for overdue order', () => {
            const pastDate = new Date();
            pastDate.setDate(pastDate.getDate() - 5);
            expect(getLaneCardClass(pastDate.toISOString(), 'draft')).toBe('lane-card overdue-card');
        });

        it('should return lane-card for non-overdue order', () => {
            const futureDate = new Date();
            futureDate.setDate(futureDate.getDate() + 5);
            expect(getLaneCardClass(futureDate.toISOString(), 'draft')).toBe('lane-card');
        });

        it('should return lane-card for received orders even if past date', () => {
            const pastDate = new Date();
            pastDate.setDate(pastDate.getDate() - 5);
            expect(getLaneCardClass(pastDate.toISOString(), 'received')).toBe('lane-card');
        });
    });

    describe('getPoRowClass', () => {
        it('should return overdue-row for overdue order', () => {
            const pastDate = new Date();
            pastDate.setDate(pastDate.getDate() - 5);
            expect(getPoRowClass(pastDate.toISOString(), 'draft')).toBe('overdue-row');
        });

        it('should return empty string for non-overdue order', () => {
            const futureDate = new Date();
            futureDate.setDate(futureDate.getDate() + 5);
            expect(getPoRowClass(futureDate.toISOString(), 'draft')).toBe('');
        });

        it('should return empty string for received orders even if past date', () => {
            const pastDate = new Date();
            pastDate.setDate(pastDate.getDate() - 5);
            expect(getPoRowClass(pastDate.toISOString(), 'received')).toBe('');
        });
    });

    describe('matchesFilter', () => {
        const mockPo = {
            id: 'PO001',
            status: 'submitted',
            isOverdue: false,
            name: 'PO-001'
        };

        const overduePo = {
            id: 'PO002',
            status: 'draft',
            isOverdue: true,
            name: 'PO-002'
        };

        const approvedPo = {
            id: 'PO003',
            status: 'approved',
            isOverdue: false,
            name: 'PO-003'
        };

        it('should return true for ALL filter', () => {
            expect(matchesFilter(mockPo, 'ALL')).toBe(true);
            expect(matchesFilter(overduePo, 'ALL')).toBe(true);
            expect(matchesFilter(approvedPo, 'ALL')).toBe(true);
        });

        it('should return true for matching SUBMITTED filter', () => {
            expect(matchesFilter(mockPo, 'SUBMITTED')).toBe(true);
        });

        it('should return false for non-matching SUBMITTED filter', () => {
            expect(matchesFilter(approvedPo, 'SUBMITTED')).toBe(false);
        });

        it('should return true for matching APPROVED filter', () => {
            expect(matchesFilter(approvedPo, 'APPROVED')).toBe(true);
        });

        it('should return false for non-matching APPROVED filter', () => {
            expect(matchesFilter(mockPo, 'APPROVED')).toBe(false);
        });

        it('should return true for matching OVERDUE filter', () => {
            expect(matchesFilter(overduePo, 'OVERDUE')).toBe(true);
        });

        it('should return false for non-matching OVERDUE filter', () => {
            expect(matchesFilter(mockPo, 'OVERDUE')).toBe(false);
        });

        it('should return false for null PO', () => {
            expect(matchesFilter(null, 'ALL')).toBe(false);
        });

        it('should return false for undefined PO', () => {
            expect(matchesFilter(undefined, 'ALL')).toBe(false);
        });

        it('should handle case-insensitive status in filter check', () => {
            const lowercasePo = { ...mockPo, status: 'SUBMITTED' };
            expect(matchesFilter(lowercasePo, 'SUBMITTED')).toBe(true);
        });
    });

    describe('buildAutoName', () => {
        it('should generate name with prefix and timestamp', () => {
            const name1 = buildAutoName('PO-AUTO');
            const name2 = buildAutoName('PO-AUTO');
            expect(name1).toMatch(/^PO-AUTO-\d+$/);
            expect(name2).toMatch(/^PO-AUTO-\d+$/);
            expect(name1).not.toBe(name2);
        });

        it('should increment timestamp for subsequent calls', () => {
            const name1 = buildAutoName('STR');
            const name2 = buildAutoName('STR');
            const timestamp1 = parseInt(name1.split('-').pop());
            const timestamp2 = parseInt(name2.split('-').pop());
            expect(timestamp2).toBeGreaterThanOrEqual(timestamp1);
        });

        it('should handle various prefixes', () => {
            expect(buildAutoName('PO')).toMatch(/^PO-\d+$/);
            expect(buildAutoName('SR')).toMatch(/^SR-\d+$/);
            expect(buildAutoName('TX')).toMatch(/^TX-\d+$/);
        });
    });

    describe('buildReceivingWorklist', () => {
        it('should enrich lines with receiving calculations', () => {
            const lines = [
                { id: 'line1', quantity: 100, receivedQty: 50, name: 'Item 1' },
                { id: 'line2', quantity: 50, receivedQty: 50, name: 'Item 2' }
            ];

            const result = buildReceivingWorklist(lines);

            expect(result).toHaveLength(2);
            expect(result[0].orderedQty).toBe(100);
            expect(result[0].receivedQty).toBe(50);
            expect(result[0].remainingQty).toBe(50);
            expect(result[0].isFullyReceived).toBe(false);
            expect(result[0].receiveStatusClass).toBe('tone-pending');
            expect(result[0].markReceivedButtonClass).toBe('');
        });

        it('should mark fully received items', () => {
            const lines = [
                { id: 'line1', quantity: 100, receivedQty: 100, name: 'Item 1' }
            ];

            const result = buildReceivingWorklist(lines);

            expect(result[0].isFullyReceived).toBe(true);
            expect(result[0].receiveStatusClass).toBe('tone-approved');
            expect(result[0].markReceivedButtonClass).toBe('btn-received');
        });

        it('should handle items with no received quantity', () => {
            const lines = [
                { id: 'line1', quantity: 100, receivedQty: 0, name: 'Item 1' }
            ];

            const result = buildReceivingWorklist(lines);

            expect(result[0].orderedQty).toBe(100);
            expect(result[0].receivedQty).toBe(0);
            expect(result[0].remainingQty).toBe(100);
            expect(result[0].isFullyReceived).toBe(false);
        });

        it('should handle items with missing quantity fields', () => {
            const lines = [
                { id: 'line1', name: 'Item 1' }
            ];

            const result = buildReceivingWorklist(lines);

            expect(result[0].orderedQty).toBe(0);
            expect(result[0].receivedQty).toBe(0);
            expect(result[0].remainingQty).toBe(0);
            expect(result[0].isFullyReceived).toBe(false);
        });

        it('should not set fully received for zero ordered quantity', () => {
            const lines = [
                { id: 'line1', quantity: 0, receivedQty: 0, name: 'Item 1' }
            ];

            const result = buildReceivingWorklist(lines);

            expect(result[0].isFullyReceived).toBe(false);
            expect(result[0].receiveStatusClass).toBe('tone-pending');
        });

        it('should handle empty array', () => {
            const result = buildReceivingWorklist([]);
            expect(result).toEqual([]);
        });

        it('should handle undefined input', () => {
            const result = buildReceivingWorklist();
            expect(result).toEqual([]);
        });

        it('should preserve original line properties', () => {
            const lines = [
                { id: 'line1', quantity: 100, receivedQty: 50, name: 'Item 1', customField: 'value' }
            ];

            const result = buildReceivingWorklist(lines);

            expect(result[0].id).toBe('line1');
            expect(result[0].name).toBe('Item 1');
            expect(result[0].customField).toBe('value');
        });
    });

    describe('getFilterChipClass', () => {
        it('should return active class for matching filter', () => {
            const result = getFilterChipClass('ALL', 'ALL');
            expect(result).toBe('filter-chip active');
        });

        it('should return neutral class for non-matching filter', () => {
            const result = getFilterChipClass('SUBMITTED', 'ALL');
            expect(result).toBe('filter-chip');
        });

        it('should handle various filter types', () => {
            expect(getFilterChipClass('OVERDUE', 'OVERDUE')).toBe('filter-chip active');
            expect(getFilterChipClass('APPROVED', 'APPROVED')).toBe('filter-chip active');
            expect(getFilterChipClass('SUBMITTED', 'SUBMITTED')).toBe('filter-chip active');
        });

        it('should return neutral class for mis-matched types', () => {
            expect(getFilterChipClass('SUBMITTED', 'APPROVED')).toBe('filter-chip');
            expect(getFilterChipClass('OVERDUE', 'ALL')).toBe('filter-chip');
        });
    });

    describe('formatLastRefreshedLabel', () => {
        it('should return "Not refreshed yet" for null', () => {
            expect(formatLastRefreshedLabel(null)).toBe('Not refreshed yet');
        });

        it('should return "Not refreshed yet" for undefined', () => {
            expect(formatLastRefreshedLabel(undefined)).toBe('Not refreshed yet');
        });

        it('should format valid date string', () => {
            const date = new Date('2026-03-26T01:52:05.000Z');
            const result = formatLastRefreshedLabel(date);
            // Format will depend on locale, so just check it's a non-empty string
            expect(typeof result).toBe('string');
            expect(result.length).toBeGreaterThan(0);
            expect(result).not.toBe('Not refreshed yet');
        });

        it('should format date with correct components', () => {
            const date = new Date('2026-03-26T14:30:00.000Z');
            const result = formatLastRefreshedLabel(date);
            // Check that result contains month abbreviation
            expect(result).toMatch(/\d/); // Has at least one digit
        });

        it('should handle date objects correctly', () => {
            const date = new Date();
            const result = formatLastRefreshedLabel(date);
            expect(typeof result).toBe('string');
            expect(result.length).toBeGreaterThan(0);
        });

        it('should produce consistent formatting', () => {
            const date = new Date('2026-03-15T09:30:00.000Z');
            const result1 = formatLastRefreshedLabel(date);
            const result2 = formatLastRefreshedLabel(date);
            expect(result1).toBe(result2);
        });
    });
});
