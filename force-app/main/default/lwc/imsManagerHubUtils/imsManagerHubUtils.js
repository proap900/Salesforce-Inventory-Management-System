const CHIP_DEFINITIONS = [
  {
    key: "approvals",
    label: "Pending Approvals",
    valueKey: "pendingApprovals",
    chipClass: "hero-chip tone-blue"
  },
  {
    key: "salesOrders",
    label: "Open Sales Orders",
    valueKey: "openSalesOrders",
    chipClass: "hero-chip tone-green"
  },
  {
    key: "purchaseOrders",
    label: "Open Purchase Orders",
    valueKey: "openPurchaseOrders",
    chipClass: "hero-chip tone-amber"
  },
  {
    key: "lowStock",
    label: "Low Stock Items",
    valueKey: "lowStockItems",
    chipClass: "hero-chip tone-red"
  }
];

export function buildHeaderChips(metrics = {}) {
  return CHIP_DEFINITIONS.map((chip) => ({
    key: chip.key,
    label: chip.label,
    value: metrics[chip.valueKey] ?? 0,
    chipClass: chip.chipClass
  }));
}

export function formatLastRefreshedLabel(lastRefreshedAt) {
  if (!lastRefreshedAt) {
    return "Not refreshed yet";
  }

  return new Intl.DateTimeFormat(undefined, {
    year: "numeric",
    month: "short",
    day: "2-digit",
    hour: "2-digit",
    minute: "2-digit"
  }).format(lastRefreshedAt);
}
