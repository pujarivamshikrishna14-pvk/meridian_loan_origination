public interface ILoanEligibility {
    String evaluate(Loan_Application__c application, Decimal projectedDtiPercent);
}
