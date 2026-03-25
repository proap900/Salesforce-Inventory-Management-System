// Query current active users
List<User> activeUsers = [SELECT Id, Username, Email, IsActive, UserRoleId FROM User WHERE IsActive = true ORDER BY Username];

System.debug('Active Users:');
for (User u : activeUsers) {
    System.debug(u.Username + ' | ' + u.Email + ' | Role: ' + u.UserRoleId);
}

System.debug('Total active users: ' + activeUsers.size());
