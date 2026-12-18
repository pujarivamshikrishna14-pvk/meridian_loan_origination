/** Indicative review, not an automatic approval or adverse decision. */
public abstract class BaseLoanEvaluator implements ILoanEligibility {
    protected abstract Boolean employmentComplete(Loan_Application__c application);
    public String evaluate(Loan_Application__c application, Decimal projectedDtiPercent) {
        if (application == null || application.Credit_Score__c == null || projectedDtiPercent == null ||
            !employmentComplete(application)) return 'Review required – incomplete data';
        Loan_Policy_Config__mdt policy = MeridianPolicy.config();
        if (application.Credit_Score__c >= policy.Low_Risk_Score__c &&
            projectedDtiPercent <= policy.Low_Risk_DTI__c) return 'Low risk – indicative';
        if (application.Credit_Score__c >= policy.Medium_Risk_Score__c &&
            projectedDtiPercent <= policy.Medium_Risk_DTI__c) return 'Medium risk – review';
        return 'High risk – review';
    }
}
