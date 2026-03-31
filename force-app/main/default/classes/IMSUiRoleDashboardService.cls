public with sharing class IMSUiRoleDashboardService {
  public static IMSUiController.ProcurementDashboardDTO getProcurementDashboard(
    Integer limitSize
  ) {
    return IMSUiProcurementDashboardService.getProcurementDashboard(limitSize);
  }

  public static IMSUiController.ManagerDashboardDTO getManagerDashboard(
    Integer limitSize
  ) {
    return IMSUiManagerDashboardService.getManagerDashboard(limitSize);
  }

  public static Id updatePoLineReceivedQty(Id poLineId, Decimal receivedQty) {
    return IMSUiProcurementDashboardService.updatePoLineReceivedQty(
      poLineId,
      receivedQty
    );
  }

  public static IMSUiController.WarehouseStaffDashboardDTO getWarehouseStaffDashboard(
    Integer limitSize
  ) {
    return IMSUiWarehouseDashboardService.getWarehouseStaffDashboard(limitSize);
  }

  public static IMSUiController.SalesOfficerDashboardDTO getSalesOfficerDashboard(
    Integer limitSize
  ) {
    return IMSUiSalesDashboardService.getSalesOfficerDashboard(limitSize);
  }
}
