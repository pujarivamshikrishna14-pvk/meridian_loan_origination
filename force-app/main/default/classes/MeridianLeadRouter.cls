/** Route only opt-in online lending inquiries; never touches unrelated Leads. */
public without sharing class MeridianLeadRouter {
    public static void route(List<Lead> rows,Map<Id,Lead> oldRows) {
        Boolean needed=false;
        for (Lead row:rows) if (row.Meridian_Inquiry__c && (oldRows==null || !oldRows.get(row.Id).Meridian_Inquiry__c)) needed=true;
        if (!needed) return;
        List<Group> queues=[SELECT Id FROM Group WHERE Type='Queue' AND DeveloperName='Meridian_Underwriting' WITH SYSTEM_MODE LIMIT 1];
        for (Lead row:rows) if (row.Meridian_Inquiry__c && (oldRows==null || !oldRows.get(row.Id).Meridian_Inquiry__c)) {
            if (queues.isEmpty()) row.addError('Configure the Meridian Underwriting queue before receiving online inquiries.');
            else row.OwnerId=queues[0].Id;
        }
    }
}
