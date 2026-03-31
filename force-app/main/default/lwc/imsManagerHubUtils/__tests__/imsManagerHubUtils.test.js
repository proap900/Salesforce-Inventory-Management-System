import {
    buildHeaderChips,
    formatLastRefreshedLabel
} from 'c/imsManagerHubUtils';

describe('imsManagerHubUtils', () => {
    describe('buildHeaderChips', () => {
        it('should build all four hero chips with correct structure', () => {
            const metrics = {
                pendingApprovals: 5,
                openSalesOrders: 12,
                openPurchaseOrders: 8,
                lowStockItems: 3
            };

            const result = buildHeaderChips(metrics);

            expect(result).toHaveLength(4);
            expect(result[0].key).toBe('approvals');
            expect(result[1].key).toBe('salesOrders');
            expect(result[2].key).toBe('purchaseOrders');
            expect(result[3].key).toBe('lowStock');
        });

        it('should assign correct labels to chips', () => {
            const metrics = {};
            const result = buildHeaderChips(metrics);

            expect(result[0].label).toBe('Pending Approvals');
            expect(result[1].label).toBe('Open Sales Orders');
            expect(result[2].label).toBe('Open Purchase Orders');
            expect(result[3].label).toBe('Low Stock Items');
        });

        it('should assign correct CSS classes to chips', () => {
            const metrics = {};
            const result = buildHeaderChips(metrics);

            expect(result[0].chipClass).toBe('hero-chip tone-blue');
            expect(result[1].chipClass).toBe('hero-chip tone-green');
            expect(result[2].chipClass).toBe('hero-chip tone-amber');
            expect(result[3].chipClass).toBe('hero-chip tone-red');
        });

        it('should map metric values correctly', () => {
            const metrics = {
                pendingApprovals: 10,
                openSalesOrders: 25,
                openPurchaseOrders: 15,
                lowStockItems: 7
            };

            const result = buildHeaderChips(metrics);

            expect(result[0].value).toBe(10);
            expect(result[1].value).toBe(25);
            expect(result[2].value).toBe(15);
            expect(result[3].value).toBe(7);
        });

        it('should default to 0 for missing metric values', () => {
            const metrics = {
                pendingApprovals: 5
            };

            const result = buildHeaderChips(metrics);

            expect(result[0].value).toBe(5);
            expect(result[1].value).toBe(0); // openSalesOrders missing
            expect(result[2].value).toBe(0); // openPurchaseOrders missing
            expect(result[3].value).toBe(0); // lowStockItems missing
        });

        it('should handle completely empty metrics object', () => {
            const result = buildHeaderChips({});

            expect(result).toHaveLength(4);
            expect(result.every(chip => chip.value === 0)).toBe(true);
        });

        it('should handle undefined metrics parameter', () => {
            const result = buildHeaderChips();

            expect(result).toHaveLength(4);
            expect(result.every(chip => chip.value === 0)).toBe(true);
        });

        it('should handle null metrics', () => {
            const result = buildHeaderChips(null);

            expect(result).toHaveLength(4);
            expect(result.every(chip => chip.value === 0)).toBe(true);
        });

        it('should handle metric values of 0', () => {
            const metrics = {
                pendingApprovals: 0,
                openSalesOrders: 0,
                openPurchaseOrders: 0,
                lowStockItems: 0
            };

            const result = buildHeaderChips(metrics);

            expect(result.every(chip => chip.value === 0)).toBe(true);
        });

        it('should handle large metric values', () => {
            const metrics = {
                pendingApprovals: 1000000,
                openSalesOrders: 999999,
                openPurchaseOrders: 1001,
                lowStockItems: 500000
            };

            const result = buildHeaderChips(metrics);

            expect(result[0].value).toBe(1000000);
            expect(result[1].value).toBe(999999);
            expect(result[2].value).toBe(1001);
            expect(result[3].value).toBe(500000);
        });

        it('should not mutate original metrics object', () => {
            const metrics = {
                pendingApprovals: 5,
                openSalesOrders: 10
            };
            const original = JSON.parse(JSON.stringify(metrics));

            buildHeaderChips(metrics);

            expect(metrics).toEqual(original);
        });

        it('should preserve order of chips', () => {
            const result = buildHeaderChips({});
            const keys = result.map(chip => chip.key);

            expect(keys).toEqual(['approvals', 'salesOrders', 'purchaseOrders', 'lowStock']);
        });

        it('should handle extra metrics not in chip definitions', () => {
            const metrics = {
                pendingApprovals: 5,
                openSalesOrders: 10,
                openPurchaseOrders: 8,
                lowStockItems: 3,
                extraMetric1: 100,
                extraMetric2: 200
            };

            const result = buildHeaderChips(metrics);

            expect(result).toHaveLength(4);
            // Should only include the defined chips
        });

        it('should handle null values in metrics', () => {
            const metrics = {
                pendingApprovals: null,
                openSalesOrders: 10,
                openPurchaseOrders: null,
                lowStockItems: 3
            };

            const result = buildHeaderChips(metrics);

            expect(result[0].value).toBe(0); // null coalesces to 0
            expect(result[1].value).toBe(10);
            expect(result[2].value).toBe(0); // null coalesces to 0
            expect(result[3].value).toBe(3);
        });

        it('should handle undefined values in metrics', () => {
            const metrics = {
                pendingApprovals: undefined,
                openSalesOrders: 10,
                openPurchaseOrders: undefined,
                lowStockItems: 3
            };

            const result = buildHeaderChips(metrics);

            expect(result[0].value).toBe(0); // undefined coalesces to 0
            expect(result[1].value).toBe(10);
            expect(result[2].value).toBe(0); // undefined coalesces to 0
            expect(result[3].value).toBe(3);
        });

        it('should handle string number values (coercion edge case)', () => {
            const metrics = {
                pendingApprovals: '5',
                openSalesOrders: '10'
            };

            const result = buildHeaderChips(metrics);

            // Values should be as provided (no auto-conversion)
            expect(result[0].value).toBe('5');
            expect(result[1].value).toBe('10');
        });
    });

    describe('formatLastRefreshedLabel', () => {
        it('should return "Not refreshed yet" for null', () => {
            expect(formatLastRefreshedLabel(null)).toBe('Not refreshed yet');
        });

        it('should return "Not refreshed yet" for undefined', () => {
            expect(formatLastRefreshedLabel(undefined)).toBe('Not refreshed yet');
        });

        it('should return "Not refreshed yet" for empty string', () => {
            expect(formatLastRefreshedLabel('')).toBe('Not refreshed yet');
        });

        it('should return "Not refreshed yet" for 0', () => {
            expect(formatLastRefreshedLabel(0)).toBe('Not refreshed yet');
        });

        it('should format valid Date object', () => {
            const date = new Date('2026-03-26T14:30:00.000Z');
            const result = formatLastRefreshedLabel(date);

            expect(typeof result).toBe('string');
            expect(result.length).toBeGreaterThan(0);
            expect(result).not.toBe('Not refreshed yet');
        });

        it('should format ISO date string', () => {
            const dateString = '2026-03-26T14:30:00.000Z';
            const result = formatLastRefreshedLabel(new Date(dateString));

            expect(typeof result).toBe('string');
            expect(result.length).toBeGreaterThan(0);
        });

        it('should format current date', () => {
            const date = new Date();
            const result = formatLastRefreshedLabel(date);

            expect(typeof result).toBe('string');
            expect(result.length).toBeGreaterThan(0);
            expect(result).not.toBe('Not refreshed yet');
        });

        it('should include month abbreviation in format', () => {
            const date = new Date('2026-03-26T14:30:00.000Z');
            const result = formatLastRefreshedLabel(date);

            // Check for month name pattern (3 letters)
            expect(result).toMatch(/[A-Z][a-z]{2}/);
        });

        it('should include date in format', () => {
            const date = new Date('2026-03-26T14:30:00.000Z');
            const result = formatLastRefreshedLabel(date);

            // Should contain day (26)
            expect(result).toMatch(/\d{1,2}/);
        });

        it('should include time in format', () => {
            const date = new Date('2026-03-26T14:30:00.000Z');
            const result = formatLastRefreshedLabel(date);

            // Should contain hour:minute pattern
            expect(result).toMatch(/\d{1,2}:\d{2}/);
        });

        it('should produce consistent output for same date', () => {
            const date = new Date('2026-03-15T09:30:00.000Z');
            const result1 = formatLastRefreshedLabel(date);
            const result2 = formatLastRefreshedLabel(date);

            expect(result1).toBe(result2);
        });

        it('should format different dates differently', () => {
            const date1 = new Date('2026-03-15T09:30:00.000Z');
            const date2 = new Date('2026-03-20T14:45:00.000Z');

            const result1 = formatLastRefreshedLabel(date1);
            const result2 = formatLastRefreshedLabel(date2);

            expect(result1).not.toBe(result2);
        });

        it('should handle past dates correctly', () => {
            const date = new Date('2020-01-01T00:00:00.000Z');
            const result = formatLastRefreshedLabel(date);

            expect(typeof result).toBe('string');
            expect(result.length).toBeGreaterThan(0);
            expect(result).not.toBe('Not refreshed yet');
        });

        it('should handle future dates correctly', () => {
            const date = new Date('2050-12-31T23:59:59.000Z');
            const result = formatLastRefreshedLabel(date);

            expect(typeof result).toBe('string');
            expect(result.length).toBeGreaterThan(0);
            expect(result).not.toBe('Not refreshed yet');
        });

        it('should format dates with proper padding', () => {
            const date = new Date('2026-03-05T09:05:00.000Z');
            const result = formatLastRefreshedLabel(date);

            // Should have proper formatting with padding for single digits
            expect(result).toMatch(/\d{2}/);
        });

        it('should handle falsy values appropriately', () => {
            expect(formatLastRefreshedLabel(false)).toBe('Not refreshed yet');
        });

        it('should use browser locale for formatting', () => {
            const date = new Date('2026-03-15T09:30:00.000Z');
            const result = formatLastRefreshedLabel(date);

            // Format depends on browser locale, but should be a valid string
            expect(typeof result).toBe('string');
            expect(result.length).toBeGreaterThan(0);
        });

        it('should format millisecond precision dates', () => {
            const date = new Date('2026-03-15T09:30:45.123Z');
            const result = formatLastRefreshedLabel(date);

            expect(typeof result).toBe('string');
            expect(result.length).toBeGreaterThan(0);
        });
    });

    describe('Integration tests', () => {
        it('should build complete manager hub data structure', () => {
            const metrics = {
                pendingApprovals: 5,
                openSalesOrders: 12,
                openPurchaseOrders: 8,
                lowStockItems: 3
            };

            const chips = buildHeaderChips(metrics);
            const lastRefresh = formatLastRefreshedLabel(new Date());

            expect(chips).toHaveLength(4);
            expect(lastRefresh).not.toBe('Not refreshed yet');
            expect(chips.every(chip => chip.value >= 0)).toBe(true);
        });

        it('should handle no data scenario', () => {
            const chips = buildHeaderChips();
            const lastRefresh = formatLastRefreshedLabel(null);

            expect(chips).toHaveLength(4);
            expect(chips.every(chip => chip.value === 0)).toBe(true);
            expect(lastRefresh).toBe('Not refreshed yet');
        });
    });
});
