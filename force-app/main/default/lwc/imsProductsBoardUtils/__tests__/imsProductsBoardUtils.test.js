import {
    enrichProducts,
    filterProducts,
    getFilterButtonClass,
    PLACEHOLDER_IMAGE
} from 'c/imsProductsBoardUtils';

describe('imsProductsBoardUtils', () => {
    describe('enrichProducts', () => {
        it('should add image URL fallback for products without image', () => {
            const products = [
                { id: 'prod1', name: 'Product 1', isActive: true, imageUrl: null },
                { id: 'prod2', name: 'Product 2', isActive: false }
            ];

            const result = enrichProducts(products);

            expect(result[0].imageUrl).toBe(PLACEHOLDER_IMAGE);
            expect(result[1].imageUrl).toBe(PLACEHOLDER_IMAGE);
        });

        it('should preserve existing image URLs', () => {
            const customImageUrl = 'https://example.com/image.jpg';
            const products = [
                { id: 'prod1', name: 'Product 1', isActive: true, imageUrl: customImageUrl }
            ];

            const result = enrichProducts(products);

            expect(result[0].imageUrl).toBe(customImageUrl);
        });

        it('should add correct card class for active products', () => {
            const products = [
                { id: 'prod1', name: 'Product 1', isActive: true }
            ];

            const result = enrichProducts(products);

            expect(result[0].cardClass).toBe('product-card is-active');
        });

        it('should add correct card class for inactive products', () => {
            const products = [
                { id: 'prod1', name: 'Product 1', isActive: false }
            ];

            const result = enrichProducts(products);

            expect(result[0].cardClass).toBe('product-card is-inactive');
        });

        it('should add correct status label for active products', () => {
            const products = [
                { id: 'prod1', name: 'Product 1', isActive: true }
            ];

            const result = enrichProducts(products);

            expect(result[0].statusLabel).toBe('Active');
        });

        it('should add correct status label for inactive products', () => {
            const products = [
                { id: 'prod1', name: 'Product 1', isActive: false }
            ];

            const result = enrichProducts(products);

            expect(result[0].statusLabel).toBe('Inactive');
        });

        it('should preserve all original product properties', () => {
            const products = [
                {
                    id: 'prod1',
                    name: 'Product 1',
                    sku: 'SKU-001',
                    category: 'Electronics',
                    isActive: true,
                    customField: 'custom value'
                }
            ];

            const result = enrichProducts(products);

            expect(result[0].id).toBe('prod1');
            expect(result[0].name).toBe('Product 1');
            expect(result[0].sku).toBe('SKU-001');
            expect(result[0].category).toBe('Electronics');
            expect(result[0].customField).toBe('custom value');
        });

        it('should handle empty array', () => {
            const result = enrichProducts([]);
            expect(result).toEqual([]);
        });

        it('should handle undefined input', () => {
            const result = enrichProducts();
            expect(result).toEqual([]);
        });

        it('should handle multiple products', () => {
            const products = [
                { id: 'prod1', name: 'Product 1', isActive: true },
                { id: 'prod2', name: 'Product 2', isActive: false },
                { id: 'prod3', name: 'Product 3', isActive: true }
            ];

            const result = enrichProducts(products);

            expect(result).toHaveLength(3);
            expect(result[0].statusLabel).toBe('Active');
            expect(result[1].statusLabel).toBe('Inactive');
            expect(result[2].statusLabel).toBe('Active');
        });

        it('should not mutate original array', () => {
            const original = [
                { id: 'prod1', name: 'Product 1', isActive: true }
            ];
            const copy = JSON.parse(JSON.stringify(original));

            enrichProducts(original);

            expect(original).toEqual(copy);
        });

        it('should handle products with empty images', () => {
            const products = [
                { id: 'prod1', name: 'Product 1', isActive: true, imageUrl: '' }
            ];

            const result = enrichProducts(products);

            expect(result[0].imageUrl).toBe(PLACEHOLDER_IMAGE);
        });
    });

    describe('filterProducts', () => {
        const mockProducts = [
            {
                id: 'prod1',
                name: 'Laptop',
                sku: 'LAPTOP-001',
                category: 'Electronics',
                unitOfMeasure: 'Unit',
                description: 'High-performance laptop',
                isActive: true
            },
            {
                id: 'prod2',
                name: 'Mouse',
                sku: 'MOUSE-001',
                category: 'Electronics',
                unitOfMeasure: 'Unit',
                description: 'Wireless mouse',
                isActive: false
            },
            {
                id: 'prod3',
                name: 'Keyboard',
                sku: 'KB-001',
                category: 'Electronics',
                unitOfMeasure: 'Unit',
                description: 'Mechanical keyboard',
                isActive: true
            },
            {
                id: 'prod4',
                name: 'Monitor',
                sku: 'MON-001',
                category: 'Display',
                unitOfMeasure: 'Unit',
                description: '4K Ultra HD monitor',
                isActive: false
            }
        ];

        describe('filter by status', () => {
            it('should return all products with "all" filter', () => {
                const result = filterProducts(mockProducts, '', 'all');
                expect(result).toHaveLength(4);
            });

            it('should return only active products with "active" filter', () => {
                const result = filterProducts(mockProducts, '', 'active');
                expect(result).toHaveLength(2);
                expect(result[0].id).toBe('prod1');
                expect(result[1].id).toBe('prod3');
            });

            it('should return only inactive products with "inactive" filter', () => {
                const result = filterProducts(mockProducts, '', 'inactive');
                expect(result).toHaveLength(2);
                expect(result[0].id).toBe('prod2');
                expect(result[1].id).toBe('prod4');
            });
        });

        describe('search functionality', () => {
            it('should search by product name', () => {
                const result = filterProducts(mockProducts, 'laptop', 'all');
                expect(result).toHaveLength(1);
                expect(result[0].name).toBe('Laptop');
            });

            it('should search by SKU', () => {
                const result = filterProducts(mockProducts, 'MOUSE-001', 'all');
                expect(result).toHaveLength(1);
                expect(result[0].sku).toBe('MOUSE-001');
            });

            it('should search by category', () => {
                const result = filterProducts(mockProducts, 'Display', 'all');
                expect(result).toHaveLength(1);
                expect(result[0].category).toBe('Display');
            });

            it('should search by unit of measure', () => {
                const result = filterProducts(mockProducts, 'Unit', 'all');
                expect(result).toHaveLength(4);
            });

            it('should search by description', () => {
                const result = filterProducts(mockProducts, 'Wireless', 'all');
                expect(result).toHaveLength(1);
                expect(result[0].name).toBe('Mouse');
            });

            it('should be case-insensitive', () => {
                const result1 = filterProducts(mockProducts, 'LAPTOP', 'all');
                const result2 = filterProducts(mockProducts, 'laptop', 'all');
                const result3 = filterProducts(mockProducts, 'LaP ToP', 'all');

                expect(result1).toEqual(result2);
                expect(result2).toEqual(result3);
            });

            it('should handle partial matches', () => {
                const result = filterProducts(mockProducts, 'Key', 'all');
                expect(result).toHaveLength(1);
                expect(result[0].name).toBe('Keyboard');
            });

            it('should handle empty search term', () => {
                const result = filterProducts(mockProducts, '', 'all');
                expect(result).toHaveLength(4);
            });

            it('should handle null search term', () => {
                const result = filterProducts(mockProducts, null, 'all');
                expect(result).toHaveLength(4);
            });

            it('should return empty array for non-matching search', () => {
                const result = filterProducts(mockProducts, 'nonexistent', 'all');
                expect(result).toHaveLength(0);
            });
        });

        describe('combined filter and search', () => {
            it('should apply both status and search filters', () => {
                const result = filterProducts(mockProducts, 'electronics', 'active');
                expect(result).toHaveLength(2);
                expect(result.every(p => p.isActive)).toBe(true);
            });

            it('should handle search on inactive products', () => {
                const result = filterProducts(mockProducts, 'mouse', 'inactive');
                expect(result).toHaveLength(1);
                expect(result[0].name).toBe('Mouse');
            });

            it('should return empty if search term matches inactive products but filter is active', () => {
                const result = filterProducts(mockProducts, 'mouse', 'active');
                expect(result).toHaveLength(0);
            });
        });

        describe('edge cases', () => {
            it('should handle empty products array', () => {
                const result = filterProducts([], '', 'all');
                expect(result).toEqual([]);
            });

            it('should handle undefined products', () => {
                const result = filterProducts(undefined, '', 'all');
                expect(result).toEqual([]);
            });

            it('should handle products with missing fields', () => {
                const products = [
                    { id: 'prod1', name: 'Product 1', isActive: true }
                ];
                const result = filterProducts(products, 'product', 'all');
                expect(result).toHaveLength(1);
            });

            it('should handle products with null fields', () => {
                const products = [
                    {
                        id: 'prod1',
                        name: 'Product 1',
                        sku: null,
                        category: null,
                        unitOfMeasure: null,
                        description: null,
                        isActive: true
                    }
                ];
                const result = filterProducts(products, 'Product 1', 'all');
                expect(result).toHaveLength(1);
            });

            it('should not mutate original array', () => {
                const original = JSON.parse(JSON.stringify(mockProducts));
                filterProducts(mockProducts, 'test', 'active');
                expect(mockProducts).toEqual(original);
            });

            it('should handle special characters in search', () => {
                const products = [
                    { id: 'prod1', name: 'Product ($100)', isActive: true }
                ];
                const result = filterProducts(products, 'Product', 'all');
                expect(result).toHaveLength(1);
            });

            it('should handle whitespace in search term', () => {
                const result = filterProducts(mockProducts, '  laptop  ', 'all');
                expect(result).toHaveLength(1);
                expect(result[0].name).toBe('Laptop');
            });
        });
    });

    describe('getFilterButtonClass', () => {
        it('should return brand style for active filter', () => {
            const result = getFilterButtonClass('all', 'all');
            expect(result).toBe('slds-button slds-button_brand');
        });

        it('should return neutral style for inactive filter', () => {
            const result = getFilterButtonClass('active', 'all');
            expect(result).toBe('slds-button slds-button_neutral');
        });

        it('should handle various filter types', () => {
            expect(getFilterButtonClass('active', 'active')).toBe('slds-button slds-button_brand');
            expect(getFilterButtonClass('inactive', 'inactive')).toBe('slds-button slds-button_brand');
            expect(getFilterButtonClass('all', 'all')).toBe('slds-button slds-button_brand');
        });

        it('should return neutral for all mismatches', () => {
            expect(getFilterButtonClass('active', 'inactive')).toBe('slds-button slds-button_neutral');
            expect(getFilterButtonClass('inactive', 'active')).toBe('slds-button slds-button_neutral');
            expect(getFilterButtonClass('all', 'active')).toBe('slds-button slds-button_neutral');
        });

        it('should handle null or undefined values', () => {
            expect(getFilterButtonClass(null, null)).toBe('slds-button slds-button_brand');
            expect(getFilterButtonClass(undefined, undefined)).toBe('slds-button slds-button_brand');
            expect(getFilterButtonClass(null, 'active')).toBe('slds-button slds-button_neutral');
            expect(getFilterButtonClass('active', null)).toBe('slds-button slds-button_neutral');
        });

        it('should be case-sensitive for filter values', () => {
            expect(getFilterButtonClass('All', 'all')).toBe('slds-button slds-button_neutral');
            expect(getFilterButtonClass('ACTIVE', 'active')).toBe('slds-button slds-button_neutral');
        });
    });

    describe('PLACEHOLDER_IMAGE constant', () => {
        it('should be a valid URL string', () => {
            expect(typeof PLACEHOLDER_IMAGE).toBe('string');
            expect(PLACEHOLDER_IMAGE).toMatch(/^https:\/\//);
        });

        it('should contain unsplash domain', () => {
            expect(PLACEHOLDER_IMAGE).toContain('unsplash.com');
        });

        it('should be used as fallback in enrichProducts', () => {
            const products = [{ id: 'prod1', name: 'Product', isActive: true }];
            const result = enrichProducts(products);
            expect(result[0].imageUrl).toBe(PLACEHOLDER_IMAGE);
        });
    });
});
