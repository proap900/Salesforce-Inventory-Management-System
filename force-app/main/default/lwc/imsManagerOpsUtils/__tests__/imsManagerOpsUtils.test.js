import {
    getHeaderLabel,
    sortRows,
    getStatusToneClass,
    PROCUREMENT_STATUS_TONE_MAP,
    SALES_STATUS_TONE_MAP
} from 'c/imsManagerOpsUtils';

describe('imsManagerOpsUtils', () => {
    describe('PROCUREMENT_STATUS_TONE_MAP constants', () => {
        it('should have all required procurement status mappings', () => {
            expect(PROCUREMENT_STATUS_TONE_MAP.draft).toBe('tone-draft');
            expect(PROCUREMENT_STATUS_TONE_MAP.submitted).toBe('tone-pending');
            expect(PROCUREMENT_STATUS_TONE_MAP.approved).toBe('tone-approved');
            expect(PROCUREMENT_STATUS_TONE_MAP.received).toBe('tone-approved');
            expect(PROCUREMENT_STATUS_TONE_MAP.closed).toBe('tone-approved');
            expect(PROCUREMENT_STATUS_TONE_MAP.cancelled).toBe('tone-rejected');
        });

        it('should map completion statuses to approved', () => {
            expect(PROCUREMENT_STATUS_TONE_MAP.received).toBe('tone-approved');
            expect(PROCUREMENT_STATUS_TONE_MAP.closed).toBe('tone-approved');
        });
    });

    describe('SALES_STATUS_TONE_MAP constants', () => {
        it('should have all required sales status mappings', () => {
            expect(SALES_STATUS_TONE_MAP.draft).toBe('tone-draft');
            expect(SALES_STATUS_TONE_MAP.confirmed).toBe('tone-pending');
            expect(SALES_STATUS_TONE_MAP.fulfilled).toBe('tone-approved');
            expect(SALES_STATUS_TONE_MAP.partiallyfulfilled).toBe('tone-pending');
            expect(SALES_STATUS_TONE_MAP.cancelled).toBe('tone-rejected');
        });

        it('should differentiate fulfilled and partially fulfilled statuses', () => {
            expect(SALES_STATUS_TONE_MAP.fulfilled).toBe('tone-approved');
            expect(SALES_STATUS_TONE_MAP.partiallyfulfilled).toBe('tone-pending');
        });
    });

    describe('sortRows', () => {
        const mockRows = [
            { name: 'Zulu Inc', amount: 5000, date: '2026-03-20' },
            { name: 'Apple Corp', amount: 10000, date: '2026-01-15' },
            { name: 'Banana Ltd', amount: 3000, date: '2026-02-28' },
            { name: 'Cherry & Co', amount: 8000, date: '2026-03-10' }
        ];

        describe('string sorting', () => {
            it('should sort strings in ascending order', () => {
                const result = sortRows(mockRows, 'name', 'asc');
                expect(result[0].name).toBe('Apple Corp');
                expect(result[1].name).toBe('Banana Ltd');
                expect(result[2].name).toBe('Cherry & Co');
                expect(result[3].name).toBe('Zulu Inc');
            });

            it('should sort strings in descending order', () => {
                const result = sortRows(mockRows, 'name', 'desc');
                expect(result[0].name).toBe('Zulu Inc');
                expect(result[1].name).toBe('Cherry & Co');
                expect(result[2].name).toBe('Banana Ltd');
                expect(result[3].name).toBe('Apple Corp');
            });

            it('should be case-insensitive', () => {
                const rows = [
                    { id: 'a', name: 'zulu' },
                    { id: 'b', name: 'Apple' },
                    { id: 'c', name: 'BANANA' }
                ];
                const result = sortRows(rows, 'name', 'asc');
                expect(result[0].name).toBe('Apple');
                expect(result[1].name).toBe('BANANA');
                expect(result[2].name).toBe('zulu');
            });
        });

        describe('numeric sorting', () => {
            it('should sort numbers in ascending order', () => {
                const result = sortRows(mockRows, 'amount', 'asc');
                expect(result[0].amount).toBe(3000);
                expect(result[1].amount).toBe(5000);
                expect(result[2].amount).toBe(8000);
                expect(result[3].amount).toBe(10000);
            });

            it('should sort numbers in descending order', () => {
                const result = sortRows(mockRows, 'amount', 'desc');
                expect(result[0].amount).toBe(10000);
                expect(result[1].amount).toBe(8000);
                expect(result[2].amount).toBe(5000);
                expect(result[3].amount).toBe(3000);
            });

            it('should handle mixed number types', () => {
                const rows = [
                    { id: 'a', value: 100 },
                    { id: 'b', value: '50' },
                    { id: 'c', value: 75 }
                ];
                const result = sortRows(rows, 'value', 'asc');
                expect(result[0].value).toBe('50');
                expect(result[1].value).toBe(75);
                expect(result[2].value).toBe(100);
            });
        });

        describe('edge cases', () => {
            it('should return empty array for null input', () => {
                const result = sortRows(null, 'name', 'asc');
                expect(result).toEqual([]);
            });

            it('should return empty array for undefined input', () => {
                const result = sortRows(undefined, 'name', 'asc');
                expect(result).toEqual([]);
            });

            it('should return empty array as-is', () => {
                const result = sortRows([], 'name', 'asc');
                expect(result).toEqual([]);
            });

            it('should not mutate original array', () => {
                const original = JSON.parse(JSON.stringify(mockRows));
                sortRows(mockRows, 'name', 'asc');
                expect(mockRows).toEqual(original);
            });

            it('should handle rows with missing sort field', () => {
                const rows = [
                    { id: 'a', name: 'Product A', amount: 100 },
                    { id: 'b', amount: 200 },
                    { id: 'c', name: 'Product C', amount: 150 }
                ];
                const result = sortRows(rows, 'name', 'asc');
                expect(result).toHaveLength(3);
            });

            it('should handle rows with null sort field', () => {
                const rows = [
                    { id: 'a', name: 'Product A' },
                    { id: 'b', name: null },
                    { id: 'c', name: 'Product C' }
                ];
                const result = sortRows(rows, 'name', 'asc');
                expect(result).toHaveLength(3);
            });

            it('should handle mixed null and values', () => {
                const rows = [
                    { id: 'a', value: 100 },
                    { id: 'b', value: null },
                    { id: 'c', value: 50 }
                ];
                const result = sortRows(rows, 'value', 'asc');
                expect(result).toHaveLength(3);
            });
        });
    });

    describe('getHeaderLabel', () => {
        it('should display up arrow for ascending sort on active column', () => {
            const label = getHeaderLabel('Name', 'name', 'name', 'asc');
            expect(label).toBe('Name ▲');
        });

        it('should display down arrow for descending sort on active column', () => {
            const label = getHeaderLabel('Amount', 'amount', 'amount', 'desc');
            expect(label).toBe('Amount ▼');
        });

        it('should display bidirectional arrow for inactive column', () => {
            const label = getHeaderLabel('Name', 'name', 'amount', 'asc');
            expect(label).toBe('Name ↕');
        });

        it('should display bidirectional arrow when fields do not match', () => {
            const label = getHeaderLabel('Date', 'date', 'name', 'desc');
            expect(label).toBe('Date ↕');
        });

        it('should handle various column names', () => {
            expect(getHeaderLabel('SKU Code', 'sku', 'sku', 'asc')).toBe('SKU Code ▲');
            expect(getHeaderLabel('Total Amount', 'total', 'total', 'desc')).toBe('Total Amount ▼');
            expect(getHeaderLabel('Status', 'status', 'date', 'asc')).toBe('Status ↕');
        });

        it('should preserve base label exactly', () => {
            expect(getHeaderLabel('A B C', 'field1', 'field1', 'asc')).toContain('A B C');
            expect(getHeaderLabel('  Spaces  ', 'field', 'field', 'asc')).toContain('  Spaces  ');
        });
    });

    describe('getStatusToneClass', () => {
        describe('with procurement status map', () => {
            it('should map draft status', () => {
                const result = getStatusToneClass('draft', PROCUREMENT_STATUS_TONE_MAP);
                expect(result).toBe('tone-draft');
            });

            it('should map submitted status', () => {
                const result = getStatusToneClass('submitted', PROCUREMENT_STATUS_TONE_MAP);
                expect(result).toBe('tone-pending');
            });

            it('should map approved status', () => {
                const result = getStatusToneClass('approved', PROCUREMENT_STATUS_TONE_MAP);
                expect(result).toBe('tone-approved');
            });

            it('should map received status', () => {
                const result = getStatusToneClass('received', PROCUREMENT_STATUS_TONE_MAP);
                expect(result).toBe('tone-approved');
            });

            it('should map cancelled status', () => {
                const result = getStatusToneClass('cancelled', PROCUREMENT_STATUS_TONE_MAP);
                expect(result).toBe('tone-rejected');
            });
        });

        describe('with sales status map', () => {
            it('should map confirmed status', () => {
                const result = getStatusToneClass('confirmed', SALES_STATUS_TONE_MAP);
                expect(result).toBe('tone-pending');
            });

            it('should map fulfilled status', () => {
                const result = getStatusToneClass('fulfilled', SALES_STATUS_TONE_MAP);
                expect(result).toBe('tone-approved');
            });

            it('should map partially fulfilled status', () => {
                const result = getStatusToneClass('partiallyfulfilled', SALES_STATUS_TONE_MAP);
                expect(result).toBe('tone-pending');
            });
        });

        describe('case handling', () => {
            it('should handle uppercase status values', () => {
                const result = getStatusToneClass('DRAFT', PROCUREMENT_STATUS_TONE_MAP);
                expect(result).toBe('tone-draft');
            });

            it('should handle mixed case status values', () => {
                const result = getStatusToneClass('Submitted', PROCUREMENT_STATUS_TONE_MAP);
                expect(result).toBe('tone-pending');
            });

            it('should handle status with special characters', () => {
                const result = getStatusToneClass('Draft-Ready', PROCUREMENT_STATUS_TONE_MAP);
                expect(result).toBe('tone-draft');
            });

            it('should handle status with spaces', () => {
                const result = getStatusToneClass('Draft Status', PROCUREMENT_STATUS_TONE_MAP);
                expect(result).toBe('tone-draft');
            });
        });

        describe('unknown status handling', () => {
            it('should return tone-neutral for unmapped status', () => {
                const result = getStatusToneClass('unknown', PROCUREMENT_STATUS_TONE_MAP);
                expect(result).toBe('tone-neutral');
            });

            it('should return tone-neutral for null status', () => {
                const result = getStatusToneClass(null, PROCUREMENT_STATUS_TONE_MAP);
                expect(result).toBe('tone-neutral');
            });

            it('should return tone-neutral for undefined status', () => {
                const result = getStatusToneClass(undefined, PROCUREMENT_STATUS_TONE_MAP);
                expect(result).toBe('tone-neutral');
            });

            it('should return tone-neutral for empty string', () => {
                const result = getStatusToneClass('', PROCUREMENT_STATUS_TONE_MAP);
                expect(result).toBe('tone-neutral');
            });
        });

        describe('status normalization', () => {
            it('should normalize status by removing special characters', () => {
                const result = getStatusToneClass('partial-ly-fulfilled', SALES_STATUS_TONE_MAP);
                // After removing special chars, becomes 'partiallyfulfilled'
                expect(result).toBe('tone-pending');
            });

            it('should handle numeric characters in status', () => {
                const result = getStatusToneClass('draft123', PROCUREMENT_STATUS_TONE_MAP);
                // After removing numeric chars, becomes 'draft'
                expect(result).toBe('tone-draft');
            });

            it('should handle multiple spaces in status', () => {
                const result = getStatusToneClass('sub  mitted', PROCUREMENT_STATUS_TONE_MAP);
                // After normalization
                expect(result).toBe('tone-neutral'); // 'submitted' with spaces won't match exactly
            });
        });

        describe('custom status maps', () => {
            it('should work with custom status maps', () => {
                const customMap = {
                    'pending': 'tone-pending',
                    'done': 'tone-approved',
                    'blocked': 'tone-rejected'
                };
                expect(getStatusToneClass('pending', customMap)).toBe('tone-pending');
                expect(getStatusToneClass('done', customMap)).toBe('tone-approved');
                expect(getStatusToneClass('blocked', customMap)).toBe('tone-rejected');
            });

            it('should return tone-neutral for unmapped status with custom map', () => {
                const customMap = {
                    'pending': 'tone-pending'
                };
                expect(getStatusToneClass('unknown', customMap)).toBe('tone-neutral');
            });
        });
    });
});
