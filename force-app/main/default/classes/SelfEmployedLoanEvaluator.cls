public class SelfEmployedLoanEvaluator extends BaseLoanEvaluator {
    protected override Boolean employmentComplete(Loan_Application__c application) {
        return String.isNotBlank(application.Business_Name__c) && application.Annual_Turnover__c != null &&
            application.Annual_Turnover__c > 0;
    }
}
