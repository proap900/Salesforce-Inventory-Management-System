export const PLACEHOLDER_IMAGE =
    'https://images.unsplash.com/photo-1585161710834-f58d6e1f4f6f?auto=format&fit=crop&w=800&q=60';

export function enrichProducts(products = []) {
    return products.map((product) => ({
        ...product,
        imageUrl: product.imageUrl || PLACEHOLDER_IMAGE,
        cardClass: `product-card ${product.isActive ? 'is-active' : 'is-inactive'}`,
        statusLabel: product.isActive ? 'Active' : 'Inactive'
    }));
}

export function filterProducts(products = [], searchTerm = '', activeFilter = 'all') {
    const search = String(searchTerm || '').toLowerCase();

    return products.filter((product) => {
        const matchesStatus =
            activeFilter === 'all' ||
            (activeFilter === 'active' && product.isActive) ||
            (activeFilter === 'inactive' && !product.isActive);

        const haystack = [
            product.name,
            product.sku,
            product.category,
            product.unitOfMeasure,
            product.description
        ]
            .filter(Boolean)
            .join(' ')
            .toLowerCase();

        return matchesStatus && haystack.includes(search);
    });
}

export function getFilterButtonClass(activeFilter, filterValue) {
    return activeFilter === filterValue ? 'slds-button slds-button_brand' : 'slds-button slds-button_neutral';
}