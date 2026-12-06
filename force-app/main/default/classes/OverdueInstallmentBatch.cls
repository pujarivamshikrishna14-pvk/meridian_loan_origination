/**
 * @description Nightly Batch Apex job to flag past-due scheduled EMI installments as Overdue
 * @author Pujari Vamshi Krishna
 */
public with sharing class OverdueInstallmentBatch implements Database.Batchable<SObject>, Database.Stateful {

    public Integer recordsProcessed = 0;

    public Database.QueryLocator start(Database.BatchableContext bc) {
        Date todayDate = Date.today();
        return Database.getQueryLocator([
            SELECT Id, Payment_Status__c, Due_Date__c, EMI_Amount__c
            FROM Repayment_Schedule__c
            WHERE Payment_Status__c = 'Scheduled'
              AND Due_Date__c < :todayDate
            WITH USER_MODE
        ]);
    }

    public void execute(Database.BatchableContext bc, List<Repayment_Schedule__c> scope) {
        for (Repayment_Schedule__c installment : scope) {
            installment.Payment_Status__c = 'Overdue';
            recordsProcessed++;
        }

        if (!scope.isEmpty()) {
            Database.update(scope, AccessLevel.USER_MODE);
        }
    }

    public void finish(Database.BatchableContext bc) {
        System.debug(
            LoggingLevel.INFO,
            'OverdueInstallmentBatch completed. Total installments marked Overdue: ' + recordsProcessed
        );
    }
}