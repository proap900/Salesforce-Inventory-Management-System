# IMS User Guide

## 1. IMS Custom Dashboard (Admin / Inventory Manager)

Purpose:

- Monitor KPIs for stock operations and execution flow (DFD P2/P3/P8).

What you will see:

- Active product count
- Warehouse count
- Low stock alert count
- Open purchase orders
- Open customer orders
- Low stock queue table
- Recent stock transactions table

How to use:

1. Open **IMS Custom Dashboard** tab.
2. Review low stock queue for reorder and replenishment actions.
3. Use transaction panel to confirm recent IN/OUT/Transfer movement.

## 2. Customer Interaction Center (Sales / Order Manager)

Purpose:

- Handle customer order and invoice interactions (DFD P6/P7).

What you will see:

- Recent order list with customer and status
- Recent invoice list with customer and due date

How to use:

1. Open **Customer Interaction Center** tab.
2. Search by customer, email, order number, or invoice number.
3. Click **Refresh** to reload latest order/invoice activity.

## 3. Product Grid View (Warehouse Staff / Sales)

Purpose:

- Browse products in visual grid format with image-first cards.

What you will see:

- Product image
- Name and SKU
- Category and unit of measure
- Description
- Selling price

How image selection works:

- Uses `Product__c.Image__c` when present.
- Otherwise uses category fallback image (Finished / Raw Material / Parts).
