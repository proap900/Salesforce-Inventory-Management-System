Id minAccessProfileId = [SELECT Id FROM Profile WHERE Name = 'Minimum Access - Salesforce' LIMIT 1].Id;
List<User> usersToUpdate = [
    SELECT Id, Alias, ProfileId
    FROM User
    WHERE Alias IN ('imsmgr','imsstf')
];
for (User u : usersToUpdate) {
    u.ProfileId = minAccessProfileId;
}
if (!usersToUpdate.isEmpty()) {
    update usersToUpdate;
}
System.debug('Updated profiles for users: ' + usersToUpdate.size());
