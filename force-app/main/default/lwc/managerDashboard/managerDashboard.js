import { LightningElement, api, wire } from 'lwc';
import { refreshApex } from '@salesforce/apex';
import getDashboardData from '@salesforce/apex/ManagerDashboardController.getDashboardData';

export default class ManagerDashboard extends LightningElement {
  @api pageLabel = 'Manager Dashboard';
  @api subLabel = 'Live inventory, requests, and stock movement at a glance.';

  summary;
  metricCards = [];
  alertCards = [];
  lowStockItems = [];
  pendingRequests = [];
  recentTransactions = [];
  isLoading = true;
  errorMessage;
  lastRefreshedAt;

  wiredDashboardResult;

  @wire(getDashboardData)
  wiredDashboard(result) {
    this.wiredDashboardResult = result;
    const { data, error } = result;

    if (data) {
      this.applyDashboardData(data);
      this.errorMessage = null;
      this.isLoading = false;
      return;
    }

    if (error) {
      this.errorMessage = this.reduceError(error);
      this.summary = null;
      this.metricCards = [];
      this.alertCards = [];
      this.lowStockItems = [];
      this.pendingRequests = [];
      this.recentTransactions = [];
      this.isLoading = false;
    }
  }

  get hasData() {
    return this.metricCards.length > 0 || this.alertCards.length > 0 || this.pendingRequests.length > 0 || this.recentTransactions.length > 0;
  }

  get resolvedPageLabel() {
    const label = (this.pageLabel || '').trim();
    return label || 'Manager Dashboard';
  }

  get resolvedSubLabel() {
    const label = (this.subLabel || '').trim();
    return label || null;
  }

  get lastUpdatedLabel() {
    if (!this.lastRefreshedAt) {
      return 'Last refreshed just now';
    }

    return `Last refreshed ${new Intl.DateTimeFormat('en-US', {
      month: 'short',
      day: '2-digit',
      hour: '2-digit',
      minute: '2-digit'
    }).format(this.lastRefreshedAt)}`;
  }

  handleRefresh() {
    this.isLoading = true;
    refreshApex(this.wiredDashboardResult);
  }

  applyDashboardData(data) {
    this.summary = data.summary || {};
    this.lowStockItems = this.mapLowStockItems(data.lowStockItems || []);
    this.pendingRequests = this.mapPendingRequests(data.pendingRequests || []);
    this.recentTransactions = this.mapRecentTransactions(data.recentTransactions || []);
    this.alertCards = this.mapAlerts(data.alerts || []);
    this.metricCards = this.buildMetricCards(this.summary);
    this.lastRefreshedAt = data.refreshedAt ? new Date(data.refreshedAt) : new Date();
  }

  buildMetricCards(summary) {
    return [
      {
        label: 'Inventory SKUs',
        value: this.formatNumber(summary.inventoryCount),
        detail: `${this.formatNumber(summary.warehouseCount)} active warehouses`,
        tone: 'neutral',
        iconName: 'utility:product',
        className: this.metricClass('neutral')
      },
      {
        label: 'On Hand Qty',
        value: this.formatNumber(summary.totalOnHandQty),
        detail: `Reserved ${this.formatNumber(summary.totalReservedQty)}`,
        tone: 'accent',
        iconName: 'utility:inventory',
        className: this.metricClass('accent')
      },
      {
        label: 'Available Qty',
        value: this.formatNumber(summary.totalAvailableQty),
        detail: `Utilization ${this.formatPercent(summary.utilizationPercent)}`,
        tone: 'success',
        iconName: 'utility:metrics',
        className: this.metricClass('success')
      },
      {
        label: 'Low Stock Items',
        value: this.formatNumber(summary.lowStockCount),
        detail: `Overstock ${this.formatNumber(summary.overStockCount)}`,
        tone: 'warning',
        iconName: 'utility:warning',
        className: this.metricClass('warning')
      },
      {
        label: 'Pending Requests',
        value: this.formatNumber(summary.pendingRequestCount),
        detail: `Transfers ${this.formatNumber(summary.transferBacklogCount)} | Stale ${this.formatNumber(summary.staleRequestCount)}`,
        tone: 'neutral',
        iconName: 'utility:approval',
        className: this.metricClass('neutral')
      },
      {
        label: 'Decisions Today',
        value: this.formatNumber(summary.decisionTodayCount),
        detail: `Approved ${this.formatNumber(summary.approvedTodayCount)} / Rejected ${this.formatNumber(summary.rejectedTodayCount)}`,
        tone: 'success',
        iconName: 'utility:check',
        className: this.metricClass('success')
      }
    ];
  }

  mapAlerts(alerts) {
    return alerts.map((alertItem, index) => ({
      id: `alert-${index}`,
      title: alertItem.title,
      message: alertItem.message,
      severity: alertItem.severity,
      className: this.alertClass(alertItem.severity),
      badgeClass: this.badgeClass(alertItem.severity)
    }));
  }

  mapLowStockItems(items) {
    return items.map((item) => ({
      ...item,
      recordUrl: `/${item.recordId}`,
      inventoryLabel: item.inventoryName || 'Inventory record'
    }));
  }

  mapPendingRequests(items) {
    return items.map((item) => ({
      ...item,
      recordUrl: `/${item.recordId}`,
      waitingLabel: this.formatWaitingLabel(item.waitingHours),
      requestLabel: item.requestNumber || 'Request'
    }));
  }

  mapRecentTransactions(items) {
    return items.map((item) => ({
      ...item,
      recordUrl: `/${item.recordId}`,
      transactionLabel: item.transactionNumber || 'Transaction',
      transactionDateLabel: item.transactionDate
        ? new Intl.DateTimeFormat('en-US', {
            month: 'short',
            day: '2-digit',
            hour: '2-digit',
            minute: '2-digit'
          }).format(new Date(item.transactionDate))
        : 'N/A'
    }));
  }

  formatNumber(value) {
    const numericValue = Number(value || 0);
    return new Intl.NumberFormat('en-US', {
      maximumFractionDigits: 0
    }).format(numericValue);
  }

  formatPercent(value) {
    const numericValue = Number(value || 0);
    return `${numericValue.toFixed(1)}%`;
  }

  formatWaitingLabel(hoursValue) {
    const hours = Number(hoursValue || 0);
    if (hours <= 0) {
      return 'Today';
    }

    if (hours < 24) {
      return `${hours}h`;
    }

    const days = Math.floor(hours / 24);
    const remainder = hours % 24;
    return remainder === 0 ? `${days}d` : `${days}d ${remainder}h`;
  }

  alertClass(severity) {
    if (severity === 'critical') {
      return 'alert-card alert-card--critical';
    }

    if (severity === 'warning') {
      return 'alert-card alert-card--warning';
    }

    return 'alert-card alert-card--info';
  }

  badgeClass(severity) {
    if (severity === 'critical') {
      return 'severity-pill severity-pill--critical';
    }

    if (severity === 'warning') {
      return 'severity-pill severity-pill--warning';
    }

    return 'severity-pill severity-pill--info';
  }

  metricClass(tone) {
    return `metric-card metric-card--${tone}`;
  }

  reduceError(error) {
    if (!error) {
      return 'Unable to load dashboard due to an unexpected error.';
    }

    if (Array.isArray(error.body)) {
      return error.body.map((entry) => entry.message).join(', ');
    }

    if (error.body?.message) {
      return error.body.message;
    }

    if (error.message) {
      return error.message;
    }

    return 'Unable to load dashboard due to an unexpected error.';
  }
}
