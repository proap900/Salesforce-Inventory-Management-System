# Day 9 Demo Walkthrough

## Demo Goal

Show full Phase 1 IMS readiness with Day 7 analytics, Day 8 test quality, and Day 9 custom UI + handover.

## Demo Script (10-15 minutes)

1. Open org and app
   - `sf org open -o imsorg`
   - Open **Inventory Management** app.

2. Show Day 7 analytics
   - Open Reports > `IMS_Reports`
   - Open Dashboards > `IMS_Dashboards` > `Executive Inventory Overview`

3. Show Day 9 custom dashboard
   - Open **IMS Custom Dashboard** tab.
   - Highlight KPIs and low-stock queue.
   - Explain actor mapping: Admin + Inventory Manager + Warehouse Staff.

4. Show customer interaction center
   - Open **Customer Interaction Center** tab.
   - Search by a sample customer name/email.
   - Highlight order-to-invoice visibility for Sales/Order Manager.

5. Show product visual catalog
   - Open **Product Grid View** tab.
   - Highlight grid cards and image fallback logic.

6. Prove quality and readiness
   - Show test run summary:
     - 22/22 passing
     - 92% test-run coverage
   - Mention Day 9 deploy IDs and retrieval completion.

## Expected Questions and Answers

- Q: Is this aligned to use-cases and dataflow?
  - A: Yes. Components map to UC4/UC13/UC14/UC16 and DFD P2/P3/P6/P7/P8.

- Q: Can external systems still consume APIs?
  - A: Yes. Day 6 REST endpoints and connected app remain active.

- Q: What is next after this release?
  - A: See `PHASE2_ROADMAP.md`.
