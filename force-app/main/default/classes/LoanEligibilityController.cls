/** UI boundary: record sharing and readable fields enforced. */
public with sharing class LoanEligibilityController {
    public class EligibilitySummary {
        @AuraEnabled public Decimal monthlyIncome;
        @AuraEnabled public Decimal existingEmi;
        @AuraEnabled public Decimal requestedAmount;
        @AuraEnabled public Integer tenureMonths;
        @AuraEnabled public Decimal creditScore;
        @AuraEnabled public Decimal interestRate;
        @AuraEnabled public Decimal maxDtiPercent;
        @AuraEnabled public String indicativeRisk;
    }
    @AuraEnabled(cacheable=true)
    public static EligibilitySummary getApplicationFinancials(Id recordId) {
        if (recordId==null) throw new AuraHandledException('Loan Application Record ID is required.');
        List<Loan_Application__c> raw=[SELECT Id, Monthly_Income__c, Existing_EMI__c, Requested_Amount__c, Tenure_Months__c,
            Credit_Score__c, Agreed_Interest_Rate__c, Loan_Product__r.Interest_Rate__c, Estimated_EMI__c,
            Employer_Name__c, Employment_Tenure_Years__c, Business_Name__c, Annual_Turnover__c, RecordType.DeveloperName
            FROM Loan_Application__c WHERE Id=:recordId WITH SYSTEM_MODE];
        if (raw.isEmpty()) throw new AuraHandledException('Application is unavailable.');
        Loan_Application__c app=(Loan_Application__c)Security.stripInaccessible(AccessType.READABLE,raw).getRecords()[0];
        Map<String,Object> values=app.getPopulatedFieldsAsMap();
        EligibilitySummary result=new EligibilitySummary();
        result.monthlyIncome=(Decimal)values.get('Monthly_Income__c');
        result.existingEmi=(Decimal)values.get('Existing_EMI__c');
        result.requestedAmount=(Decimal)values.get('Requested_Amount__c');
        Decimal tenure=(Decimal)values.get('Tenure_Months__c');
        result.tenureMonths=tenure==null?null:tenure.intValue();
        result.creditScore=(Decimal)values.get('Credit_Score__c');
        SObject product=(SObject)values.get('Loan_Product__r');
        result.interestRate=(Decimal)values.get('Agreed_Interest_Rate__c');
        if (result.interestRate==null && product!=null) result.interestRate=(Decimal)product.getPopulatedFieldsAsMap().get('Interest_Rate__c');
        result.maxDtiPercent=MeridianPolicy.config().Max_DTI__c;
        Decimal emi=(Decimal)values.get('Estimated_EMI__c');
        Decimal dti=result.monthlyIncome!=null && result.monthlyIncome>0 && result.existingEmi!=null && emi!=null?
            (result.existingEmi+emi)*100/result.monthlyIncome:null;
        SObject recordType=(SObject)values.get('RecordType');
        String developerName=recordType==null?null:(String)recordType.getPopulatedFieldsAsMap().get('DeveloperName');
        ILoanEligibility evaluator;
        if (developerName=='Self_Employed') evaluator=new SelfEmployedLoanEvaluator();
        else evaluator=new SalariedLoanEvaluator();
        // Build a sanitized candidate with only fields the user can read.
        Loan_Application__c candidate=new Loan_Application__c(Credit_Score__c=result.creditScore,
            Employer_Name__c=(String)values.get('Employer_Name__c'),
            Employment_Tenure_Years__c=(Decimal)values.get('Employment_Tenure_Years__c'),
            Business_Name__c=(String)values.get('Business_Name__c'),Annual_Turnover__c=(Decimal)values.get('Annual_Turnover__c'));
        result.indicativeRisk=evaluator.evaluate(candidate,dti);
        return result;
    }
}
