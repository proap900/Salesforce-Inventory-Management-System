Schema.DescribeSObjectResult d = Stock_Transaction_Request__c.SObjectType.getDescribe();
System.debug('OBJ create=' + d.isCreateable() + ', update=' + d.isUpdateable() + ', read=' + d.isAccessible());
Map<String, Schema.SObjectField> fm = d.fields.getMap();
for (String f : new List<String>{
    'Inventory__c','Quantity__c','Type__c','Approval_Status__c','Source_Type__c','Out_Reason__c','Staff_Reason__c','Reference__c','Manager_Remarks__c','Requested_By__c','Requested_Date__c','Approved_By__c','Approved_Date__c','Stock_Transaction__c'
}) {
    Schema.DescribeFieldResult fr = fm.get(f).getDescribe();
    System.debug(f + ' -> create=' + fr.isCreateable() + ', update=' + fr.isUpdateable() + ', read=' + fr.isAccessible());
}
