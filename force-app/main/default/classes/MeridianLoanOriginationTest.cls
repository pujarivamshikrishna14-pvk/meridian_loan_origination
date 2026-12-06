/**
 * @description Comprehensive unit tests for LoanApplicationTriggerHandler, OverdueInstallmentBatch,
 *              OverdueInstallmentScheduler, and LoanEligibilityController
 * @author Pujari Vamshi Krishna
 */
@IsTest
private class MeridianLoanOriginationTest {

    private static List<String> getValidDocumentTypes() {
        List<String> validTypes = new List<String>();
        for (Schema.PicklistEntry entry : Applicant_Document__c.Document_Type__c.getDescribe().getPicklistValues()) {
            if (entry.isActive()) {
                validTypes.add(entry.getValue());
            }
        }
        return validTypes;
    }

    @TestSetup
    static void setupTestData() {
        List<String> docTypes = getValidDocumentTypes();
        String docType1 = docTypes[0];
        String docType2 = docTypes.size() > 1 ? docTypes[1] : docTypes[0];

        Loan_Product__c product = new Loan_Product__c(
            Name = 'Prime Personal Loan'
        );
        insert product;

        Contact applicant1 = new Contact(
            FirstName = 'Aarav',
            LastName = 'Sharma',
            Email = 'aarav.sharma.test@meridianbank.example.com'
        );
        Contact applicant2 = new Contact(
            FirstName = 'Diya',
            LastName = 'Nair',
            Email = 'diya.nair.test@meridianbank.example.com'
        );
        insert new List<Contact>{ applicant1, applicant2 };

        Loan_Application__c activeApp = new Loan_Application__c(
            Applicant__c = applicant1.Id,
            Loan_Product__c = product.Id,
            Requested_Amount__c = 600000,
            Tenure_Months__c = 36,
            Monthly_Income__c = 90000,
            Existing_EMI__c = 5000,
            Credit_Score__c = 760,
            PAN_Number__c = 'ABCDE1234F',
            Status__c = 'Draft'
        );
        insert activeApp;

        insert new List<Applicant_Document__c>{
            new Applicant_Document__c(
                Loan_Application__c = activeApp.Id,
                Document_Type__c = docType1,
                Verification_Status__c = 'Verified'
            ),
            new Applicant_Document__c(
                Loan_Application__c = activeApp.Id,
                Document_Type__c = docType2,
                Verification_Status__c = 'Verified'
            )
        };

        activeApp.Status__c = 'Underwriting';
        update activeApp;
    }

    @IsTest
    static void testDuplicateActiveApplicationBlocked() {
        Contact applicant1 = [SELECT Id FROM Contact WHERE LastName = 'Sharma' LIMIT 1];
        Loan_Product__c product = [SELECT Id FROM Loan_Product__c LIMIT 1];

        Loan_Application__c duplicateApp = new Loan_Application__c(
            Applicant__c = applicant1.Id,
            Loan_Product__c = product.Id,
            Requested_Amount__c = 400000,
            Tenure_Months__c = 24,
            Monthly_Income__c = 90000,
            Existing_EMI__c = 5000,
            Credit_Score__c = 760,
            PAN_Number__c = 'ABCDE1234F',
            Status__c = 'Draft'
        );

        Test.startTest();
        Database.SaveResult sr = Database.insert(duplicateApp, false);
        Test.stopTest();

        System.assertEquals(false, sr.isSuccess(), 'Duplicate active application should be blocked');
        System.assert(
            sr.getErrors()[0].getMessage().contains('already has an active Loan Application'),
            'Expected duplicate active application error message'
        );
    }

    @IsTest
    static void testTenureBoundsAndHighValueCollateralValidation() {
        List<String> docTypes = getValidDocumentTypes();
        String docType1 = docTypes[0];
        String docType2 = docTypes.size() > 1 ? docTypes[1] : docTypes[0];

        Contact applicant2 = [SELECT Id FROM Contact WHERE LastName = 'Nair' LIMIT 1];
        Loan_Product__c product = [SELECT Id FROM Loan_Product__c LIMIT 1];

        // 1. Invalid tenure (< 6 months)
        Loan_Application__c invalidTenureApp = new Loan_Application__c(
            Applicant__c = applicant2.Id,
            Loan_Product__c = product.Id,
            Requested_Amount__c = 1800000,
            Tenure_Months__c = 3,
            Monthly_Income__c = 180000,
            Existing_EMI__c = 10000,
            Credit_Score__c = 780,
            PAN_Number__c = 'FGHIJ5678K',
            Status__c = 'Draft'
        );

        Test.startTest();
        Database.SaveResult invalidTenureResult = Database.insert(invalidTenureApp, false);
        System.assertEquals(false, invalidTenureResult.isSuccess(), 'Tenure < 6 months must fail');

        // 2. Valid insert > 15L, then attempt Approval without sufficient collateral
        invalidTenureApp.Tenure_Months__c = 48;
        insert invalidTenureApp;

        // Add verified KYC documents so validation rules pass
        insert new List<Applicant_Document__c>{
            new Applicant_Document__c(
                Loan_Application__c = invalidTenureApp.Id,
                Document_Type__c = docType1,
                Verification_Status__c = 'Verified'
            ),
            new Applicant_Document__c(
                Loan_Application__c = invalidTenureApp.Id,
                Document_Type__c = docType2,
                Verification_Status__c = 'Verified'
            )
        };

        invalidTenureApp.Status__c = 'Approved';
        Database.SaveResult noCollateralResult = Database.update(invalidTenureApp, false);
        Test.stopTest();

        System.assertEquals(false, noCollateralResult.isSuccess(), 'Approval > 15L without 50% collateral must fail');
        System.assert(
            noCollateralResult.getErrors()[0].getMessage().contains('Collateral Assets'),
            'Expected high-value collateral error message'
        );
    }

    @IsTest
    static void testOverdueInstallmentBatchAndScheduler() {
        Loan_Application__c app = [SELECT Id FROM Loan_Application__c LIMIT 1];

        List<Repayment_Schedule__c> installments = new List<Repayment_Schedule__c>{
            new Repayment_Schedule__c(
                Loan_Application__c = app.Id,
                Installment_Number__c = 1,
                Due_Date__c = Date.today().addDays(-5),
                EMI_Amount__c = 19785,
                Payment_Status__c = 'Scheduled'
            ),
            new Repayment_Schedule__c(
                Loan_Application__c = app.Id,
                Installment_Number__c = 2,
                Due_Date__c = Date.today().addDays(25),
                EMI_Amount__c = 19785,
                Payment_Status__c = 'Scheduled'
            )
        };
        insert installments;

        Test.startTest();
        String jobId = OverdueInstallmentScheduler.scheduleNightly();
        Database.executeBatch(new OverdueInstallmentBatch(), 200);
        Test.stopTest();

        System.assertNotEquals(null, jobId, 'Scheduled job ID should not be null');

        Repayment_Schedule__c pastDue = [
            SELECT Payment_Status__c
            FROM Repayment_Schedule__c
            WHERE Installment_Number__c = 1
            LIMIT 1
        ];
        Repayment_Schedule__c upcoming = [
            SELECT Payment_Status__c
            FROM Repayment_Schedule__c
            WHERE Installment_Number__c = 2
            LIMIT 1
        ];

        System.assertEquals('Overdue', pastDue.Payment_Status__c, 'Past due installment must be marked Overdue');
        System.assertEquals('Scheduled', upcoming.Payment_Status__c, 'Future installment must remain Scheduled');
    }

    @IsTest
    static void testLoanEligibilityController() {
        Loan_Application__c app = [SELECT Id FROM Loan_Application__c LIMIT 1];

        Test.startTest();
        LoanEligibilityController.EligibilitySummary summary =
            LoanEligibilityController.getApplicationFinancials(app.Id);
        Test.stopTest();

        System.assertEquals(90000, summary.monthlyIncome, 'Monthly income should match application');
        System.assertEquals(600000, summary.requestedAmount, 'Requested amount should match application');

        Boolean exceptionThrown = false;
        try {
            LoanEligibilityController.getApplicationFinancials(null);
        } catch (AuraHandledException ex) {
            exceptionThrown = true;
        }
        System.assertEquals(true, exceptionThrown, 'Null recordId should throw AuraHandledException');
    }
}