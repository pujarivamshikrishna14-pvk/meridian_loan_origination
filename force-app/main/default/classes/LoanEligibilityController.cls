/**
 * @description Apex Controller for loanEligibilitySimulator LWC
 * @author Pujari Vamshi Krishna
 */
public with sharing class LoanEligibilityController {

    public class EligibilitySummary {
        @AuraEnabled public Decimal monthlyIncome;
        @AuraEnabled public Decimal existingEmi;
        @AuraEnabled public Decimal requestedAmount;
        @AuraEnabled public Integer tenureMonths;
        @AuraEnabled public Decimal creditScore;
        @AuraEnabled public Decimal interestRate;
    }

    @AuraEnabled(cacheable=true)
    public static EligibilitySummary getApplicationFinancials(Id recordId) {
        if (recordId == null) {
            throw new AuraHandledException('Loan Application Record ID is required.');
        }

        Loan_Application__c app = [
            SELECT Id, Monthly_Income__c, Existing_EMI__c, Requested_Amount__c,
                   Tenure_Months__c, Credit_Score__c
            FROM Loan_Application__c
            WHERE Id = :recordId
            WITH USER_MODE
            LIMIT 1
        ];

        EligibilitySummary summary = new EligibilitySummary();
        summary.monthlyIncome = app.Monthly_Income__c != null ? app.Monthly_Income__c : 50000;
        summary.existingEmi = app.Existing_EMI__c != null ? app.Existing_EMI__c : 0;
        summary.requestedAmount = app.Requested_Amount__c != null ? app.Requested_Amount__c : 500000;
        summary.tenureMonths = app.Tenure_Months__c != null ? Integer.valueOf(app.Tenure_Months__c) : 36;
        summary.creditScore = app.Credit_Score__c != null ? app.Credit_Score__c : 720;
        summary.interestRate = 11.5;

        return summary;
    }
}