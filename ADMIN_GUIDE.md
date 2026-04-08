# IMS Administration Guide

Comprehensive guide for system administrators to set up, configure, and maintain the Inventory Management System.

---

## 📋 Table of Contents

- [Initial Setup](#initial-setup)
- [User Access & Permissions](#user-access--permissions)
- [Core Configuration](#core-configuration)
- [Reference Data Management](#reference-data-management)
- [Maintenance](#maintenance)
- [Troubleshooting](#troubleshooting)
- [Support](#support)

---

## 🚀 Initial Setup

### Step 1: Deploy Source Code

Deploy the IMS application to your Salesforce org:

```bash
# Deploy all metadata
sf project deploy start --target-org imsorg --source-dir force-app --test-level RunLocalTests

# Deploy specific components
sf project deploy start --target-org imsorg --source-dir force-app/main/default/lwc
```

### Step 2: Open the Application

```bash
# Open org in browser
sf org open --target-org imsorg

# Navigate to Inventory Management app from App Launcher
```

### Step 3: Verify Core Features

After deployment, verify:
- [ ] All tabs visible in Inventory Management app
- [ ] Dashboard components load without errors
- [ ] Permission sets available in Setup

---

## 👥 User Access & Permissions

### Permission Set Assignment

Assign users to role-based permission sets based on their responsibilities:

| Permission Set | Access Level | Responsibilities |
|---|---|---|
| `IMS_Admin_Full_Access` | Full | System administration, config, user management |
| `IMS_Inv_Manager` | Manager | Inventory approval, stock monitoring, reports |
| `IMS_Procurement` | Specialist | Purchase order creation and management |
| `IMS_Sales` | Specialist | Customer orders, invoicing, fulfillment |
| `IMS_Staff` | Basic | Warehouse operations, basic inventory access |

### Assign Permission Sets

1. Navigate to **Setup** → **Users**
2. Select a user
3. Click **Permission Set Assignments**
4. Click **Assign** and select appropriate permission set
5. Click **Save**

### Custom Profile Setup (Optional)

For fine-grained control, create custom profiles with specific object/field access:

1. Go to **Setup** → **Profiles**
2. Clone an existing profile or create new
3. Assign object permissions (Read, Create, Edit, Delete)
4. Configure field-level security
5. Set record type access

---

## ⚙️ Core Configuration

### Application Navigation & Tabs

The Inventory Management app includes these tabs:

- **IMS Custom Dashboard** - Real-time KPIs and alerts
- **Customer Interaction Center** - Order and invoice management
- **Sales Dashboard** - Revenue and order tracking
- **Product Grid View** - Visual product catalog
- **Stock Transaction Portal** - Manager approval queue

### Tab Visibility

If tabs are not visible to users:

1. Go to **Setup** → **Apps** → **Inventory Management**
2. Verify tab order and visibility settings
3. Ensure user's profile/permission set has tab access
4. Refresh browser after updates

### Email Configuration

Configure Salesforce org email settings for notifications:

1. **Setup** → **Email Admin** → **Email Relay** (if using custom domain)
2. Enable Mass Email
3. Configure Organization-Wide Address for IMS notifications

---

## 📊 Reference Data Management

### Required Master Data Setup

Before users can operate, populate these objects:

#### 1. **Warehouse Setup**

- Navigate to **Inventory Management** app
- Click **Warehouses** tab
- Create warehouses with:
  - Name (e.g., "Main Warehouse", "East Coast DC")
  - Location details
  - Capacity (in units)
  - Active flag

#### 2. **Product Catalog**

- Click **Products** tab
- Create products with:
  - SKU (unique identifier)
  - Name and description
  - Category (Finished Goods, Raw Material, Parts)
  - Unit of Measure
  - Supplier relationship
  - Base price
  - Product image URL (optional - falls back to category image)

#### 3. **Supplier Management**

- Create suppliers with:
  - Supplier name and contact
  - Active status
  - Lead time (in days)
  - Payment terms

#### 4. **Initial Inventory**

- Stock initial product quantities in warehouses
- Use bulk import for large volumes
- Verify counts before going live

### Static Resources (Product Images)

Optional: Configure product images for enhanced UX:

Category fallback images included:
- `imsFinishedGoods` - Finished goods category image
- `imsRawMaterial` - Raw material category image
- `imsParts` - Parts and components image

If no product-specific image is set, system automatically displays category image.

---

## 🔧 Maintenance

### Regular Backups

```bash
# Export data snapshot
sf data export tree --target-org imsorg --query \
  "SELECT Id, Name FROM Product__c LIMIT 500" --output-dir data/
```

### Monitor Performance

1. **Governor Limits**: Check **Setup** → **System Overview**
2. **Apex Tests**: Maintain 80%+ code coverage
3. **API Usage**: Monitor integration limits for external systems

### Update Metadata

```bash
# Retrieve latest org metadata
sf project retrieve start --target-org imsorg --source-dir force-app

# Validate before deploying
sf project deploy validate --target-org imsorg --source-dir force-app
```

---

## 🚨 Troubleshooting

### Dashboard Components Not Displaying

**Issue**: Dashboard widgets show empty or error state

**Resolution**:
1. Verify user has `IMS_Inv_Manager` or `IMS_Admin_Full_Access` permission set
2. Confirm inventory, order, and transaction records exist
3. Check browser console for JavaScript errors
4. Clear browser cache and refresh

### LWC Tabs Not Visible

**Issue**: User cannot see app tabs

**Resolution**:
1. Assign required permission set to user
2. Verify Inventory Management app settings in Setup
3. Check app visibility in user profile
4. Log out and log back in

### Product Images Not Loading

**Issue**: Product grid shows broken image icons

**Resolution**:
1. Verify `Product__c.Image__c` contains valid HTTPS URL
2. Confirm static resources (`imsFinishedGoods`, `imsRawMaterial`, `imsParts`) are deployed
3. Check image file format and size
4. If custom URL, verify CORS and SSL certificate

### Permission Errors

**Issue**: "Access Denied" or permission-related errors

**Resolution**:
1. Verify user permission set assignment (Setup → Users → Assignments)
2. Check object-level permissions in permission set
3. Verify field-level security for specific fields
4. Check sharing settings if using custom sharing rules

### Data Validation Errors

**Issue**: "Validation Rule Failed" when creating records

**Resolution**:
1. Review validation rule error message
2. Common triggers:
   - **Inventory**: Cannot have negative quantities
   - **Orders**: Require shipping address if to be invoiced
   - **Purchase Orders**: Status transitions must follow workflow
3. Check `validationRules/` metadata for complete rules
4. Correct data and retry

### Deployment Issues

**Issue**: Deployment fails or test failures

**Resolution**:
```bash
# Check for conflicts
sf project deploy validate --target-org imsorg --source-dir force-app

# Deploy ignoring conflicts (force deploy)
sf project deploy start --target-org imsorg --source-dir force-app --ignore-conflicts

# If tests fail, run individual test class
sf apex run test --target-org imsorg --class-names OrderTriggerHandlerTest --debug-level Debuglog
```

---

## 📧 Support

For issues or questions:

1. **Check Documentation**: See [README.md](README.md) and [USER_GUIDE.md](USER_GUIDE.md)
2. **Review Logs**: Check debug logs in Setup → Logs → Debug Logs
3. **Test in Sandbox**: Always test changes in sandbox before production
4. **Contact System Owner**: Escalate critical issues to dev team
