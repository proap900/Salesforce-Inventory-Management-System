# IMS User Guide

End-user documentation for the Inventory Management System. This guide explains how to navigate and use all features available in the IMS application.

---

## 📋 Table of Contents

- [Getting Started](#getting-started)
- [IMS Custom Dashboard](#ims-custom-dashboard)
- [Customer Interaction Center](#customer-interaction-center)
- [Sales Dashboard](#sales-dashboard)
- [Product Grid View](#product-grid-view)
- [Stock Transaction Portal](#stock-transaction-portal)
- [Common Workflows](#common-workflows)
- [FAQ](#faq)

---

## 🎯 Getting Started

### Access the Application

1. Log in to Salesforce
2. Click **App Launcher** (grid icon, top-left)
3. Search for and open **Inventory Management** app
4. Select your role-based tab from the top navigation

### What You Can Access

Your available features depend on your assigned role:

| Role | Available Features |
|------|-------------------|
| **Admin** | All features - full system access |
| **Inventory Manager** | Dashboard, Stock Transactions, Inventory reports |
| **Procurement** | Purchase Orders, Supplier management |
| **Sales** | Customer Orders, Invoicing, Order fulfillment |
| **Warehouse Staff** | Product lookup, Stock levels, Basic operations |

---

## 📊 IMS Custom Dashboard

### Overview

Real-time monitoring dashboard for inventory and stock operations. Provides at-a-glance visibility into key performance indicators (KPIs).

**Accessible by**: Admin, Inventory Manager

### What You'll See

#### Key Metrics Section (Top Row)

- **Active Products** - Count of products currently in inventory
- **Warehouse Locations** - Total warehouses in the system
- **Low Stock Alerts** - Number of products below reorder level
- **Open Purchase Orders** - Count of pending supplier orders
- **Open Customer Orders** - Count of pending customer orders

#### Low Stock Alert Queue (Table)

Products below minimum reorder level, sorted by urgency:

| Column | Description |
|--------|-------------|
| **Product** | Product name and SKU |
| **Category** | Product category |
| **Current Stock** | Current quantity in inventory |
| **Reorder Level** | Minimum acceptable quantity |
| **Action** | Quick-action button to create Purchase Order |

### How to Use

1. **Monitor Inventory Health**
   - Review the top metrics to understand current state
   - Look for red/yellow indicators on low stock items

2. **Act on Low Stock Alerts**
   - Click product name to view inventory details
   - Click **Reorder** button to create an urgent purchase order
   - System auto-fills supplier and suggested quantity

3. **Track Stock Movements**
   - Scroll to **Recent Transactions** table
   - View IN/OUT/Transfer movements recorded in the last 30 days
   - Filter by warehouse or transaction type as needed

4. **Refresh Data**
   - Click **Refresh** button (top-right) to reload latest data
   - Dashboard auto-refreshes every 5 minutes

---

## 🛒 Customer Interaction Center

### Overview

Centralized hub for managing customer orders and invoices from start to finish.

**Accessible by**: Sales, Order Manager, Admin

### What You'll See

#### Orders Section

List of customer orders with status, dates, and actions:

| Column | Description |
|--------|-------------|
| **Order #** | Order number (clickable link) |
| **Customer** | Customer name and email |
| **Total Amount** | Order total value |
| **Status** | Order status (Open, In-Progress, Fulfilled, Cancelled) |
| **Created Date** | When order was created |
| **Action** | Edit, view details, or generate invoice |

#### Invoices Section

List of customer invoices with payment tracking:

| Column | Description |
|--------|-------------|
| **Invoice #** | Invoice number |
| **Customer** | Customer associated with invoice |
| **Amount** | Invoice total |
| **Status** | Status (Sent, Partially Paid, Paid, Overdue) |
| **Due Date** | Payment due date |
| **Action** | View, resend, or mark as paid |

### How to Use

1. **Create a New Order**
   - Click **New Order** button
   - Select customer, add line items, set shipping address
   - Save and set status to "Open"

2. **Search Orders**
   - Use search box at top: filter by customer, order number, or email
   - Results update in real-time
   - Sort by column headers (click to reverse sort)

3. **Fulfill an Order**
   - Click order number to open details
   - Review items and quantities
   - Update status to "In-Progress" when preparing
   - Click **Mark as Fulfilled** when ready

4. **Generate Invoice**
   - Open a fulfilled order
   - Click **Generate Invoice** button
   - Invoice auto-populates from order details (customer, amounts, address)
   - Adjust if needed and save

5. **Track Invoice Payment**
   - Open invoice from this view
   - Set status as "Paid" when payment received
   - Add paid date
   - System tracks overdue invoices (shows red alert)

6. **Refresh Data**
   - Click **Refresh** to reload latest orders/invoices

---

## 💰 Sales Dashboard

### Overview

Performance metrics for sales team: track order volume, revenue, and fulfillment rates.

**Accessible by**: Sales, Sales Manager, Admin

### Key Metrics

- **Total Revenue** (This Month) - Sum of all invoice amounts
- **Orders Placed** - New orders created this month
- **Fulfillment Rate** - % of orders fulfilled vs. pending
- **Invoice Collection Rate** - % of invoices paid vs. outstanding

### Visualizations

- **Revenue Trend** - Line chart showing revenue by week
- **Top Customers** - Bar chart of highest-revenue customers
- **Order Status Breakdown** - Pie chart of orders by status

### How to Use

1. Review monthly performance metrics
2. Identify trends and patterns
3. Click any chart to drill down into details
4. Export reports using **Export as CSV** button

---

## 🖼️ Product Grid View

### Overview

Visual catalog of all products with image-first design. Perfect for browsing inventory and viewing product details.

**Accessible by**: All roles

### What You'll See

Each product card displays:

- **Product Image** - Visual representation (auto-uses category image if not set)
- **Product Name** - Full product name
- **SKU** - Stock keeping unit (unique identifier)
- **Category** - Product category (Finished Goods, Raw Material, Parts)
- **Unit of Measure** - UOM (Each, Box, Kg, etc.)
- **Price** - Current selling price
- **Description** - Brief product description

### How to Use

1. **Browse Products**
   - Scroll through product grid
   - Cards update as you scroll

2. **Search for Product**
   - Use search box to filter by name or SKU
   - Results filter in real-time

3. **View Details**
   - Click any product card to see full details
   - View current inventory levels by warehouse
   - Check pricing and supplier info

4. **Filter by Category**
   - Use category dropdown (top-left)
   - Filter to see only: Finished Goods, Raw Materials, or Parts

5. **Check Inventory**
   - Each product card shows current stock status
   - Green = adequate stock
   - Yellow = approaching low stock
   - Red = below reorder level

---

## ✅ Stock Transaction Portal

### Overview

Manager approval queue for stock movements (transfers between warehouses, receipts, adjustments).

**Accessible by**: Inventory Manager, Admin

### How It Works

1. **View Pending Requests**
   - Open Stock Transaction Portal
   - See all pending stock movement requests awaiting approval
   - Sorted by request date (oldest first)

2. **Review Request Details**
   - Click request to expand and view:
     - Requested by (employee name)
     - From warehouse/To warehouse
     - Product and quantity
     - Reason/notes
     - Request date

3. **Approve or Reject**
   - **Approve** - Confirms transaction, updates inventory immediately
   - **Reject** - Sends back to requester with comments
   - Add approval notes if needed

4. **Track Approval History**
   - See who approved, when, and any comments
   - Approved transactions move to transaction history

---

## 📋 Common Workflows

### Workflow 1: Create and Fulfill Customer Order

1. Go to **Customer Interaction Center**
2. Click **New Order**
3. Select customer, add line items (products + quantities)
4. Enter shipping address
5. Save
6. Update status from "Open" → "In-Progress" → "Fulfilled"
7. Click **Generate Invoice** when order is ready
8. Mark invoice as "Paid" when payment received

### Workflow 2: Reorder Low Stock Product

1. Go to **IMS Custom Dashboard**
2. Review **Low Stock Alert Queue**
3. Click **Reorder** on product needing replenishment
4. System opens Purchase Order form with:
   - Default supplier
   - Suggested quantity (to reach max level)
   - Estimated cost
5. Adjust if needed and save
6. Send to procurement team

### Workflow 3: Transfer Stock Between Warehouses

1. Go to **Stock Transaction Portal**
2. Request stock transfer from Warehouse A → Warehouse B
3. Enter product, quantity, and reason
4. Submit for approval
5. Inventory Manager reviews and approves
6. Stock inventory automatically updates

---

## ❓ FAQ

**Q: How often does the dashboard refresh?**  
A: Real-time queries on open, manual refresh available via "Refresh" button. Auto-refresh every 5 minutes.

**Q: Can I export orders to Excel?**  
A: Yes. From Customer Interaction Center, click **Export as CSV** to download order/invoice data.

**Q: What if I accidentally Fulfil an order?**  
A: You can reopen it by setting status back to "In-Progress". Contact admin if you need to reverse an invoice.

**Q: How do I see inventory by warehouse?**  
A: Click a product in Product Grid View → "Inventory Details" tab shows qty per warehouse.

**Q: Who approves stock transfers?**  
A: Inventory Manager or Admin users approve all stock transaction requests.

**Q: What does "Low Stock Alert" mean?**  
A: Product quantity has dropped below its configured **Reorder Level**. Time to reorder!

---

## 📧 Need Help?

Contact your System Administrator if you encounter issues or have feature requests.
