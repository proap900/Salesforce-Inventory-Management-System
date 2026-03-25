// Choose an available profile dynamically: prefer Salesforce Standard User, fallback to Salesforce Platform.
Id runtimeProfileId;
UserLicense salesforceLicense = [
    SELECT Name, TotalLicenses, UsedLicenses
    FROM UserLicense
    WHERE Name = 'Salesforce'
    LIMIT 1
];

if (salesforceLicense.UsedLicenses < salesforceLicense.TotalLicenses) {
    runtimeProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id;
} else {
    runtimeProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard Platform User' LIMIT 1].Id;
}
String ts = String.valueOf(Datetime.now().getTime());

// 1) Ensure business roles exist.
Set<String> requiredRoleNames = new Set<String>{
    'IMS Operations Manager',
    'IMS Procurement Officer',
    'IMS Warehouse Staff',
    'IMS Sales Representative'
};

Map<String, UserRole> roleByName = new Map<String, UserRole>();
for (UserRole roleRecord : [SELECT Id, Name FROM UserRole WHERE Name IN :requiredRoleNames]) {
    roleByName.put(roleRecord.Name, roleRecord);
}

List<UserRole> rolesToInsert = new List<UserRole>();
for (String roleName : requiredRoleNames) {
    if (!roleByName.containsKey(roleName)) {
        rolesToInsert.add(new UserRole(Name = roleName));
    }
}
if (!rolesToInsert.isEmpty()) {
    insert rolesToInsert;
}
for (UserRole roleRecord : [SELECT Id, Name FROM UserRole WHERE Name IN :requiredRoleNames]) {
    roleByName.put(roleRecord.Name, roleRecord);
}

// 2) Ensure users exist and are mapped to those roles.
Set<String> requiredAliases = new Set<String>{'imsops', 'imspro', 'imswhs', 'imssls'};
Map<String, User> userByAlias = new Map<String, User>();
for (User userRecord : [
    SELECT Id, Alias, UserRoleId, ManagerId
    FROM User
    WHERE Alias IN :requiredAliases
]) {
    userByAlias.put(userRecord.Alias, userRecord);
}

List<User> usersToInsert = new List<User>();
if (!userByAlias.containsKey('imsops')) {
    usersToInsert.add(new User(
        FirstName = 'IMS',
        LastName = 'Operations',
        Alias = 'imsops',
        Email = 'ims.operations+' + ts + '@example.com',
        Username = 'ims.operations+' + ts + '@example.com',
        TimeZoneSidKey = 'America/Los_Angeles',
        LocaleSidKey = 'en_US',
        EmailEncodingKey = 'UTF-8',
        LanguageLocaleKey = 'en_US',
        ProfileId = runtimeProfileId,
        UserRoleId = roleByName.get('IMS Operations Manager').Id,
        IsActive = true
    ));
}
if (!userByAlias.containsKey('imspro')) {
    usersToInsert.add(new User(
        FirstName = 'IMS',
        LastName = 'Procurement',
        Alias = 'imspro',
        Email = 'ims.procurement+' + ts + '@example.com',
        Username = 'ims.procurement+' + ts + '@example.com',
        TimeZoneSidKey = 'America/Los_Angeles',
        LocaleSidKey = 'en_US',
        EmailEncodingKey = 'UTF-8',
        LanguageLocaleKey = 'en_US',
        ProfileId = runtimeProfileId,
        UserRoleId = roleByName.get('IMS Procurement Officer').Id,
        IsActive = true
    ));
}
if (!userByAlias.containsKey('imswhs')) {
    usersToInsert.add(new User(
        FirstName = 'IMS',
        LastName = 'Warehouse',
        Alias = 'imswhs',
        Email = 'ims.warehouse+' + ts + '@example.com',
        Username = 'ims.warehouse+' + ts + '@example.com',
        TimeZoneSidKey = 'America/Los_Angeles',
        LocaleSidKey = 'en_US',
        EmailEncodingKey = 'UTF-8',
        LanguageLocaleKey = 'en_US',
        ProfileId = runtimeProfileId,
        UserRoleId = roleByName.get('IMS Warehouse Staff').Id,
        IsActive = true
    ));
}
if (!userByAlias.containsKey('imssls')) {
    usersToInsert.add(new User(
        FirstName = 'IMS',
        LastName = 'Sales',
        Alias = 'imssls',
        Email = 'ims.sales+' + ts + '@example.com',
        Username = 'ims.sales+' + ts + '@example.com',
        TimeZoneSidKey = 'America/Los_Angeles',
        LocaleSidKey = 'en_US',
        EmailEncodingKey = 'UTF-8',
        LanguageLocaleKey = 'en_US',
        ProfileId = runtimeProfileId,
        UserRoleId = roleByName.get('IMS Sales Representative').Id,
        IsActive = true
    ));
}
if (!usersToInsert.isEmpty()) {
    try {
        insert usersToInsert;
    } catch (DmlException ex) {
        System.debug('User creation skipped due org license constraints: ' + ex.getMessage());
    }
}

for (User userRecord : [
    SELECT Id, Alias, UserRoleId, ManagerId
    FROM User
    WHERE Alias IN :requiredAliases
]) {
    userByAlias.put(userRecord.Alias, userRecord);
}

List<User> usersToUpdate = new List<User>();
if (userByAlias.containsKey('imsops') && userByAlias.get('imsops').UserRoleId != roleByName.get('IMS Operations Manager').Id) {
    userByAlias.get('imsops').UserRoleId = roleByName.get('IMS Operations Manager').Id;
    usersToUpdate.add(userByAlias.get('imsops'));
}
if (userByAlias.containsKey('imspro') && userByAlias.get('imspro').UserRoleId != roleByName.get('IMS Procurement Officer').Id) {
    userByAlias.get('imspro').UserRoleId = roleByName.get('IMS Procurement Officer').Id;
    usersToUpdate.add(userByAlias.get('imspro'));
}
if (userByAlias.containsKey('imswhs') && userByAlias.get('imswhs').UserRoleId != roleByName.get('IMS Warehouse Staff').Id) {
    userByAlias.get('imswhs').UserRoleId = roleByName.get('IMS Warehouse Staff').Id;
    usersToUpdate.add(userByAlias.get('imswhs'));
}
if (userByAlias.containsKey('imssls') && userByAlias.get('imssls').UserRoleId != roleByName.get('IMS Sales Representative').Id) {
    userByAlias.get('imssls').UserRoleId = roleByName.get('IMS Sales Representative').Id;
    usersToUpdate.add(userByAlias.get('imssls'));
}

// Optional manager hierarchy: operations manager manages other IMS users.
if (userByAlias.containsKey('imsops')) {
    Id opsId = userByAlias.get('imsops').Id;
    for (String aliasKey : new List<String>{'imspro', 'imswhs', 'imssls'}) {
        if (userByAlias.containsKey(aliasKey) && userByAlias.get(aliasKey).ManagerId != opsId) {
            userByAlias.get(aliasKey).ManagerId = opsId;
            usersToUpdate.add(userByAlias.get(aliasKey));
        }
    }
}

if (!usersToUpdate.isEmpty()) {
    update usersToUpdate;
}

// 3) Assign permission sets by role persona.
Map<String, Id> permissionSetByName = new Map<String, Id>();
for (PermissionSet permissionSetRecord : [
    SELECT Id, Name
    FROM PermissionSet
    WHERE Name IN ('IMS_Inv_Manager', 'IMS_Procurement', 'IMS_Staff', 'IMS_Sales')
]) {
    permissionSetByName.put(permissionSetRecord.Name, permissionSetRecord.Id);
}

Map<String, List<String>> aliasToPermissionSetNames = new Map<String, List<String>>{
    'imsops' => new List<String>{'IMS_Inv_Manager', 'IMS_Procurement'},
    'imspro' => new List<String>{'IMS_Procurement'},
    'imswhs' => new List<String>{'IMS_Staff'},
    'imssls' => new List<String>{'IMS_Sales'}
};

Set<Id> userIds = new Set<Id>();
for (User userRecord : userByAlias.values()) {
    userIds.add(userRecord.Id);
}

Set<String> existingAssignmentKeys = new Set<String>();
for (PermissionSetAssignment assignmentRecord : [
    SELECT AssigneeId, PermissionSetId
    FROM PermissionSetAssignment
    WHERE AssigneeId IN :userIds
]) {
    existingAssignmentKeys.add(assignmentRecord.AssigneeId + '-' + assignmentRecord.PermissionSetId);
}

List<PermissionSetAssignment> assignmentsToInsert = new List<PermissionSetAssignment>();
for (String aliasKey : aliasToPermissionSetNames.keySet()) {
    if (!userByAlias.containsKey(aliasKey)) {
        continue;
    }

    Id assigneeId = userByAlias.get(aliasKey).Id;
    for (String permissionSetName : aliasToPermissionSetNames.get(aliasKey)) {
        if (!permissionSetByName.containsKey(permissionSetName)) {
            continue;
        }

        Id permissionSetId = permissionSetByName.get(permissionSetName);
        String assignmentKey = assigneeId + '-' + permissionSetId;
        if (!existingAssignmentKeys.contains(assignmentKey)) {
            assignmentsToInsert.add(new PermissionSetAssignment(
                AssigneeId = assigneeId,
                PermissionSetId = permissionSetId
            ));
        }
    }
}

if (!assignmentsToInsert.isEmpty()) {
    insert assignmentsToInsert;
}

System.debug('IMS role and user setup complete. Roles: ' + roleByName.keySet() + ', Users: ' + userByAlias.keySet() + ', New assignments: ' + assignmentsToInsert.size());
