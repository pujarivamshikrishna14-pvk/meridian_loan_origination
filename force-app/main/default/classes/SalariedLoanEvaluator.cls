public class SalariedLoanEvaluator extends BaseLoanEvaluator {
    protected override Boolean employmentComplete(Loan_Application__c application) {
        return String.isNotBlank(application.Employer_Name__c) && application.Employment_Tenure_Years__c != null &&
            application.Employment_Tenure_Years__c >= 0;
    }
}
