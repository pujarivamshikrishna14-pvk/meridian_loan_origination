trigger LoanApplicationTrigger on Loan_Application__c (before insert, before update, after insert, after update) {
    if (Trigger.isBefore) {
        if (Trigger.isInsert) LoanApplicationTriggerHandler.handleBeforeInsert(Trigger.new);
        else LoanApplicationTriggerHandler.handleBeforeUpdate(Trigger.new, Trigger.oldMap);
    } else {
        LoanApplicationTriggerHandler.afterSave(Trigger.new, Trigger.isInsert ? null : Trigger.oldMap);
    }
}
