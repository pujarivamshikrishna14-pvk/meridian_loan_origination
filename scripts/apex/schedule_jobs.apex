List<CronTrigger> jobs=[SELECT Id FROM CronTrigger WHERE CronJobDetail.Name='Meridian Nightly Overdue EMI Check' AND State IN ('WAITING','ACQUIRED')];
if(jobs.isEmpty())System.debug(OverdueInstallmentScheduler.scheduleNightly());
else System.debug('Nightly Meridian overdue job already installed.');
