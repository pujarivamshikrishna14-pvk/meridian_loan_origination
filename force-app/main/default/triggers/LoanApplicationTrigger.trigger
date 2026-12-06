/**
 * @description Single Trigger entry point on Loan_Application__c delegating to LoanApplicationTriggerHandler
 * @author Pujari Vamshi Krishna
 */
trigger LoanApplicationTrigger on Loan_Application__c (before insert, before update) {
    if (Trigger.isBefore) {
        if (Trigger.isInsert) {
            LoanApplicationTriggerHandler.handleBeforeInsert(Trigger.new);
        } else if (Trigger.isUpdate) {
            LoanApplicationTriggerHandler.handleBeforeUpdate(Trigger.new, Trigger.oldMap);
        }
    }
}