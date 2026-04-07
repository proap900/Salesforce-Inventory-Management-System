import { LightningElement, api, wire } from 'lwc';
import { refreshApex } from '@salesforce/apex';
import getDashboardData from '@salesforce/apex/SalesDashboardController.getDashboardData';

const PERIOD_OPTIONS = [
  { label: 'This Month', value: 'thismonth' },
  { label: 'Last 30 Days', value: 'last30' },
  { label: 'Quarter to Date', value: 'quartertodate' },
  { label: 'Year to Date', value: 'yeartodate' },
  { label: 'All Time', value: 'alltime' }
];

const DEFAULT_METRIC_ICON = 'utility:metrics';

export default class SalesDashboard extends LightningElement {
  @api pageLabel = 'Sales Dashboard';
  @api subLabel = 'Live order performance, invoicing, and revenue follow-up in one place.';

  selectedPeriodKey = 'thismonth';
  selectedWarehouseId = '';
  currencyCode = 'USD';
  periodLabel = 'This Month';
  warehouseOptions = [{ label: 'All warehouses', value: '' }];
  metricCards = [];
  orderStatusBuckets = [];
  fulfillmentStatusBuckets = [];
  invoiceStatusBuckets = [];
  priorityItems = [];
  topCustomers = [];
  recentOrders = [];
  recentInvoices = [];
  orderPipelineChart = this.buildEmptyPipelineChart();
  recoveryChart = this.buildEmptyRecoveryChart();
  isLoading = true;
  errorMessage;
  lastRefreshedAt;
  wiredDashboardResult;

  @wire(getDashboardData, {
    periodKey: '$selectedPeriodKey',
    warehouseId: '$selectedWarehouseId'
  })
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
      this.metricCards = [];
      this.orderStatusBuckets = [];
      this.fulfillmentStatusBuckets = [];
      this.invoiceStatusBuckets = [];
      this.priorityItems = [];
      this.topCustomers = [];
      this.recentOrders = [];
      this.recentInvoices = [];
      this.orderPipelineChart = this.buildEmptyPipelineChart();
      this.recoveryChart = this.buildEmptyRecoveryChart();
      this.isLoading = false;
    }
  }

  get periodOptions() {
    return PERIOD_OPTIONS;
  }

  get resolvedPageLabel() {
    const label = (this.pageLabel || '').trim();
    return label || 'Sales Dashboard';
  }

  get resolvedSubLabel() {
    const label = (this.subLabel || '').trim();
    return label || 'Live order performance, invoicing, and revenue follow-up in one place.';
  }

  get selectedWarehouseLabel() {
    if (!this.selectedWarehouseId) {
      return 'All warehouses';
    }

    const option = this.warehouseOptions.find((entry) => entry.value === this.selectedWarehouseId);
    return option ? option.label : 'All warehouses';
  }

  get scopeLabel() {
    return `${this.periodLabel} · ${this.selectedWarehouseLabel}`;
  }

  get warehouseFilterOptions() {
    return this.warehouseOptions.length > 0
      ? this.warehouseOptions
      : [{ label: 'All warehouses', value: '' }];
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

  get hasData() {
    return (
      this.metricCards.length > 0 ||
      this.orderStatusBuckets.length > 0 ||
      this.fulfillmentStatusBuckets.length > 0 ||
      this.invoiceStatusBuckets.length > 0 ||
      this.priorityItems.length > 0 ||
      this.topCustomers.length > 0 ||
      this.recentOrders.length > 0 ||
      this.recentInvoices.length > 0
    );
  }

  handlePeriodChange(event) {
    this.selectedPeriodKey = event.target.value || 'thismonth';
    this.isLoading = true;
  }

  handleWarehouseChange(event) {
    this.selectedWarehouseId = event.target.value || '';
    this.isLoading = true;
  }

  handleRefresh() {
    this.isLoading = true;
    refreshApex(this.wiredDashboardResult);
  }

  applyDashboardData(data) {
    this.currencyCode = data.currencyCode || 'USD';
    this.periodLabel = data.periodLabel || this.resolvePeriodLabel(this.selectedPeriodKey);
    this.warehouseOptions = data.warehouseOptions && data.warehouseOptions.length > 0
      ? data.warehouseOptions
      : [{ label: 'All warehouses', value: '' }];

    const summary = data.summary || {};
    this.metricCards = this.buildMetricCards(summary);
    this.orderStatusBuckets = this.mapBuckets(data.orderStatusBuckets || []);
    this.fulfillmentStatusBuckets = this.mapBuckets(data.fulfillmentStatusBuckets || []);
    this.invoiceStatusBuckets = this.mapBuckets(data.invoiceStatusBuckets || []);
    this.priorityItems = this.mapPriorityItems(data.priorityItems || []);
    this.topCustomers = this.mapTopCustomers(data.topCustomers || []);
    this.recentOrders = this.mapRecentItems(data.recentOrders || []);
    this.recentInvoices = this.mapRecentItems(data.recentInvoices || []);
    this.orderPipelineChart = this.buildOrderPipelineChart(this.orderStatusBuckets);
    this.recoveryChart = this.buildRecoveryChart(summary);
    this.lastRefreshedAt = data.refreshedAt ? new Date(data.refreshedAt) : new Date();
  }

  buildOrderPipelineChart(buckets) {
    const segments = buckets
      .filter((bucket) => Number(bucket.recordCount || 0) > 0)
      .map((bucket) => ({
        label: bucket.label,
        countDisplay: this.formatNumber(bucket.recordCount),
        percentDisplay: this.formatPercent(bucket.percent),
        barStyle: `width: ${Math.min(Math.max(Number(bucket.percent || 0), 0), 100)}%; background: ${this.chartColor(bucket.tone)};`,
        value: Number(bucket.recordCount || 0),
        tone: bucket.tone
      }));

    const safeSegments = segments.length > 0
      ? segments
      : [{
          label: 'No orders',
          countDisplay: '0',
          percentDisplay: '0.0%',
          barStyle: `width: 0%; background: ${this.chartColor('neutral')};`,
          value: 0,
          tone: 'neutral'
        }];

    return {
      totalDisplay: this.formatNumber(safeSegments.reduce((sum, segment) => sum + segment.value, 0)),
      ringStyle: this.buildRingStyle(safeSegments),
      segments: safeSegments
    };
  }

  buildRecoveryChart(summary) {
    const bookedValue = Number(summary.orderValue || 0);
    const series = [
      {
        label: 'Booked value',
        value: bookedValue,
        tone: 'accent'
      },
      {
        label: 'Invoiced value',
        value: Number(summary.invoicedValue || 0),
        tone: 'warning'
      },
      {
        label: 'Collected value',
        value: Number(summary.collectedValue || 0),
        tone: 'success'
      }
    ].map((item) => ({
      ...item,
      valueDisplay: this.formatCurrency(item.value),
      shareDisplay: this.formatPercent(bookedValue > 0 ? (item.value / bookedValue) * 100 : 0),
      barStyle: `width: ${Math.min(Math.max(bookedValue > 0 ? (item.value / bookedValue) * 100 : 0, 0), 100)}%; background: ${this.chartColor(item.tone)};`
    }));

    return {
      baseDisplay: this.formatCurrency(bookedValue),
      series
    };
  }

  buildMetricCards(summary) {
    return [
      {
        label: 'Orders',
        value: this.formatNumber(summary.orderCount),
        detail: `Coverage ${this.formatPercent(summary.invoiceCoverageRate)}`,
        tone: 'neutral',
        iconName: 'utility:product',
        className: this.metricClass('neutral')
      },
      {
        label: 'Sales Value',
        value: this.formatCurrency(summary.orderValue),
        detail: `Avg ${this.formatCurrency(summary.averageOrderValue)}`,
        tone: 'accent',
        iconName: 'utility:moneybag',
        className: this.metricClass('accent')
      },
      {
        label: 'Fulfillment Rate',
        value: this.formatPercent(summary.fulfillmentRate),
        detail: `Shipped ${this.formatNumber(summary.shippedQty)} / Ordered ${this.formatNumber(summary.orderedQty)}`,
        tone: 'success',
        iconName: 'utility:approval',
        className: this.metricClass('success')
      },
      {
        label: 'Invoiced Value',
        value: this.formatCurrency(summary.invoicedValue),
        detail: `Invoices ${this.formatNumber(summary.invoiceCount)}`,
        tone: 'neutral',
        iconName: 'utility:moneybag',
        className: this.metricClass('neutral')
      },
      {
        label: 'Collected Value',
        value: this.formatCurrency(summary.collectedValue),
        detail: `Collection ${this.formatPercent(summary.collectionRate)}`,
        tone: 'success',
        iconName: 'utility:check',
        className: this.metricClass('success')
      },
      {
        label: 'Overdue Invoices',
        value: this.formatNumber(summary.overdueInvoiceCount),
        detail: `Due soon ${this.formatNumber(summary.dueSoonInvoiceCount)}`,
        tone: 'warning',
        iconName: 'utility:warning',
        className: this.metricClass('warning')
      }
    ];
  }

  mapBuckets(buckets) {
    return buckets.map((bucket) => {
      const percent = Number(bucket.percent || 0);
      return {
        ...bucket,
        countDisplay: this.formatNumber(bucket.recordCount),
        totalDisplay: this.formatCurrency(bucket.totalValue),
        percentDisplay: this.formatPercent(percent),
        barStyle: `width: ${Math.min(Math.max(percent, 0), 100)}%;`,
        toneClass: this.toneClass(bucket.tone)
      };
    });
  }

  mapPriorityItems(items) {
    return items.map((item) => ({
      ...item,
      countDisplay: this.formatNumber(item.count),
      severityClass: this.priorityClass(item.severity)
    }));
  }

  mapTopCustomers(items) {
    const maxTotal = items.reduce((largest, item) => Math.max(largest, Number(item.totalValue || 0)), 0);

    return items.map((item, index) => {
      const totalValue = Number(item.totalValue || 0);
      const share = maxTotal > 0 ? (totalValue / maxTotal) * 100 : 0;
      return {
        ...item,
        rank: index + 1,
        orderCountDisplay: this.formatNumber(item.orderCount),
        totalValueDisplay: this.formatCurrency(item.totalValue),
        averageOrderValueDisplay: this.formatCurrency(item.averageOrderValue),
        shareStyle: `width: ${Math.min(Math.max(share, 0), 100)}%;`
      };
    });
  }

  mapRecentItems(items) {
    return items.map((item) => ({
      ...item,
      amountDisplay: this.formatCurrency(item.amount),
      dateDisplay: this.formatDate(item.dateValue),
      toneClass: this.toneClass(item.tone)
    }));
  }

  resolvePeriodLabel(periodKey) {
    const option = PERIOD_OPTIONS.find((entry) => entry.value === periodKey);
    return option ? option.label : 'This Month';
  }

  formatNumber(value) {
    return new Intl.NumberFormat('en-US', {
      maximumFractionDigits: 0
    }).format(Number(value || 0));
  }

  formatPercent(value) {
    return `${Number(value || 0).toFixed(1)}%`;
  }

  formatCurrency(value) {
    return new Intl.NumberFormat('en-US', {
      style: 'currency',
      currency: this.currencyCode || 'USD',
      maximumFractionDigits: 0
    }).format(Number(value || 0));
  }

  formatDate(value) {
    if (!value) {
      return 'N/A';
    }

    return new Intl.DateTimeFormat('en-US', {
      month: 'short',
      day: '2-digit',
      year: 'numeric'
    }).format(new Date(value));
  }

  buildRingStyle(segments) {
    const total = segments.reduce((sum, segment) => sum + Number(segment.value || 0), 0);
    if (total <= 0) {
      return 'background: radial-gradient(circle at center, #e2e8f0 0%, #e2e8f0 54%, #cbd5e1 55%, #cbd5e1 100%);';
    }

    let accumulated = 0;
    const slices = segments.map((segment) => {
      const value = Number(segment.value || 0);
      const start = (accumulated / total) * 360;
      accumulated += value;
      const end = (accumulated / total) * 360;
      return `${this.chartColor(segment.tone)} ${start.toFixed(1)}deg ${end.toFixed(1)}deg`;
    });

    return `background: conic-gradient(${slices.join(', ')});`;
  }

  chartColor(tone) {
    if (tone === 'success') {
      return '#0f766e';
    }

    if (tone === 'warning') {
      return '#b45309';
    }

    if (tone === 'critical') {
      return '#b91c1c';
    }

    if (tone === 'accent') {
      return '#1d4ed8';
    }

    return '#64748b';
  }

  buildEmptyPipelineChart() {
    return {
      totalDisplay: '0',
      ringStyle: 'background: radial-gradient(circle at center, #e2e8f0 0%, #e2e8f0 54%, #cbd5e1 55%, #cbd5e1 100%);',
      segments: [{
        label: 'No orders',
        countDisplay: '0',
        percentDisplay: '0.0%',
        barStyle: 'width: 0%; background: #64748b;',
        value: 0,
        tone: 'neutral'
      }]
    };
  }

  buildEmptyRecoveryChart() {
    return {
      baseDisplay: '$0',
      series: [
        {
          label: 'Booked value',
          valueDisplay: '$0',
          shareDisplay: '0.0%',
          barStyle: 'width: 0%; background: #1d4ed8;'
        },
        {
          label: 'Invoiced value',
          valueDisplay: '$0',
          shareDisplay: '0.0%',
          barStyle: 'width: 0%; background: #b45309;'
        },
        {
          label: 'Collected value',
          valueDisplay: '$0',
          shareDisplay: '0.0%',
          barStyle: 'width: 0%; background: #0f766e;'
        }
      ]
    };
  }

  metricClass(tone) {
    return `metric-card metric-card--${tone}`;
  }

  toneClass(tone) {
    if (tone === 'success') {
      return 'status-pill status-pill--success';
    }

    if (tone === 'warning') {
      return 'status-pill status-pill--warning';
    }

    if (tone === 'critical') {
      return 'status-pill status-pill--critical';
    }

    if (tone === 'accent') {
      return 'status-pill status-pill--accent';
    }

    return 'status-pill status-pill--neutral';
  }

  priorityClass(severity) {
    if (severity === 'critical') {
      return 'priority-card priority-card--critical';
    }

    if (severity === 'warning') {
      return 'priority-card priority-card--warning';
    }

    return 'priority-card priority-card--info';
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