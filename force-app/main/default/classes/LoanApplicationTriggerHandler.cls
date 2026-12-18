/** System-only integrity service; returns no private records to callers. */
public without sharing class LoanApplicationTriggerHandler {
    private static final Set<String> TERMINAL = new Set<String>{'Rejected','Disbursed'};

    public static void handleBeforeInsert(List<Loan_Application__c> rows) { check(rows, null); }
    public static void handleBeforeUpdate(List<Loan_Application__c> rows, Map<Id,Loan_Application__c> oldRows) { check(rows, oldRows); }

    private static void check(List<Loan_Application__c> rows, Map<Id,Loan_Application__c> oldRows) {
        Loan_Policy_Config__mdt policy = MeridianPolicy.config();
        Set<Id> applicants = new Set<Id>(), changing = new Set<Id>(), collateralReview = new Set<Id>(), leadIds = new Set<Id>();
        Set<String> pans=new Set<String>(); Set<Id> productIds=new Set<Id>();
        for (Loan_Application__c row : rows) {
            if (row.Id != null) changing.add(row.Id);
            if (row.Applicant__c != null && !TERMINAL.contains(row.Status__c)) applicants.add(row.Applicant__c);
            if (row.Source_Lead__c != null) leadIds.add(row.Source_Lead__c);
            if (String.isNotBlank(row.PAN_Number__c) && !TERMINAL.contains(row.Status__c)) pans.add(row.PAN_Number__c.trim().toUpperCase());
            if (row.Loan_Product__c!=null && row.Agreed_Interest_Rate__c==null && (row.Status__c=='Pending Approval' || row.Status__c=='Approved')) productIds.add(row.Loan_Product__c);
            if (row.Id != null && row.Requested_Amount__c != null &&
                row.Requested_Amount__c > policy.Collateral_Threshold__c &&
                (row.Status__c == 'Pending Approval' || row.Status__c == 'Approved' || row.Status__c == 'Disbursed')) {
                collateralReview.add(row.Id);
            }
        }
        Set<Id> occupied = new Set<Id>();
        if (!applicants.isEmpty()) {
            for (Loan_Application__c existing : [
                SELECT Applicant__c FROM Loan_Application__c WHERE Applicant__c IN :applicants
                AND Status__c NOT IN :TERMINAL AND Id NOT IN :changing WITH SYSTEM_MODE
            ]) occupied.add(existing.Applicant__c);
        }
        Set<String> occupiedPans=new Set<String>();
        if (!pans.isEmpty()) {
            for (Loan_Application__c existing : [SELECT PAN_Number__c FROM Loan_Application__c WHERE PAN_Number__c IN :pans
                AND Status__c NOT IN :TERMINAL AND Id NOT IN :changing WITH SYSTEM_MODE])
                occupiedPans.add(existing.PAN_Number__c.trim().toUpperCase());
        }
        Map<Id,Loan_Product__c> products = new Map<Id,Loan_Product__c>();
        if (!productIds.isEmpty()) products=new Map<Id,Loan_Product__c>([SELECT Id,Interest_Rate__c FROM Loan_Product__c WHERE Id IN :productIds WITH SYSTEM_MODE]);
        Map<Id,Decimal> verified = new Map<Id,Decimal>();
        if (!collateralReview.isEmpty()) {
            for (AggregateResult item : [SELECT Loan_Application__c loan, SUM(Valuation_Amount__c) total
                FROM Collateral_Asset__c WHERE Loan_Application__c IN :collateralReview
                AND Verification_Date__c != null AND Verification_Date__c <= TODAY AND Valuation_Amount__c > 0
                WITH SYSTEM_MODE GROUP BY Loan_Application__c]) {
                verified.put((Id)item.get('loan'),(Decimal)item.get('total'));
            }
        }
        Map<Id,Lead> leadsById = new Map<Id,Lead>();
        if (!leadIds.isEmpty()) leadsById = new Map<Id,Lead>([
            SELECT Id, Meridian_Inquiry__c, Meridian_Handled__c FROM Lead WHERE Id IN :leadIds WITH SYSTEM_MODE
        ]);
        for (Loan_Application__c row : rows) {
            Boolean active = row.Applicant__c != null && !TERMINAL.contains(row.Status__c);
            row.Active_Applicant_Key__c = active ? String.valueOf(row.Applicant__c) : null;
            String pan=String.isNotBlank(row.PAN_Number__c) && !TERMINAL.contains(row.Status__c)?row.PAN_Number__c.trim().toUpperCase():null;
            row.Active_PAN_Key__c=pan==null?null:EncodingUtil.convertToHex(Crypto.generateDigest('SHA-256',Blob.valueOf(pan)));
            if (pan!=null && !occupiedPans.add(pan)) row.addError('An active loan application already exists for this verified identifier.');
            if (row.Agreed_Interest_Rate__c==null && products.containsKey(row.Loan_Product__c) && (row.Status__c=='Pending Approval' || row.Status__c=='Approved'))
                row.Agreed_Interest_Rate__c=products.get(row.Loan_Product__c).Interest_Rate__c;
            if (active && !occupied.add(row.Applicant__c))
                row.addError('This applicant already has an active Loan Application in progress.');
            if (row.Tenure_Months__c != null && (row.Tenure_Months__c < policy.Min_Tenure__c || row.Tenure_Months__c > policy.Max_Tenure__c))
                row.Tenure_Months__c.addError('Loan tenure must be within the configured policy bounds.');
            if (row.Requested_Amount__c != null && row.Requested_Amount__c > policy.Collateral_Threshold__c &&
                (row.Status__c == 'Pending Approval' || row.Status__c == 'Approved' || row.Status__c == 'Disbursed')) {
                Decimal total = verified.containsKey(row.Id) ? verified.get(row.Id) : 0;
                if (total < row.Requested_Amount__c * policy.Collateral_Ratio__c / 100)
                    row.addError('High-value applications require sufficient verified collateral assets.');
            }
            if (oldRows == null && row.High_Value_Sanctioned__c) row.addError('Use the sanction approval process.');
            if (row.Status__c == 'Disbursed' && (oldRows == null || oldRows.get(row.Id).Status__c != 'Disbursed')) row.Disbursed_On__c=Date.today();
            if (row.Status__c == 'Disbursed' && row.Requested_Amount__c >= 1000000 && !row.High_Value_Sanctioned__c)
                row.addError('Tiered sanction must be completed before disbursement.');
            Boolean newLead = row.Source_Lead__c != null && (oldRows == null || oldRows.get(row.Id).Source_Lead__c != row.Source_Lead__c);
            if (newLead) {
                Lead source = leadsById.get(row.Source_Lead__c);
                if (row.Channel__c != 'Online' || source == null || !source.Meridian_Inquiry__c || source.Meridian_Handled__c)
                    row.addError('Select an unhandled Meridian online inquiry.');
                else row.Intake_Reference__c = 'LEAD-' + String.valueOf(row.Source_Lead__c);
            }
        }
    }
    public static void afterSave(List<Loan_Application__c> rows, Map<Id,Loan_Application__c> oldRows) {
        if (!MeridianPolicy.config().Trigger_Enabled__c) return;
        Set<Id> creditRequests = new Set<Id>();
        List<Lead> handled = new List<Lead>();
        for (Loan_Application__c row : rows) {
            if (row.Status__c == 'Underwriting' && (oldRows == null || oldRows.get(row.Id).Status__c != 'Underwriting'))
                creditRequests.add(row.Id);
            if (row.Channel__c == 'Online' && row.Source_Lead__c != null &&
                 (oldRows == null || oldRows.get(row.Id).Source_Lead__c != row.Source_Lead__c)) {
                handled.add(new Lead(Id=row.Source_Lead__c, Meridian_Handled__c=true));
            }
        }
        if (!handled.isEmpty()) update as system handled;
        if (!creditRequests.isEmpty()) CreditBureauQueueable.enqueueIfEnabled(creditRequests);
    }
}
