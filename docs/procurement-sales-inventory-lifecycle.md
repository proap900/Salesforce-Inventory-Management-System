# Procurement, Sales, and Inventory Lifecycle

This diagram shows how the IMS objects move through procurement, inventory control, sales fulfillment, invoicing, and oversight. It also maps each user role to the objects they own or influence.

```mermaid
flowchart LR
    subgraph USERS[Users]
        direction TB
        customer[Customer]
        salesOfficer[Sales Officer]
        procurementOfficer[Procurement Officer]
        warehouseStaff[Warehouse Staff]
        manager[Manager]
        admin[Admin]
    end

    subgraph MASTER[Master Data]
        direction TB
        product[Product__c]
        supplier[Supplier__c]
        warehouseObj[Warehouse__c]
    end

    subgraph PROCUREMENT[Procurement Lifecycle]
        direction TB
        lowStock{Below reorder level?}
        po[Purchase_Order__c]
        poLine[PO_Line__c]
        receiveGoods[Receive goods]
        putAway[Stock_Transaction__c - IN / put away]
        inventory[Inventory__c]
    end

    subgraph SALES[Sales Lifecycle]
        direction TB
        order[Order__c]
        orderLine[Order_Line_Item__c]
        reserveStock[Reserve stock]
        shipGoods[Ship order]
        stockOut[Stock_Transaction__c - OUT / shipment]
        invoice[Invoice__c]
        payment[Payment / close]
    end

    subgraph CONTROL[Control and Visibility]
        direction TB
        dashboard[Dashboards]
        approvals[Approvals]
        audit[Audit trail]
    end

    customer -->|places demand| salesOfficer
    salesOfficer -->|creates| order
    salesOfficer -->|adds lines| orderLine
    salesOfficer -->|tracks billing| invoice

    product --> orderLine
    warehouseObj --> order
    order --> orderLine
    orderLine --> reserveStock
    reserveStock --> inventory
    inventory -->|checks balance| lowStock
    lowStock -->|yes| procurementOfficer
    procurementOfficer -->|creates| po
    supplier -->|fulfills| po
    po --> poLine
    poLine --> receiveGoods
    warehouseStaff -->|receives stock| receiveGoods
    receiveGoods --> putAway
    putAway --> inventory

    order -->|pick request| warehouseStaff
    warehouseStaff -->|picks and ships| shipGoods
    shipGoods --> stockOut
    stockOut --> inventory
    shipGoods -->|order fulfilled| invoice
    invoice --> payment

    manager -->|monitors KPIs| dashboard
    manager -->|approves exceptions| approvals
    admin -->|manages master data| product
    admin -->|configures warehouse setup| warehouseObj
    admin -->|audits transactions| audit

    inventory --> dashboard
    po --> dashboard
    order --> dashboard
    invoice --> dashboard
    audit --> dashboard

    classDef user fill:#0f172a,color:#ffffff,stroke:#0f172a,stroke-width:1px;
    classDef master fill:#e2e8f0,color:#0f172a,stroke:#94a3b8;
    classDef procurement fill:#dbeafe,color:#1d4ed8,stroke:#93c5fd;
    classDef sales fill:#dcfce7,color:#166534,stroke:#86efac;
    classDef inventory fill:#fef3c7,color:#92400e,stroke:#fde68a;
    classDef finance fill:#ede9fe,color:#5b21b6,stroke:#c4b5fd;
    classDef control fill:#f8fafc,color:#334155,stroke:#cbd5e1;

    class customer,salesOfficer,procurementOfficer,warehouseStaff,manager,admin user;
    class product,supplier,warehouseObj master;
    class lowStock,po,poLine,receiveGoods procurement;
    class putAway,reserveStock,shipGoods,stockOut,inventory inventory;
    class order,orderLine sales;
    class invoice,payment finance;
    class dashboard,approvals,audit control;
```

## Role Summary

- Customer: creates demand through the sales team.
- Sales Officer: creates `Order__c`, tracks line items, and follows invoice status.
- Procurement Officer: raises `Purchase_Order__c` and `PO_Line__c` when stock reaches reorder conditions.
- Warehouse Staff: receives goods, updates `Stock_Transaction__c`, and fulfills customer orders.
- Manager: monitors dashboards and approves exceptions.
- Admin: maintains master data and audits operational activity.

## Object Flow

`Product__c` and `Warehouse__c` define the operating context, `Inventory__c` tracks available stock, procurement replenishes through `Purchase_Order__c`, and sales consume stock through `Order__c`, `Order_Line_Item__c`, `Stock_Transaction__c`, and `Invoice__c`.
