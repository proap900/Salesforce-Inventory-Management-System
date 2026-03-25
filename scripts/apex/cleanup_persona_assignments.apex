Map<String, User> usersByAlias = new Map<String, User>();
for (User u : [SELECT Id, Alias FROM User WHERE Alias IN ('imsmgr','imsstf')]) {
    usersByAlias.put(u.Alias, u);
}

if (!usersByAlias.containsKey('imsmgr') || !usersByAlias.containsKey('imsstf')) {
    System.debug('Expected users not found for cleanup.');
    return;
}

Set<Id> assigneeIds = new Set<Id>{usersByAlias.get('imsmgr').Id, usersByAlias.get('imsstf').Id};

List<PermissionSetAssignment> toDelete = new List<PermissionSetAssignment>();
for (PermissionSetAssignment psa : [
    SELECT Id, AssigneeId, PermissionSet.Name
    FROM PermissionSetAssignment
    WHERE AssigneeId IN :assigneeIds
      AND PermissionSet.Name IN ('IMS_Inv_Manager','IMS_Procurement','IMS_Staff','IMS_Sales')
]) {
    if (psa.AssigneeId == usersByAlias.get('imsmgr').Id && psa.PermissionSet.Name == 'IMS_Procurement') {
        toDelete.add(psa);
    }
    if (psa.AssigneeId == usersByAlias.get('imsstf').Id && psa.PermissionSet.Name == 'IMS_Sales') {
        toDelete.add(psa);
    }
}

if (!toDelete.isEmpty()) {
    delete toDelete;
}
System.debug('Removed cross-persona assignments: ' + toDelete.size());
