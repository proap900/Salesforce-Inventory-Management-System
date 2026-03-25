// Update the remaining IMS users with correct email

System.debug('=== Updating IMS Manager and Warehouse Staff Emails ===');

List<User> usersToUpdate = [
    SELECT Id, FirstName, LastName, Email, UserRoleId
    FROM User
    WHERE Username IN ('ims.manager+1773722983500@example.com', 'ims.staff+1773722983500@example.com')
];

System.debug('Found ' + usersToUpdate.size() + ' users to update');

for (User u : usersToUpdate) {
    u.Email = 'pandeyaayush1234@gmail.com';
    System.debug('  Updating ' + u.FirstName + ' ' + u.LastName + ' email to pandeyaayush1234@gmail.com');
}

try {
    UPDATE usersToUpdate;
    System.debug('✓ Users updated successfully');
    
    // Verify
    System.debug('\n=== Verification ===');
    for (User u : [SELECT FirstName, LastName, Email FROM User WHERE FirstName = 'IMS' ORDER BY LastName]) {
        System.debug('✓ ' + u.FirstName + ' ' + u.LastName + ' | ' + u.Email);
    }
} catch (Exception e) {
    System.debug('ERROR: ' + e.getMessage());
}
