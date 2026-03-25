// Reuse existing users and assign to IMS roles with correct names and email

System.debug('=== IMS User Setup: Reusing Existing Users ===');

// Get IMS role IDs
Map<String, String> roleMap = new Map<String, String>();
for (UserRole role : [SELECT Id, Name FROM UserRole WHERE Name LIKE 'IMS %']) {
    roleMap.put(role.Name, role.Id);
}

System.debug('\nIMS Roles available:');
for (String name : roleMap.keySet()) {
    System.debug('  ' + name + ' -> ' + roleMap.get(name));
}

// Get the 4 users we'll repurpose
List<User> usersToUpdate = [
    SELECT Id, Username, FirstName, LastName, Email, UserRoleId 
    FROM User 
    WHERE Username IN (
        'ims.manager+1773722983500@example.com',
        'ims.staff+1773722983500@example.com',
        'integration@00ddl00000qaopgua2.com',
        'insightssecurity@00ddl00000qaopgua2.com'
    )
    ORDER BY Username
];

System.debug('\nUsers found to repurpose: ' + usersToUpdate.size());
for (User u : usersToUpdate) {
    System.debug('  ' + u.Username + ' (ID: ' + u.Id + ')');
}

// Define role assignments
Map<String, Map<String, Object>> roleAssignments = new Map<String, Map<String, Object>>{
    'ims.manager+1773722983500@example.com' => new Map<String, Object>{
        'firstName' => 'IMS',
        'lastName' => 'Manager',
        'email' => 'pandeyaayush1234@gmail.com',
        'role' => 'IMS Manager'
    },
    'ims.staff+1773722983500@example.com' => new Map<String, Object>{
        'firstName' => 'IMS',
        'lastName' => 'Warehouse Staff',
        'email' => 'pandeyaayush1234@gmail.com',
        'role' => 'IMS Warehouse Staff'
    },
    'integration@00ddl00000qaopgua2.com' => new Map<String, Object>{
        'firstName' => 'IMS',
        'lastName' => 'Procurement Officer',
        'email' => 'pandeyaayush1234@gmail.com',
        'role' => 'IMS Procurement Officer'
    },
    'insightssecurity@00ddl00000qaopgua2.com' => new Map<String, Object>{
        'firstName' => 'IMS',
        'lastName' => 'Sales Officer',
        'email' => 'pandeyaayush1234@gmail.com',
        'role' => 'IMS Sales Officer'
    }
};

// Update users with roles and names
System.debug('\n=== Updating Users ===');
List<User> usersForUpdate = new List<User>();

for (User u : usersToUpdate) {
    if (roleAssignments.containsKey(u.Username)) {
        Map<String, Object> assignment = roleAssignments.get(u.Username);
        String roleName = (String)assignment.get('role');
        
        u.FirstName = (String)assignment.get('firstName');
        u.LastName = (String)assignment.get('lastName');
        u.Email = (String)assignment.get('email');
        u.UserRoleId = roleMap.get(roleName);
        
        usersForUpdate.add(u);
        System.debug('  Updated: ' + u.FirstName + ' ' + u.LastName + ' -> ' + roleName);
    }
}

try {
    UPDATE usersForUpdate;
    System.debug('\n✓ All users updated successfully');
    
    // Assign permission sets based on roles
    System.debug('\n=== Assigning Permission Sets ===');
    
    Map<String, String> roleToPermissionSet = new Map<String, String>{
        'IMS Manager' => 'IMS_Inv_Manager',
        'IMS Warehouse Staff' => 'IMS_Staff',
        'IMS Procurement Officer' => 'IMS_Procurement',
        'IMS Sales Officer' => 'IMS_Sales'
    };
    
    // Get permission set IDs
    Map<String, String> psMap = new Map<String, String>();
    for (PermissionSet ps : [SELECT Id, Name FROM PermissionSet WHERE Name IN :roleToPermissionSet.values()]) {
        psMap.put(ps.Name, ps.Id);
    }
    
    // Assign permission sets
    List<PermissionSetAssignment> paList = new List<PermissionSetAssignment>();
    
    for (User u : usersForUpdate) {
        // Get the role name for this user
        String roleName = null;
        for (String username : roleAssignments.keySet()) {
            if (username == u.Username) {
                roleName = (String)roleAssignments.get(username).get('role');
                break;
            }
        }
        
        if (roleName != null && roleToPermissionSet.containsKey(roleName)) {
            String psName = roleToPermissionSet.get(roleName);
            String psId = psMap.get(psName);
            
            // Check if already assigned
            List<PermissionSetAssignment> existing = [
                SELECT Id FROM PermissionSetAssignment 
                WHERE AssigneeId = :u.Id AND PermissionSetId = :psId
            ];
            
            if (existing.isEmpty()) {
                paList.add(new PermissionSetAssignment(
                    AssigneeId = u.Id,
                    PermissionSetId = psId
                ));
                System.debug('  Assigning ' + psName + ' to ' + u.FirstName + ' ' + u.LastName);
            } else {
                System.debug('  ' + psName + ' already assigned to ' + u.FirstName + ' ' + u.LastName);
            }
        }
    }
    
    if (!paList.isEmpty()) {
        INSERT paList;
        System.debug('\n✓ All permission sets assigned');
    }
    
    // Verification
    System.debug('\n=== Final Verification ===');
    for (User u : [
        SELECT Id, FirstName, LastName, Username, Email, UserRoleId 
        FROM User 
        WHERE Username IN :roleAssignments.keySet()
        ORDER BY LastName
    ]) {
        UserRole role = new Map<String, UserRole>([
            SELECT Id, Name FROM UserRole WHERE Id = :u.UserRoleId
        ]).get(u.UserRoleId);
        
        String roleName = (role != null) ? role.Name : 'N/A';
        System.debug('✓ ' + u.FirstName + ' ' + u.LastName + ' | Email: ' + u.Email + ' | Role: ' + roleName);
    }
    
} catch (Exception e) {
    System.debug('ERROR: ' + e.getMessage());
    System.debug(e.getStackTraceString());
}

System.debug('\n=== User Setup Complete ===');
