// Create IMS users, assign to roles, and assign permission sets

System.debug('=== Starting User Setup ===');

// Get permission set IDs
Map<String, Id> permissionSetMap = new Map<String, Id>();
for (PermissionSet ps : [SELECT Id, Name FROM PermissionSet WHERE Name LIKE 'IMS%']) {
    permissionSetMap.put(ps.Name, ps.Id);
}

System.debug('Permission Sets Found:');
for (String name : permissionSetMap.keySet()) {
    System.debug('  ' + name + ' -> ' + permissionSetMap.get(name));
}

// Get role IDs
Map<String, Id> roleMap = new Map<String, Id>();
for (UserRole role : [SELECT Id, Name FROM UserRole WHERE Name LIKE 'IMS %']) {
    roleMap.put(role.Name, role.Id);
}

// Get profile ID (Standard User for IMS users)
Profile stdProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

// Define users to create with their configurations
Map<String, Map<String, String>> usersConfig = new Map<String, Map<String, String>>{
    'ims.manager@imsorg.test' => new Map<String, String>{
        'firstName' => 'IMS',
        'lastName' => 'Manager',
        'email' => 'ims.manager@example.com',
        'role' => 'IMS Manager',
        'permissionSet' => 'IMS_Inv_Manager'
    },
    'ims.procurement@imsorg.test' => new Map<String, String>{
        'firstName' => 'Procurement',
        'lastName' => 'Officer',
        'email' => 'ims.procurement@example.com',
        'role' => 'IMS Procurement Officer',
        'permissionSet' => 'IMS_Procurement'
    },
    'ims.sales@imsorg.test' => new Map<String, String>{
        'firstName' => 'Sales',
        'lastName' => 'Officer',
        'email' => 'ims.sales@example.com',
        'role' => 'IMS Sales Officer',
        'permissionSet' => 'IMS_Sales'
    },
    'ims.warehouse@imsorg.test' => new Map<String, String>{
        'firstName' => 'Warehouse',
        'lastName' => 'Staff',
        'email' => 'ims.warehouse@example.com',
        'role' => 'IMS Warehouse Staff',
        'permissionSet' => 'IMS_Staff'
    }
};

// Create users
List<User> usersToInsert = new List<User>();
System.debug('\n=== Creating Users ===');

for (String username : usersConfig.keySet()) {
    Map<String, String> config = usersConfig.get(username);
    String roleName = config.get('role');
    
    User newUser = new User(
        Username = username,
        Email = config.get('email'),
        FirstName = config.get('firstName'),
        LastName = config.get('lastName'),
        ProfileId = stdProfile.Id,
        UserRoleId = roleMap.get(roleName),
        TimeZoneSidKey = 'America/Los_Angeles',
        LocaleSidKey = 'en_US',
        EmailEncodingKey = 'UTF-8',
        LanguageLocaleKey = 'en_US'
    );
    usersToInsert.add(newUser);
    System.debug('  Created User object for: ' + username + ' with role: ' + roleName);
}

try {
    INSERT usersToInsert;
    System.debug('✓ All users inserted successfully');
    
    // Get the inserted user IDs for permission set assignment
    Map<String, Id> createdUsers = new Map<String, Id>();
    for (User u : [SELECT Id, Username FROM User WHERE Username IN :usersConfig.keySet()]) {
        createdUsers.put(u.Username, u.Id);
        System.debug('  User ID: ' + u.Username + ' -> ' + u.Id);
    }
    
    // Assign permission sets
    System.debug('\n=== Assigning Permission Sets ===');
    List<PermissionSetAssignment> paList = new List<PermissionSetAssignment>();
    
    for (String username : usersConfig.keySet()) {
        Map<String, String> config = usersConfig.get(username);
        String psName = config.get('permissionSet');
        Id userId = createdUsers.get(username);
        Id psId = permissionSetMap.get(psName);
        
        if (psId != null) {
            PermissionSetAssignment psa = new PermissionSetAssignment(
                AssigneeId = userId,
                PermissionSetId = psId
            );
            paList.add(psa);
            System.debug('  Assigned ' + psName + ' to ' + username);
        } else {
            System.debug('  WARNING: Permission set ' + psName + ' not found');
        }
    }
    
    if (!paList.isEmpty()) {
        INSERT paList;
        System.debug('✓ All permission sets assigned successfully');
    }
    
    // Final verification
    System.debug('\n=== Verification ===');
    for (User u : [SELECT Id, Username, Email, UserRoleId, IsActive FROM User WHERE Username IN :usersConfig.keySet()]) {
        System.debug('✓ ' + u.Username + ' | Role: ' + u.UserRoleId + ' | Active: ' + u.IsActive);
    }
    
} catch (Exception e) {
    System.debug('ERROR: ' + e.getMessage());
    System.debug(e.getStackTraceString());
}

System.debug('=== User Setup Complete ===');
