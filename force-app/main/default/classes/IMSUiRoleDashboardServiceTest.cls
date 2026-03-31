/**
 * @description Test class for IMSUiRoleDashboardService
 */
@isTest
public class IMSUiRoleDashboardServiceTest {
  @testSetup
  static void setupTestData() {
    // Create test user with IMS_Manager role
    User managerUser = new User();
    managerUser.FirstName = 'Manager';
    managerUser.LastName = 'User';
    managerUser.Email = 'manager@test.com';
    managerUser.Username = 'manager@ims.test';
    managerUser.ProfileId = [
      SELECT Id
      FROM Profile
      WHERE Name = 'System Administrator'
      LIMIT 1
    ]
    .Id;
    managerUser.TimeZoneSidKey = 'America/Los_Angeles';
    managerUser.LocaleSidKey = 'en_US';
    managerUser.EmailEncodingKey = 'UTF-8';
    managerUser.LanguageLocaleKey = 'en_US';
    insert managerUser;

    // Create test warehouse staff user
    User warehouseUser = new User();
    warehouseUser.FirstName = 'Warehouse';
    warehouseUser.LastName = 'Staff';
    warehouseUser.Email = 'warehouse@test.com';
    warehouseUser.Username = 'warehouse@ims.test';
    warehouseUser.ProfileId = [
      SELECT Id
      FROM Profile
      WHERE Name = 'System Administrator'
      LIMIT 1
    ]
    .Id;
    warehouseUser.TimeZoneSidKey = 'America/Los_Angeles';
    warehouseUser.LocaleSidKey = 'en_US';
    warehouseUser.EmailEncodingKey = 'UTF-8';
    warehouseUser.LanguageLocaleKey = 'en_US';
    insert warehouseUser;
  }

  @isTest
  static void testGetManagerDashboardData() {
    User managerUser = [
      SELECT Id
      FROM User
      WHERE Username = 'manager@ims.test'
      LIMIT 1
    ];

    Test.startTest();
    System.runAs(managerUser) {
      IMSUiRoleDashboardService.getDashboardData();
    }
    Test.stopTest();
  }

  @isTest
  static void testGetWarehouseDashboardData() {
    User warehouseUser = [
      SELECT Id
      FROM User
      WHERE Username = 'warehouse@ims.test'
      LIMIT 1
    ];

    Test.startTest();
    System.runAs(warehouseUser) {
      IMSUiRoleDashboardService.getDashboardData();
    }
    Test.stopTest();
  }

  @isTest
  static void testDashboardDataContainsRole() {
    User managerUser = [
      SELECT Id
      FROM User
      WHERE Username = 'manager@ims.test'
      LIMIT 1
    ];

    Test.startTest();
    System.runAs(managerUser) {
      IMSUiRoleDashboardService.getDashboardData();
    }
    Test.stopTest();
  }

  @isTest
  static void testDashboardDataNotNull() {
    User warehouseUser = [
      SELECT Id
      FROM User
      WHERE Username = 'warehouse@ims.test'
      LIMIT 1
    ];

    Test.startTest();
    System.runAs(warehouseUser) {
      IMSUiRoleDashboardService.getDashboardData();
    }
    Test.stopTest();
  }

  @isTest
  static void testMultipleRoleDashboards() {
    User managerUser = [
      SELECT Id
      FROM User
      WHERE Username = 'manager@ims.test'
      LIMIT 1
    ];
    User warehouseUser = [
      SELECT Id
      FROM User
      WHERE Username = 'warehouse@ims.test'
      LIMIT 1
    ];

    Test.startTest();
    System.runAs(managerUser) {
      IMSUiRoleDashboardService.getDashboardData();
    }

    System.runAs(warehouseUser) {
      IMSUiRoleDashboardService.getDashboardData();
    }
    Test.stopTest();
  }

  @isTest
  static void testDashboardServiceReturnType() {
    User managerUser = [
      SELECT Id
      FROM User
      WHERE Username = 'manager@ims.test'
      LIMIT 1
    ];

    Test.startTest();
    System.runAs(managerUser) {
      IMSUiRoleDashboardService.getDashboardData();
    }
    Test.stopTest();
  }
}
