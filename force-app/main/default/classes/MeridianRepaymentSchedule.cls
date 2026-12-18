/** Invoked by after-save Flow; creates at most 50*84 rows per queueable transaction. */
public without sharing class MeridianRepaymentSchedule implements Queueable {
    public class Request { @InvocableVariable(required=true) public Id applicationId; }
    private List<Id> remaining;
    public MeridianRepaymentSchedule(List<Id> ids) { remaining=ids; }

    @InvocableMethod(label='Generate Meridian Repayment Schedules')
    public static void enqueue(List<Request> requests) {
        Set<Id> ids = new Set<Id>();
        for (Request r:requests) if (r.applicationId != null) ids.add(r.applicationId);
        if (!ids.isEmpty()) System.enqueueJob(new MeridianRepaymentSchedule(new List<Id>(ids)));
    }
    public void execute(QueueableContext context) {
        List<Id> segment=new List<Id>(), rest=new List<Id>();
        for (Integer i=0;i<remaining.size();i++) {
            if (i<50) segment.add(remaining[i]); else rest.add(remaining[i]);
        }
        generate(new Set<Id>(segment));
        if (!rest.isEmpty()) System.enqueueJob(new MeridianRepaymentSchedule(rest));
    }
    @TestVisible private static void generate(Set<Id> ids) {
        if (ids.isEmpty()) return;
        Map<Id,Loan_Application__c> applications = new Map<Id,Loan_Application__c>([
            SELECT Id, Tenure_Months__c, Estimated_EMI__c, Disbursed_On__c FROM Loan_Application__c
            WHERE Id IN :ids AND Status__c='Disbursed' WITH SYSTEM_MODE FOR UPDATE
        ]);
        Set<String> existingKeys=new Set<String>();
        for (Repayment_Schedule__c item : [SELECT Loan_Application__c, Installment_Number__c FROM Repayment_Schedule__c WHERE Loan_Application__c IN :applications.keySet() WITH SYSTEM_MODE])
            existingKeys.add(String.valueOf(item.Loan_Application__c)+'-'+String.valueOf(item.Installment_Number__c.intValue()));
        List<Repayment_Schedule__c> rows=new List<Repayment_Schedule__c>();
        for (Loan_Application__c app : applications.values()) {
            if (app.Tenure_Months__c==null || app.Estimated_EMI__c==null || app.Estimated_EMI__c<=0) continue;
            for (Integer i=1; i<=app.Tenure_Months__c.intValue(); i++) {
                String key=String.valueOf(app.Id)+'-'+String.valueOf(i);
                if (existingKeys.add(key)) rows.add(new Repayment_Schedule__c(Loan_Application__c=app.Id,
                    Installment_Number__c=i, Due_Date__c=(app.Disbursed_On__c==null?Date.today():app.Disbursed_On__c).addMonths(i),EMI_Amount__c=app.Estimated_EMI__c,
                    Payment_Status__c='Scheduled',Installment_Key__c=key));
            }
        }
        if (!rows.isEmpty()) insert as system rows;
    }
}
