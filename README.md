# Inventory Management System (IMS)

A comprehensive Salesforce-based inventory management platform for enterprises. The IMS enables organizations to manage product inventory, warehouse operations, purchase orders, customer orders, and stock transactions with real-time visibility and automated workflows.

---

## 📋 Table of Contents

- [Features](#features)
- [Quick Start](#quick-start)
- [Technology Stack](#technology-stack)
- [Project Structure](#project-structure)
- [Development Setup](#development-setup)
- [Key Commands](#key-commands)
- [Architecture](#architecture)
- [Documentation](#documentation)
- [Testing](#testing)
- [Deployment](#deployment)

---

## ✨ Features

### Core Modules

- **Inventory Management** - Track product quantities, stock levels, and warehouse capacity
- **Warehouse Operations** - Manage multiple warehouses with real-time stock visibility
- **Purchase Orders** - Create, approve, and manage supplier purchase orders with workflow automation
- **Customer Orders** - Process customer orders with invoicing and fulfillment tracking
- **Stock Transactions** - Record and manage stock movements (IN, OUT, Transfer) with manager approvals
- **Reporting & Analytics** - Real-time dashboards, stock reports, and performance metrics
- **User Roles** - Multi-level access control (Admin, Inventory Manager, Procurement, Sales, Warehouse Staff)

### Key Dashboards

- **IMS Custom Dashboard** - KPI monitoring for inventory and stock operations
- **Customer Interaction Center** - Customer order and invoice management
- **Sales Dashboard** - Order performance and revenue tracking
- **Product Grid View** - Browse and manage product catalog
- **Stock Transaction Portal** - Manager approval queue for stock movements

---

## 🚀 Quick Start

### Prerequisites

- [Salesforce CLI](https://developer.salesforce.com/tools/sfdxcli) (v2 or higher)
- Node.js 18+ (for local development)
- A Salesforce org with available scratch org limits

### Initial Setup

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd "Inventory Management System"
   ```

2. **Install dependencies**
   ```bash
   npm install
   ```

3. **Authenticate with your Salesforce org**
   ```bash
   sf org login web --alias imsorg
   ```

4. **Deploy to your org**
   ```bash
   sf project deploy start --target-org imsorg --source-dir force-app
   ```

5. **Run tests**
   ```bash
   sf apex run test --target-org imsorg --code-coverage
   ```

6. **Open the app**
   ```bash
   sf org open --url "/lightning/app/c__InventoryManagementApp" --target-org imsorg
   ```

---

## 🛠 Technology Stack

| Layer | Technology |
|-------|-----------|
| **Frontend** | Lightning Web Components (LWC), HTML5, CSS3 |
| **Backend** | Apex (Salesforce), SOQL, SOSL |
| **Database** | Salesforce Objects (Custom & Standard) |
| **Platform** | Salesforce DX, Lightning Platform |
| **DevOps** | GitHub Actions (CI/CD), SFDX CLI |
| **Testing** | Jest (LWC), Apex Tests, Code Coverage |
| **Code Quality** | ESLint, PMD, Prettier |

---

## 📁 Project Structure

```
force-app/main/default/
├── classes/                 # Apex controllers & handlers
│   ├── *Controller.cls     # LWC controller classes
│   ├── *TriggerHandler.cls # Trigger business logic
│   └── *Test.cls           # Unit tests (70%+ coverage)
├── lwc/                    # Lightning Web Components
│   ├── *Dashboard/         # Dashboard components
│   ├── *Portal/            # Portal & approval components
│   ├── *Composer/          # Order/PO creation components
│   └── *Details/           # Detail view components
├── objects/                # Custom objects & metadata
│   ├── Inventory__c/       # Product inventory tracking
│   ├── Order__c/           # Customer orders
│   ├── Purchase_Order__c/  # Supplier orders
│   ├── Warehouse__c/       # Warehouse configuration
│   └── ...
├── triggers/               # Apex triggers
├── layouts/                # Page layouts
├── permissionsets/         # Role-based access control
├── validationRules/        # Business rule enforcement
└── staticresources/        # CSS, images, assets
```

---

## 💻 Development Setup

### Environment Configuration

1. **Create a scratch org**
   ```bash
   sf org create scratch --definition-file config/project-scratch-def.json --alias dev-org
   ```

2. **Deploy to scratch org**
   ```bash
   sf project deploy start --target-org dev-org --source-dir force-app
   ```

3. **Push changes (for SFDX projects)**
   ```bash
   sf project push --target-org dev-org
   ```

### Code Style

- **JavaScript/TypeScript**: ESLint + Prettier (run `npm run lint` and `npm run format`)
- **Apex**: PMD rules configured in `eslint.config.js`
- **CSS**: BEM naming convention, mobile-first responsive design

---

## ⚡ Key Commands

### Deployment

```bash
# Deploy to target org
sf project deploy start --target-org imsorg --source-dir force-app

# Deploy specific metadata
sf project deploy start --target-org imsorg --source-dir force-app/main/default/classes

# Deploy with test execution (30 min timeout)
sf project deploy start --target-org imsorg --source-dir force-app --test-level RunLocalTests --wait 30
```

### Retrieval

```bash
# Retrieve all metadata from org
sf project retrieve start --target-org imsorg --source-dir force-app

# Retrieve specific components
sf project retrieve start --target-org imsorg --metadata ApexClass --api-version 66.0
```

### Testing

```bash
# Run all tests with code coverage
sf apex run test --target-org imsorg --code-coverage --result-format json

# Run specific test class
sf apex run test --target-org imsorg --class-names OrderTriggerHandlerTest

# Generate coverage report
npm run test:coverage
```

### Local Development

```bash
# Lint JavaScript/Apex
npm run lint

# Format code
npm run format

# Run Jest tests for LWC
npm run test:lwc
```

---

## 🏗 Architecture

### Data Model

**Core Objects:**
- `Inventory__c` - Stock levels per product/warehouse
- `Product__c` - Product master data (SKU, pricing, supplier)
- `Warehouse__c` - Warehouse locations and capacity
- `Order__c` - Customer orders with billing/shipping
- `Purchase_Order__c` - Supplier orders with approval workflow
- `Stock_Transaction_Request__c` - Stock movement requests (requires approval)
- `Stock_Transaction__c` - Approved stock movements
- `Invoice__c` - Customer invoices (generated from orders)

### Security Model

**Permission Sets (Role-Based Access):**
- `IMS_Admin_Full_Access` - Full system access
- `IMS_Inv_Manager` - Inventory & stock approvals
- `IMS_Procurement` - Purchase order management
- `IMS_Sales` - Customer order & invoicing
- `IMS_Staff` - Basic warehouse operations

**Record-Level Security:**
- Field-level security via permission sets
- Sharing rules for cross-org access
- Trigger-based validation enforcement

### Workflow Logic

1. **Stock Movements** → Request created → Manager approval → Transaction recorded
2. **Customer Orders** → Order created → Fulfillment → Invoice generation
3. **Purchase Orders** → PO created → Manager approval → Receiving → Inventory update

---

## 📚 Documentation

For detailed information, see:

- **[ADMIN_GUIDE.md](ADMIN_GUIDE.md)** - System administration, setup, and configuration
- **[USER_GUIDE.md](USER_GUIDE.md)** - End-user guide for dashboards and workflows
- **[PHASE2_ROADMAP.md](PHASE2_ROADMAP.md)** - Future enhancements and roadmap
- **[docs/](docs/)** - Technical architecture and data flow diagrams

---

## ✅ Testing

### Test Coverage

- **Apex**: 80%+ code coverage (required for production deployment)
- **LWC**: Jest unit tests for critical components
- **End-to-End**: Manual testing scenarios documented in USER_GUIDE.md

### Run Tests

```bash
# All tests with coverage
sf apex run test --target-org imsorg --code-coverage

# Specific test class
sf apex run test --target-org imsorg --class-names OrderTriggerHandlerTest --wait 30

# View test results in SOQL
sf data query --query "SELECT Id, TestTimestamp, OutcomeType FROM ApexTestResult WHERE CreatedDate = TODAY" --target-org imsorg
```

---

## 🚢 Deployment

### Validation & Deployment Flow

1. **Validate changes** (non-destructive test)
   ```bash
   sf project deploy validate --target-org imsorg --source-dir force-app
   ```

2. **Check for conflicts**
   ```bash
   sf project deploy start --target-org imsorg --source-dir force-app --ignore-conflicts
   ```

3. **Deploy to production**
   ```bash
   sf project deploy start --target-org imsorg --source-dir force-app --test-level RunAllTests --wait 60
   ```

### Production Checklist

- [ ] All tests passing (80%+ coverage)
- [ ] No validation rule violations
- [ ] Trigger handlers optimized (avoid batch limits)
- [ ] API call limits reviewed
- [ ] Permission sets assigned to users
- [ ] User acceptance testing complete
- [ ] Runbook documented for rollback procedure

---

## 🔑 Key Org Details

| Item | Value |
|------|-------|
| **Org ID** | `00DdL00000qaOPGUA2` (imsorg) |
| **Salesforce Edition** | Enterprise Cloud |
| **API Version** | v66.0 |
| **Primary Alias** | `imsorg` |

---

## 🤝 Contributing

1. Create a feature branch from `main`
2. Make changes with clear commit messages
3. Run tests and linting: `npm run lint && npm run test:lwc && npm test`
4. Submit a pull request with description
5. Ensure all checks pass before merge

---

## 📝 License

Proprietary - Salesforce Implementation Project

---

## 📧 Support

For questions or issues, refer to:
- **Admin Setup**: [ADMIN_GUIDE.md](ADMIN_GUIDE.md)
- **End Users**: [USER_GUIDE.md](USER_GUIDE.md)
- **Technical Details**: [docs/](docs/)

---

**Last Updated**: April 2026  
**Status**: Production Ready
