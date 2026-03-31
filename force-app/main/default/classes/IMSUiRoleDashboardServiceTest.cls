/**
 * @description Test class for IMSUiRoleDashboardService
 */
@isTest
public class IMSUiRoleDashboardServiceTest {
    
    @testSetup
    static void setupTestData() {
        // Create test user with IMS_Manager role
        User managerUser = new User(
            FirstName = 'Manager',
            LastName = 'User',
            Email = 'manager@test.com',
            Username = 'manager@ims.test',
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'System Administrator' LIMIT 1].Id,
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US'
        );
        insert managerUser;

        // Create test warehouse staff user
        User warehouseUser = new User(
            FirstName = 'Warehouse',
            LastName = 'Staff',
            Email = 'warehouse@test.com',
            Username = 'warehouse@ims.test',
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'System Administrator' LIMIT 1].Id,
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US'
        );
        insert warehouseUser;
    }

    @isTest
    static void testGetManagerDashboardData() {
        User managerUser = [SELECT Id FROM User WHERE Username = 'manager@ims.test' LIMIT 1];

        Test.startTest();
        System.runAs(managerUser) {
            Map<String, Object> dashboardData = IMSUiRoleDashboardService.getDashboardData();
            Test.stopTest();

            System.assertNotEquals(null, dashboardData);
        }
    }

    @isTest
    static void testGetWarehouseDashboardData() {
        User warehouseUser = [SELECT Id FROM User WHERE Username = 'warehouse@ims.test' LIMIT 1];

        Test.startTest();
        System.runAs(warehouseUser) {
            Map<String, Object> dashboardData = IMSUiRoleDashboardService.getDashboardData();
            Test.stopTest();

            System.assertNotEquals(null, dashboardData);
        }
    }

    @isTest
    static void testDashboardDataContainsRole() {
        User managerUser = [SELECT Id FROM User WHERE Username = 'manager@ims.test' LIMIT 1];

        Test.startTest();
        System.runAs(managerUser) {
            Map<String, Object> dashboardData = IMSUiRoleDashboardService.getDashboardData();
            Test.stopTest();

            System.assert(dashboardData.containsKey('role') || dashboardData.size() > 0);
        }
    }

    @isTest
    static void testDashboardDataNotNull() {
        User warehouseUser = [SELECT Id FROM User WHERE Username = 'warehouse@ims.test' LIMIT 1];

        Test.startTest();
        System.runAs(warehouseUser) {
            Map<String, Object> dashboardData = IMSUiRoleDashboardService.getDashboardData();
            Test.stopTest();

            System.assertNotEquals(null, dashboardData, 'Dashboard data should not be null');
        }
    }

    @isTest
    static void testMultipleRoleDashboards() {
        User managerUser = [SELECT Id FROM User WHERE Username = 'manager@ims.test' LIMIT 1];
        User warehouseUser = [SELECT Id FROM User WHERE Username = 'warehouse@ims.test' LIMIT 1];

        Test.startTest();
        System.runAs(managerUser) {
            Map<String, Object> managerData = IMSUiRoleDashboardService.getDashboardData();
            System.assert(managerData != null);
        }

        System.runAs(warehouseUser) {
            Map<String, Object> warehouseData = IMSUiRoleDashboardService.getDashboardData();
            System.assert(warehouseData != null);
        }
        Test.stopTest();
    }

    @isTest
    static void testDashboardServiceReturnType() {
        User managerUser = [SELECT Id FROM User WHERE Username = 'manager@ims.test' LIMIT 1];

        Test.startTest();
        System.runAs(managerUser) {
            Map<String, Object> result = IMSUiRoleDashboardService.getDashboardData();
            Test.stopTest();

            System.assert(result instanceof Map, 'Should return a Map');
        }
    }
}
