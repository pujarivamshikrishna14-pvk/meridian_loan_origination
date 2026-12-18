@IsTest
public class MeridianLoanTestFactory {
    public static Loan_Product__c product() {
        Loan_Product__c row=new Loan_Product__c(Name='Meridian Test Product',Product_Code__c='MNB-TEST',Is_Active__c=true,Max_Amount__c=5000000,Interest_Rate__c=10.5,Min_Credit_Score__c=680);
        insert as system row;return row;
    }
    public static Contact contact(String suffix) {
        Contact row=new Contact(FirstName='Meridian Test',LastName=suffix);insert as system row;return row;
    }
    public static Loan_Application__c draft(Id contactId,Id productId,Decimal amount) {
        return new Loan_Application__c(Applicant__c=contactId,Loan_Product__c=productId,Requested_Amount__c=amount,
            Tenure_Months__c=6,Monthly_Income__c=250000,Existing_EMI__c=1000,Channel__c='Branch',Branch__c='Demo Branch',
            Status__c='Draft',Credit_Score__c=780,PAN_Number__c='TESTA9876X',Employer_Name__c='Demo Employer',
            Employment_Tenure_Years__c=3,RecordTypeId=Loan_Application__c.SObjectType.getDescribe().getRecordTypeInfosByDeveloperName().get('Salaried').getRecordTypeId());
    }
    public static void verifyKyc(Id loanId) {
        List<Applicant_Document__c> documents=[SELECT Id,Document_Type__c,Verification_Status__c FROM Applicant_Document__c WHERE Loan_Application__c=:loanId WITH SYSTEM_MODE];
        Set<String> remaining=new Set<String>{'PAN','Aadhaar','Bank Statement'};
        for (Applicant_Document__c doc:documents) {
            if (remaining.contains(doc.Document_Type__c)) {doc.Verification_Status__c='Verified';remaining.remove(doc.Document_Type__c);}
        }
        if (!documents.isEmpty()) update as system documents;
        List<Applicant_Document__c> missing=new List<Applicant_Document__c>();
        for (String kind:remaining) missing.add(new Applicant_Document__c(Loan_Application__c=loanId,Document_Type__c=kind,Verification_Status__c='Verified'));
        if (!missing.isEmpty()) insert as system missing;
    }
    public static User manager() {
        String token=String.valueOf(System.now().getTime())+'-'+String.valueOf(Crypto.getRandomInteger()).replace('-','');
        User row=new User(FirstName='Meridian',LastName='Test Manager',Alias='mertest',Email='test@example.invalid',
            Username='meridian.'+token+'@example.invalid',TimeZoneSidKey='Asia/Kolkata',LocaleSidKey='en_IN',
            EmailEncodingKey='UTF-8',LanguageLocaleKey='en_US',ProfileId=UserInfo.getProfileId());
        insert row;
        List<PermissionSetAssignment> assignments=new List<PermissionSetAssignment>();
        for (PermissionSet ps:[SELECT Id FROM PermissionSet WHERE Name IN ('Meridian_Manager','Meridian_Online_Intake')])
            assignments.add(new PermissionSetAssignment(AssigneeId=row.Id,PermissionSetId=ps.Id));
        insert assignments;return row;
    }
}
