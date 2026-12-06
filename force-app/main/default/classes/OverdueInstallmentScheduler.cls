/**
 * @description Schedulable wrapper to run OverdueInstallmentBatch nightly at 1:00 AM
 * @author Pujari Vamshi Krishna
 */
public with sharing class OverdueInstallmentScheduler implements Schedulable {

    public void execute(SchedulableContext sc) {
        OverdueInstallmentBatch batchJob = new OverdueInstallmentBatch();
        Database.executeBatch(batchJob, 200);
    }

    /**
     * Helper method to schedule the job nightly at 1:00 AM IST
     */
    public static String scheduleNightly() {
        String cronExp = '0 0 1 * * ?';
        return System.schedule('Meridian Nightly Overdue EMI Check', cronExp, new OverdueInstallmentScheduler());
    }
}