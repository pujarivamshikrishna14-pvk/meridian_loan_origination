/** Disabled by default; mock results are labeled and kept separate from verified score. */
public without sharing class CreditBureauQueueable implements Queueable, Database.AllowsCallouts {
    private Set<Id> ids;
    private String mode;
    public CreditBureauQueueable(Set<Id> ids, String mode) { this.ids=ids; this.mode=mode; }
    public static void enqueueIfEnabled(Set<Id> ids) {
        String mode = MeridianPolicy.config().Bureau_Mode__c;
        if (!ids.isEmpty() && (mode == 'Mock' || mode == 'Live')) System.enqueueJob(new CreditBureauQueueable(ids,mode));
    }
    public void execute(QueueableContext context) {
        List<Loan_Application__c> loans = [SELECT Id FROM Loan_Application__c WHERE Id IN :ids AND Status__c='Underwriting' WITH SYSTEM_MODE];
        if (loans.isEmpty() || (mode != 'Mock' && mode != 'Live')) return;
        Set<Id> currentIds = new Map<Id,Loan_Application__c>(loans).keySet();
        Map<String,Object> scores = new Map<String,Object>();
        String outcome = 'Unavailable';
        if (mode == 'Mock') {
            for (Id id : currentIds) scores.put(String.valueOf(id),750);
            outcome = 'Mock response missing';
        } else {
            try {
                // Example broker contract; no PAN, Aadhaar, email or income is transmitted.
                HttpRequest req = new HttpRequest();
                req.setEndpoint(Test.isRunningTest() ? 'https://example.invalid/scores' : 'callout:Credit_Bureau/scores');
                req.setMethod('POST'); req.setTimeout(20000); req.setHeader('Content-Type','application/json');
                req.setBody(JSON.serialize(new Map<String,Object>{'applicationIds'=>currentIds}));
                HttpResponse resp = new Http().send(req);
                if (resp.getStatusCode() == 200) {
                    Map<String,Object> payload = (Map<String,Object>)JSON.deserializeUntyped(resp.getBody());
                    if (payload.get('scores') != null) scores = (Map<String,Object>)payload.get('scores');
                    outcome = 'No valid score';
                }
            } catch (Exception ignored) { /* do not log request or response */ }
        }
        List<Loan_Application__c> updates = [SELECT Id FROM Loan_Application__c WHERE Id IN :currentIds AND Status__c='Underwriting' WITH SYSTEM_MODE FOR UPDATE];
        for (Loan_Application__c loan : updates) {
            loan.Credit_Bureau_Status__c=outcome;
            loan.Credit_Bureau_Checked_At__c=System.now();
            loan.Bureau_Score__c=null;
            try {
                Decimal score=Decimal.valueOf(String.valueOf(scores.get(String.valueOf(loan.Id))));
                if (score>=300 && score<=900 && score==score.setScale(0)) {
                    loan.Bureau_Score__c=score;
                    loan.Credit_Bureau_Status__c=mode=='Mock'?'Mock - Demo Only':'Received';
                    if (mode=='Live') loan.Credit_Score__c=score;
                }
            } catch (Exception ignored) { /* no fabricated score */ }
        }
        if (!updates.isEmpty()) {
            for (Database.SaveResult result : Database.update(updates,false,AccessLevel.SYSTEM_MODE)) {
                if (!result.isSuccess()) System.debug(LoggingLevel.WARN,'Credit bureau update failed; inspect automation logs.');
            }
        }
    }
}
