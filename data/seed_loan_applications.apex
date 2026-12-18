// Run only in a sandbox/developer demonstration org after the core deploy.
// Idempotent: no real names, email, phone or identity numbers; no approval bypass.
Loan_Product__c demoProduct = new Loan_Product__c(Name='Meridian Demo Flexible Loan',
    Product_Code__c='MNB-DEMO-FLEX',Interest_Rate__c=10.5,Max_Amount__c=5000000,Min_Credit_Score__c=650,Is_Active__c=true);
upsert demoProduct Product_Code__c;
List<Contact> contacts=new List<Contact>();
for(Integer i=1;i<=18;i++) contacts.add(new Contact(FirstName='Meridian Demo',LastName='Applicant '+i,Meridian_Demo_Key__c='MNB-DEMO-C'+i));
upsert contacts Meridian_Demo_Key__c;
Set<String> known=new Set<String>();
for(Loan_Application__c app:[SELECT Intake_Reference__c FROM Loan_Application__c WHERE Intake_Reference__c LIKE 'MNB-DEMO-APP-%'])known.add(app.Intake_Reference__c);
Map<String,Schema.RecordTypeInfo> types=Loan_Application__c.SObjectType.getDescribe().getRecordTypeInfosByDeveloperName();
List<Loan_Application__c> newLoans=new List<Loan_Application__c>();
for(Integer i=1;i<=18;i++) {
    String ref='MNB-DEMO-APP-'+i;
    if(known.contains(ref))continue;
    Boolean salaried=Math.mod(i,2)==0;
    newLoans.add(new Loan_Application__c(Intake_Reference__c=ref,Applicant__c=contacts[i-1].Id,Loan_Product__c=demoProduct.Id,
        Requested_Amount__c=200000+i*150000,Tenure_Months__c=48,Monthly_Income__c=180000+i*5000,Existing_EMI__c=5000,
        Credit_Score__c=700+Math.mod(i*7,100),PAN_Number__c='TESTA'+String.valueOf(1000+i)+'X',
        Status__c='Draft',Channel__c=Math.mod(i,3)==0?'Bulk':'Branch',Branch__c=Math.mod(i,2)==0?'Vizag Demo':'Hyderabad Demo',
        RecordTypeId=types.get(salaried?'Salaried':'Self_Employed').getRecordTypeId(),
        Employer_Name__c=salaried?'Demo Systems':null,Employment_Tenure_Years__c=salaried?3:null,
        Business_Name__c=salaried?null:'Demo Enterprise',Annual_Turnover__c=salaried?null:3000000));
}
if(!newLoans.isEmpty())insert newLoans;
Set<Id> ids=new Map<Id,Loan_Application__c>(newLoans).keySet();
List<Applicant_Document__c> verify=new List<Applicant_Document__c>();
Set<Id> review=new Set<Id>();
for(Loan_Application__c app:newLoans)if(app.Requested_Amount__c<=1700000)review.add(app.Id);
for(Applicant_Document__c doc:[SELECT Id,Loan_Application__c,Verification_Status__c FROM Applicant_Document__c WHERE Loan_Application__c IN :review]){
    doc.Verification_Status__c='Verified';verify.add(doc);
}
if(!verify.isEmpty())update verify;
List<Loan_Application__c> updates=[SELECT Id,KYC_Complete__c FROM Loan_Application__c WHERE Id IN :review AND KYC_Complete__c=true];
for(Loan_Application__c app:updates)app.Status__c='Underwriting';
if(!updates.isEmpty())update updates;
System.debug('New demo applications: '+newLoans.size()+'; moved to underwriting: '+updates.size()+'. Repeat execution inserts no new application.');
