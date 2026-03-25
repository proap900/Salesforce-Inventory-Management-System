// Assign existing admin user to IMS Manager role
// Due to license limits, we'll use the existing System Admin user

System.debug('=== Assigning Roles to Existing Users ===');

// Get IMS roles
Map<String, Id> roleMap = new Map<String, Id>();
for (UserRole role : [SELECT Id, Name FROM UserRole WHERE Name LIKE 'IMS %']) {
    roleMap.put(role.Name, role.Id);
}

System.debug('IMS Roles:');
for (String name : roleMap.keySet()) {
    System.debug('  ' + name + ' -> ' + roleMap.get(name));
}

// Get System Admin profile
Profile adminProfile = [SELECT Id FROM Profile WHERE Name = 'System Administrator' LIMIT 1];

// Get the org's System Admin user
List<User> adminUsers = [SELECT Id, Username, Email, UserRoleId, ProfileId FROM User 
                         WHERE ProfileId = :adminProfile.Id AND IsActive = true 
                         LIMIT 1];

if (adminUsers.size() > 0) {
    User adminUser = adminUsers[0];
    System.debug('\n✓ Found System Admin user: ' + adminUser.Username);
    
    // Assign IMS Manager role to the admin user
    try {
        adminUser.UserRoleId = roleMap.get('IMS Manager');
        UPDATE adminUser;
        System.debug('✓ Assigned IMS Manager role to: ' + adminUser.Username);
    } catch (Exception e) {
        System.debug('ERROR assigning role: ' + e.getMessage());
    }
    
    // Also assign IMS_Inv_Manager permission set
    System.debug('\n=== Assigning Permission Sets ===');
    PermissionSet ps = [SELECT Id FROM PermissionSet WHERE Name = 'IMS_Inv_Manager' LIMIT 1];
    
    // Check if already assigned
    List<PermissionSetAssignment> existingAssignments = [
        SELECT Id FROM PermissionSetAssignment 
        WHERE AssigneeId = :adminUser.Id 
        AND PermissionSetId = :ps.Id
    ];
    
    if (existingAssignments.isEmpty()) {
        try {
            PermissionSetAssignment psa = new PermissionSetAssignment(
                AssigneeId = adminUser.Id,
                PermissionSetId = ps.Id
            );
            INSERT psa;
            System.debug('✓ Assigned IMS_Inv_Manager permission set to: ' + adminUser.Username);
        } catch (Exception e) {
            System.debug('ERROR assigning permission set: ' + e.getMessage());
        }
    } else {
        System.debug('✓ IMS_Inv_Manager permission set already assigned');
    }
    
  System.debug('\n=== Final Verification ===');
    User updatedUser = [SELECT Id, Username, UserRoleId FROM User WHERE Id = :adminUser.Id];
    System.debug('✓ ' + updatedUser.Username + ' | Role ID: ' + updatedUser.UserRoleId);
    
} else {
    System.debug('ERROR: No System Admin user found');
}

System.debug('\n=== Note: License Limit Reached ===');
System.debug('The org license limit prevents creating additional IMS-specific users.');
System.debug('Consider:');
System.debug('  1. Removing unused system integration users if possible');
System.debug('  2. Using profiles and permission sets for access control');
System.debug('  3. Requesting additional user licenses from Salesforce');
