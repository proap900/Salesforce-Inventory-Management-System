List<User> usersToUpdate = new List<User>();
Map<String, User> usersByAlias = new Map<String, User>();
for (User userRecord : [SELECT Id, Alias, ManagerId FROM User WHERE Alias IN ('imsmgr', 'imsstf', 'pan')]) {
    usersByAlias.put(userRecord.Alias, userRecord);
}
if (usersByAlias.containsKey('imsstf') && usersByAlias.containsKey('imsmgr')) {
    User staffUser = usersByAlias.get('imsstf');
    if (staffUser.ManagerId != usersByAlias.get('imsmgr').Id) {
        staffUser.ManagerId = usersByAlias.get('imsmgr').Id;
        usersToUpdate.add(staffUser);
    }
}
if (usersByAlias.containsKey('imsmgr') && usersByAlias.containsKey('pan')) {
    User managerUser = usersByAlias.get('imsmgr');
    if (managerUser.ManagerId != usersByAlias.get('pan').Id) {
        managerUser.ManagerId = usersByAlias.get('pan').Id;
        usersToUpdate.add(managerUser);
    }
}
if (!usersToUpdate.isEmpty()) {
    update usersToUpdate;
}
System.debug('Day 5 hierarchy configured: ' + usersToUpdate.size() + ' user(s) updated.');
