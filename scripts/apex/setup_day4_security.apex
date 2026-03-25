Id stdProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id;
User adminUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];

String ts = String.valueOf(Datetime.now().getTime());

List<User> usersToInsert = new List<User>();
Map<String, Id> aliasToUserId = new Map<String, Id>();

for (User existingUser : [
    SELECT Id, Alias
    FROM User
    WHERE Alias IN ('imsmgr', 'imsstf')
]) {
    aliasToUserId.put(existingUser.Alias, existingUser.Id);
}

if (!aliasToUserId.containsKey('imsmgr')) {
    usersToInsert.add(new User(
        FirstName = 'IMS',
        LastName = 'Manager',
        Alias = 'imsmgr',
        Email = 'ims.manager+' + ts + '@example.com',
        Username = 'ims.manager+' + ts + '@example.com',
        TimeZoneSidKey = 'America/Los_Angeles',
        LocaleSidKey = 'en_US',
        EmailEncodingKey = 'UTF-8',
        LanguageLocaleKey = 'en_US',
        ProfileId = stdProfileId,
        IsActive = true
    ));
}

if (!aliasToUserId.containsKey('imsstf')) {
    usersToInsert.add(new User(
        FirstName = 'IMS',
        LastName = 'Staff',
        Alias = 'imsstf',
        Email = 'ims.staff+' + ts + '@example.com',
        Username = 'ims.staff+' + ts + '@example.com',
        TimeZoneSidKey = 'America/Los_Angeles',
        LocaleSidKey = 'en_US',
        EmailEncodingKey = 'UTF-8',
        LanguageLocaleKey = 'en_US',
        ProfileId = stdProfileId,
        IsActive = true
    ));
}

if (!usersToInsert.isEmpty()) {
    insert usersToInsert;
}

for (User u : [
    SELECT Id, Alias
    FROM User
    WHERE Alias IN ('imsmgr', 'imsstf')
]) {
    aliasToUserId.put(u.Alias, u.Id);
}

Map<String, Id> psByName = new Map<String, Id>();
for (PermissionSet ps : [
    SELECT Id, Name
    FROM PermissionSet
    WHERE Name IN ('IMS_Inv_Manager', 'IMS_Staff', 'IMS_Procurement', 'IMS_Sales')
]) {
    psByName.put(ps.Name, ps.Id);
}

Set<String> assignmentKeys = new Set<String>();
for (PermissionSetAssignment psa : [
    SELECT AssigneeId, PermissionSetId
    FROM PermissionSetAssignment
    WHERE AssigneeId IN :new List<Id>{adminUser.Id, aliasToUserId.get('imsmgr'), aliasToUserId.get('imsstf')}
]) {
    assignmentKeys.add(psa.AssigneeId + '-' + psa.PermissionSetId);
}

List<PermissionSetAssignment> toAssign = new List<PermissionSetAssignment>();

if (aliasToUserId.containsKey('imsmgr')) {
    Id mgrId = aliasToUserId.get('imsmgr');
    for (String psName : new List<String>{'IMS_Inv_Manager', 'IMS_Procurement'}) {
        if (psByName.containsKey(psName)) {
            String k = mgrId + '-' + psByName.get(psName);
            if (!assignmentKeys.contains(k)) {
                toAssign.add(new PermissionSetAssignment(AssigneeId = mgrId, PermissionSetId = psByName.get(psName)));
            }
        }
    }
}

if (aliasToUserId.containsKey('imsstf')) {
    Id staffId = aliasToUserId.get('imsstf');
    for (String psName : new List<String>{'IMS_Staff', 'IMS_Sales'}) {
        if (psByName.containsKey(psName)) {
            String k = staffId + '-' + psByName.get(psName);
            if (!assignmentKeys.contains(k)) {
                toAssign.add(new PermissionSetAssignment(AssigneeId = staffId, PermissionSetId = psByName.get(psName)));
            }
        }
    }
}

if (!toAssign.isEmpty()) {
    insert toAssign;
}

System.debug('IMS Day 4 setup completed. Users prepared: ' + aliasToUserId);
