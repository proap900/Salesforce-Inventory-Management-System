// Revert user role assignments and prepare for profile-based approach

System.debug('=== Reverting User Role Assignments ===');

// Get all IMS users
List<User> imsUsers = [
    SELECT Id, FirstName, LastName, Username, UserRoleId
    FROM User
    WHERE FirstName = 'IMS'
];

System.debug('Found ' + imsUsers.size() + ' IMS users to revert');

for (User u : imsUsers) {
    System.debug('  Revoking role from: ' + u.FirstName + ' ' + u.LastName + ' (' + u.Username + ')');
    u.UserRoleId = null;
}

try {
    UPDATE imsUsers;
    System.debug('✓ All user role assignments reverted successfully');
    
    // Verification
    System.debug('\n=== Verification ===');
    for (User u : [SELECT FirstName, LastName, UserRoleId FROM User WHERE FirstName = 'IMS']) {
        System.debug('✓ ' + u.FirstName + ' ' + u.LastName + ' | Role: ' + (u.UserRoleId == null ? 'NONE' : u.UserRoleId));
    }
} catch (Exception e) {
    System.debug('ERROR: ' + e.getMessage());
    System.debug(e.getStackTraceString());
}

System.debug('\n=== Revert Complete ===');
System.debug('Users are now ready for profile-based access control');
System.debug('Next: Create custom profiles with IMS permission sets');
