// Assign profiles to IMS users (not integration users) and permission sets to all
System.debug('=== Assigning IMS Profiles and Permission Sets ===');

// Get custom IMS profiles
Map<String, String> profileMap = new Map<String, String>();
for (Profile p : [SELECT Id, Name FROM Profile WHERE Name IN ('IMS_Manager', 'IMS_Procurement_Officer', 'IMS_Sales_Officer', 'IMS_Warehouse_Staff')]) {
    profileMap.put(p.Name, p.Id);
}

System.debug('Profiles found:');
for (String name : profileMap.keySet()) {
    System.debug('  ' + name);
}

// Map IMS users (NOT integration users) to profiles
Map<String, String> imsUserToProfile = new Map<String, String>{
    'ims.manager+1773722983500@example.com' => 'IMS_Manager',
    'ims.staff+1773722983500@example.com' => 'IMS_Warehouse_Staff'
};

// Map all users to permission sets
Map<String, String> userToPermissionSet = new Map<String, String>{
    'ims.manager+1773722983500@example.com' => 'IMS_Inv_Manager',
    'ims.staff+1773722983500@example.com' => 'IMS_Staff',
    'integration@00ddl00000qaopgua2.com' => 'IMS_Procurement',
    'insightssecurity@00ddl00000qaopgua2.com' => 'IMS_Sales'
};

// Get permission set IDs
Map<String, String> psMap = new Map<String, String>();
for (PermissionSet ps : [SELECT Id, Name FROM PermissionSet WHERE Name IN ('IMS_Inv_Manager', 'IMS_Staff', 'IMS_Procurement', 'IMS_Sales')]) {
    psMap.put(ps.Name, ps.Id);
}

System.debug('Permission Sets found:');
for (String name : psMap.keySet()) {
    System.debug('  ' + name);
}

// Get IMS users to assign profiles
List<User> imsUsersForProfile = [
    SELECT Id, Username, FirstName, LastName, ProfileId
    FROM User
    WHERE Username IN :imsUserToProfile.keySet()
];

System.debug('\nIMS Users for profile assignment: ' + imsUsersForProfile.size());

// Assign profiles to IMS users only
System.debug('\n=== Assigning Profiles to IMS Users ===');
for (User u : imsUsersForProfile) {
    String profileName = imsUserToProfile.get(u.Username);
    String profileId = profileMap.get(profileName);
    u.ProfileId = profileId;
    System.debug('  Assigned ' + profileName + ' to ' + u.FirstName + ' ' + u.LastName);
}

try {
    UPDATE imsUsersForProfile;
    System.debug('✓ All IMS profiles assigned successfully');
} catch (Exception e) {
    System.debug('ERROR assigning profiles: ' + e.getMessage());
}

// Get all users (both IMS and integration) for permission set assignment
List<User> allImsUsers = [
    SELECT Id, Username, FirstName, LastName, ProfileId, Profile.Name
    FROM User
    WHERE Username IN :userToPermissionSet.keySet()
];

System.debug('\nAll IMS users for permission set assignment: ' + allImsUsers.size());

// Assign permission sets to all users
System.debug('\n=== Assigning Permission Sets ===');
List<PermissionSetAssignment> psAssignments = new List<PermissionSetAssignment>();

for (User u : allImsUsers) {
    String psName = userToPermissionSet.get(u.Username);
    String psId = psMap.get(psName);
    
    if (psId != null) {
        // Check if already assigned
        List<PermissionSetAssignment> existing = [
            SELECT Id FROM PermissionSetAssignment
            WHERE AssigneeId = :u.Id AND PermissionSetId = :psId
        ];
        
        if (existing.isEmpty()) {
            psAssignments.add(new PermissionSetAssignment(
                AssigneeId = u.Id,
                PermissionSetId = psId
            ));
            System.debug('  Assigning ' + psName + ' to ' + u.FirstName + ' ' + u.LastName);
        } else {
            System.debug('  ' + psName + ' already assigned to ' + u.FirstName + ' ' + u.LastName);
        }
    }
}

if (!psAssignments.isEmpty()) {
    try {
        INSERT psAssignments;
        System.debug('✓ All permission sets assigned successfully');
    } catch (Exception e) {
        System.debug('ERROR assigning permission sets: ' + e.getMessage());
    }
}

// Final verification
System.debug('\n=== Final Verification ===');
for (User u : [
    SELECT Id, FirstName, LastName, Username, ProfileId, Profile.Name
    FROM User
    WHERE Username IN :userToPermissionSet.keySet()
    ORDER BY LastName
]) {
    System.debug('✓ ' + u.FirstName + ' ' + u.LastName + ' (Email: pandeyaayush1234@gmail.com) | Profile: ' + u.Profile.Name);
}

System.debug('\n=== Profile Assignment Complete ===');
