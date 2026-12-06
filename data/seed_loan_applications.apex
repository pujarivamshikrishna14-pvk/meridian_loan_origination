// Fetch existing Contacts and Active Loan Products
List<Contact> contacts = [SELECT Id, Name FROM Contact ORDER BY CreatedDate ASC LIMIT 15];
List<Loan_Product__c> products = [SELECT Id, Name, Product_Code__c FROM Loan_Product__c WHERE Is_Active__c = true ORDER BY Product_Code__c ASC];

// Fetch Salaried & Self-Employed RecordType IDs
Map<String, Id> rtMap = new Map<String, Id>();
for (RecordType rt : [SELECT Id, DeveloperName FROM RecordType WHERE SObjectType = 'Loan_Application__c']) {
    rtMap.put(rt.DeveloperName, rt.Id);
}

Id salariedRtId = rtMap.get('Salaried');
Id selfEmpRtId = rtMap.get('Self_Employed');

List<String> statuses = new List<String>{'Draft', 'Document Verification', 'Underwriting', 'Pending Approval', 'Approved', 'Rejected', 'Disbursed'};
List<String> channels = new List<String>{'Branch', 'Online', 'Bulk'};
List<String> risks = new List<String>{'Low', 'Medium', 'High'};
List<String> employers = new List<String>{'Infosys Ltd', 'TCS Digital', 'Wipro Technologies', 'HDFC Tech', 'Apollo Hospitals', 'Larsen & Toubro'};
List<String> businesses = new List<String>{'Vizag Marine Exports', 'Coastal Logistics Hub', 'Surya Agro Traders', 'Deccan Precision Tools', 'Apex Retail Solutions'};

List<Loan_Application__c> apps = new List<Loan_Application__c>();

for (Integer i = 0; i < 30; i++) {
    Boolean isSalaried = (Math.mod(i, 2) == 0);
    Contact c = contacts[Math.mod(i, contacts.size())];
    Loan_Product__c prod = products[Math.mod(i, products.size())];
    
    Decimal reqAmt = 250000 + (i * 50000);
    Integer tenure = (Math.mod(i, 3) == 0) ? 24 : ((Math.mod(i, 3) == 1) ? 36 : 60);
    Decimal income = isSalaried ? (65000 + (i * 4000)) : (110000 + (i * 6000));
    Decimal existingEmi = (Math.mod(i, 4) == 0) ? 12000 : 5000;
    Integer creditScore = 660 + Math.mod(i * 17, 180); // Ranges from 660 to 839
    
    String panSuffix = String.valueOf(1000 + i);
    String pan = 'ABCDE' + panSuffix + 'F';
    
    Loan_Application__c app = new Loan_Application__c(
        RecordTypeId = isSalaried ? salariedRtId : selfEmpRtId,
        Applicant__c = c.Id,
        Loan_Product__c = prod.Id,
        Requested_Amount__c = reqAmt,
        Tenure_Months__c = tenure,
        Monthly_Income__c = income,
        Existing_EMI__c = existingEmi,
        Credit_Score__c = creditScore,
        PAN_Number__c = pan,
        Status__c = statuses[Math.mod(i, statuses.size())],
        Channel__c = channels[Math.mod(i, channels.size())],
        Risk_Tier__c = risks[Math.mod(i, risks.size())]
    );
    
    if (isSalaried) {
        app.Employer_Name__c = employers[Math.mod(i, employers.size())];
        app.Employment_Tenure_Years__c = 2.5 + Math.mod(i, 8);
    } else {
        app.Business_Name__c = businesses[Math.mod(i, businesses.size())];
        app.GSTIN__c = '37AABCU9603R1Z' + String.valueOf(Math.mod(i, 9));
        app.Annual_Turnover__c = income * 14;
    }
    
    apps.add(app);
}

insert apps;

// Add sample Applicant Documents & Collateral Assets for the first 15 applications
List<Applicant_Document__c> docs = new List<Applicant_Document__c>();
List<Collateral_Asset__c> cols = new List<Collateral_Asset__c>();

for (Integer i = 0; i < 15; i++) {
    docs.add(new Applicant_Document__c(
        Loan_Application__c = apps[i].Id,
        Document_Type__c = 'PAN',
        Verification_Status__c = 'Verified',
        Remarks__c = 'NSDL PAN verified'
    ));
    docs.add(new Applicant_Document__c(
        Loan_Application__c = apps[i].Id,
        Document_Type__c = 'Bank Statement',
        Verification_Status__c = (Math.mod(i, 2) == 0) ? 'Verified' : 'Pending',
        Remarks__c = '6-month statement uploaded'
    ));
    
    if (Math.mod(i, 2) == 0) {
        cols.add(new Collateral_Asset__c(
            Loan_Application__c = apps[i].Id,
            Asset_Type__c = 'Fixed Deposit',
            Valuation_Amount__c = 500000 + (i * 25000),
            Verification_Date__c = Date.today().addDays(-5)
        ));
    }
}

insert docs;
insert cols;
System.debug('Successfully inserted 30 Loan Applications, 30 Documents, and 8 Collateral Assets!');