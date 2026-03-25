// Setup script to create users and assign to roles

// Get role IDs
Map<String, String> roleMap = new Map<String, String>();
for (UserRole role : [SELECT Id, Name FROM UserRole WHERE Name LIKE 'IMS %']) {
    roleMap.put(role.Name, role.Id);
}

System.debug('=== IMS Roles Found ===');
for (String name : roleMap.keySet()) {
    System.debug(name + ' -> ' + roleMap.get(name));
}

// Define users to create (username pattern: ims.<role>@org.test)
Map<String, String> usersToCreate = new Map<String, String>{
    'IMS Manager' => 'ims.manager',
    'IMS Procurement Officer' => 'ims.procurement',
    'IMS Sales Officer' => 'ims.sales',
    'IMS Warehouse Staff' => 'ims.warehouse'
};

System.debug('\n=== Current Active Users ===');
Set<String> existingUsernames = new Set<String>();
for (User u : [SELECT Id, Username, Email, UserRoleId FROM User WHERE IsActive = true]) {
    existingUsernames.add(u.Username);
    System.debug(u.Username + ' | Email: ' + u.Email + ' | RoleId: ' + u.UserRoleId);
}

System.debug('\n=== Summary ===');
System.debug('Total active users: ' + existingUsernames.size());
System.debug('Total IMS roles: ' + roleMap.size());
System.debug('Users to map/create: ' + usersToCreate.size());

// Show which users need to be created
System.debug('\n=== User Creation Plan ===');
for (String role : usersToCreate.keySet()) {
    String username = usersToCreate.get(role) + '@imsorg.test';
    if (existingUsernames.contains(username)) {
        System.debug('✓ ' + username + ' already exists');
    } else {
        System.debug('✗ ' + username + ' needs to be created for role: ' + role);
    }
}
