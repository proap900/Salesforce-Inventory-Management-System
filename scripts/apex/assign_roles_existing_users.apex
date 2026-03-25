Map<String, Id> roleByName = new Map<String, Id>();
for (UserRole r : [
    SELECT Id, Name
    FROM UserRole
    WHERE Name IN ('IMS Operations Manager', 'IMS Warehouse Staff')
]) {
    roleByName.put(r.Name, r.Id);
}

List<User> usersToUpdate = new List<User>();
for (User u : [SELECT Id, Alias, UserRoleId FROM User WHERE Alias IN ('imsmgr','imsstf')]) {
    if (u.Alias == 'imsmgr' && roleByName.containsKey('IMS Operations Manager') && u.UserRoleId != roleByName.get('IMS Operations Manager')) {
        u.UserRoleId = roleByName.get('IMS Operations Manager');
        usersToUpdate.add(u);
    }
    if (u.Alias == 'imsstf' && roleByName.containsKey('IMS Warehouse Staff') && u.UserRoleId != roleByName.get('IMS Warehouse Staff')) {
        u.UserRoleId = roleByName.get('IMS Warehouse Staff');
        usersToUpdate.add(u);
    }
}

if (!usersToUpdate.isEmpty()) {
    update usersToUpdate;
}
System.debug('Updated user roles count: ' + usersToUpdate.size());
