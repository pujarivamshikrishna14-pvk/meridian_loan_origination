public with sharing class MeridianPipelineController {
    public class Metric {
        @AuraEnabled public String label;
        @AuraEnabled public Integer count;
        @AuraEnabled public Decimal amount;
        @AuraEnabled public Decimal approvalRate;
        public Metric(String label, Integer count, Decimal amount, Decimal approvalRate) {
            this.label = label;
            this.count = count;
            this.amount = amount;
            this.approvalRate = approvalRate;
        }
    }
    public class Summary {
        @AuraEnabled public List<Metric> statuses = new List<Metric>();
        @AuraEnabled public List<Metric> channels = new List<Metric>();
        @AuraEnabled public List<Metric> branches = new List<Metric>();
        @AuraEnabled public List<Metric> sizes = new List<Metric>();
        @AuraEnabled public Integer pendingKyc = 0;
        @AuraEnabled public Integer overdue = 0;
        @AuraEnabled public Integer total = 0;
    }
    private static Metric tally(
        Map<String, Metric> metrics,
        String label,
        Decimal amount
    ) {
        String key = String.isBlank(label) ? 'Unspecified' : label;
        if (!metrics.containsKey(key)) {
            metrics.put(key, new Metric(key, 0, null, null));
        }
        Metric entry = metrics.get(key);
        entry.count++;
        if (amount != null) {
            entry.amount = (entry.amount == null ? 0 : entry.amount) + amount;
        }
        return entry;
    }
    @AuraEnabled(cacheable=true)
    public static Summary getSummary() {
        Summary result = new Summary();
        Map<String, Metric> statuses = new Map<String, Metric>();
        Map<String, Metric> channels = new Map<String, Metric>();
        Map<String, Metric> branches = new Map<String, Metric>();
        Map<String, Metric> sizes = new Map<String, Metric>();
        Map<String, Decimal> approved = new Map<String, Decimal>();
        Map<String, Decimal> decided = new Map<String, Decimal>();
        for (Loan_Application__c row : [
            SELECT Id, Status__c, Channel__c, Branch__c,
                   Requested_Amount__c, Loan_Size_Bucket__c,
                   KYC_Complete__c, Approved_Flag__c, Decision_Flag__c
            FROM Loan_Application__c
            WITH USER_MODE
            LIMIT 10001
        ]) {
            result.total++;
            if (result.total > 10000) {
                throw new AuraHandledException('Use native reports for more than 10000 applications.');
            }
            tally(statuses, row.Status__c, row.Requested_Amount__c);
            tally(channels, row.Channel__c, null);
            tally(sizes, row.Loan_Size_Bucket__c, null);
            Metric branch = tally(branches, row.Branch__c, null);
            String key = branch.label;
            approved.put(key,
                (approved.containsKey(key) ? approved.get(key) : 0)
                + (row.Approved_Flag__c == null ? 0 : row.Approved_Flag__c)
            );
            decided.put(key,
                (decided.containsKey(key) ? decided.get(key) : 0)
                + (row.Decision_Flag__c == null ? 0 : row.Decision_Flag__c)
            );
            if (!row.KYC_Complete__c &&
                row.Status__c != 'Rejected' &&
                row.Status__c != 'Disbursed') {
                result.pendingKyc++;
            }
        }
        for (String key : branches.keySet()) {
            Decimal decisions = decided.get(key);
            branches.get(key).approvalRate =
                decisions == 0 ? null : approved.get(key) * 100 / decisions;
        }
        for (Repayment_Schedule__c row : [
            SELECT Id
            FROM Repayment_Schedule__c
            WHERE Payment_Status__c = 'Overdue'
            WITH USER_MODE
            LIMIT 10001
        ]) {
            result.overdue++;
            if (result.overdue > 10000) {
                throw new AuraHandledException('Use native repayment reports for larger datasets.');
            }
        }
        result.statuses.addAll(statuses.values());
        result.channels.addAll(channels.values());
        result.branches.addAll(branches.values());
        result.sizes.addAll(sizes.values());
        return result;
    }
}
