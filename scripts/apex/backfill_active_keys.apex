// Audit first; never automatically cancel existing applications.
List<AggregateResult> duplicates=[SELECT Applicant__c,COUNT(Id) FROM Loan_Application__c WHERE Applicant__c!=null AND Status__c NOT IN ('Rejected','Disbursed') GROUP BY Applicant__c HAVING COUNT(Id)>1];
List<AggregateResult> duplicatePans=[SELECT PAN_Number__c,COUNT(Id) FROM Loan_Application__c WHERE PAN_Number__c!=null AND Status__c NOT IN ('Rejected','Disbursed') GROUP BY PAN_Number__c HAVING COUNT(Id)>1];
System.assertEquals(0,duplicates.size(),'Resolve duplicate active contacts manually before backfill.');
System.assertEquals(0,duplicatePans.size(),'Resolve duplicate active verified identifiers manually before backfill.');
List<Loan_Application__c> rows=[SELECT Id,Applicant__c,Active_Applicant_Key__c,Active_PAN_Key__c FROM Loan_Application__c WHERE Applicant__c!=null AND Status__c NOT IN ('Rejected','Disbursed') AND (Active_Applicant_Key__c=null OR (PAN_Number__c!=null AND Active_PAN_Key__c=null)) LIMIT 200];
if(!rows.isEmpty()) update rows;
System.debug('Backfilled: '+rows.size()+'; rerun until zero.');
