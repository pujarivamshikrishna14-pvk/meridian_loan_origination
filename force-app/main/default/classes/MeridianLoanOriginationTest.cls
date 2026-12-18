@IsTest
private class MeridianLoanOriginationTest {
    @IsTest static void testBulkIntakeAndUpdate200() {
        Loan_Product__c product=MeridianLoanTestFactory.product();
        List<Contact> contacts=new List<Contact>();
        for(Integer i=0;i<200;i++) contacts.add(new Contact(LastName='Bulk Demo '+i));
        insert as system contacts;
        List<Loan_Application__c> apps=new List<Loan_Application__c>();
        for(Integer i=0;i<200;i++) {
            Loan_Application__c app=MeridianLoanTestFactory.draft(contacts[i].Id,product.Id,100000);
            app.PAN_Number__c=null; app.Channel__c='Bulk'; app.Intake_Reference__c='DEMO-BULK-'+i;apps.add(app);
        }
        Test.startTest();
        insert as system apps;
        for(Loan_Application__c app:apps) app.Monthly_Income__c=260000;
        update as system apps;
        Test.stopTest();
        Set<Id> ids=new Map<Id,Loan_Application__c>(apps).keySet();
        System.assertEquals(200,[SELECT COUNT() FROM Loan_Application__c WHERE Id IN :ids AND Active_Applicant_Key__c!=null WITH SYSTEM_MODE]);
        System.assertEquals(600,[SELECT COUNT() FROM Applicant_Document__c WHERE Loan_Application__c IN :ids WITH SYSTEM_MODE],'KYC flow must be active.');
    }
    @IsTest static void testDuplicateAndTerminalReuse() {
        Loan_Product__c p=MeridianLoanTestFactory.product();Contact c=MeridianLoanTestFactory.contact('Duplicates');
        Loan_Application__c one=MeridianLoanTestFactory.draft(c.Id,p.Id,100000), two=MeridianLoanTestFactory.draft(c.Id,p.Id,100000);
        Database.SaveResult[] results=Database.insert(new List<Loan_Application__c>{one,two},false,AccessLevel.SYSTEM_MODE);
        System.assertEquals(true,results[0].isSuccess());
        System.assertEquals(false,results[1].isSuccess());
        System.assertEquals(false,Database.insert(MeridianLoanTestFactory.draft(c.Id,p.Id,100000),false,AccessLevel.SYSTEM_MODE).isSuccess());
        one.Status__c='Rejected';update as system one;
        insert as system MeridianLoanTestFactory.draft(c.Id,p.Id,100000);
    }
    @IsTest static void testRulesAndKyc() {
        Loan_Product__c p=MeridianLoanTestFactory.product();Contact c=MeridianLoanTestFactory.contact('Validation');
        Loan_Application__c app=MeridianLoanTestFactory.draft(c.Id,p.Id,150000);
        app.Tenure_Months__c=3;System.assertEquals(false,Database.insert(app,false,AccessLevel.SYSTEM_MODE).isSuccess());
        app.Tenure_Months__c=36;insert as system app;
        app.Status__c='Underwriting';System.assertEquals(false,Database.update(app,false,AccessLevel.SYSTEM_MODE).isSuccess());
        MeridianLoanTestFactory.verifyKyc(app.Id);update as system app;
        app.Requested_Amount__c=1800000;app.Status__c='Pending Approval';
        System.assertEquals(false,Database.update(app,false,AccessLevel.SYSTEM_MODE).isSuccess(),'Insufficient verified collateral must block sanction.');
        app.Status__c='Approved';System.assertEquals(false,Database.update(app,false,AccessLevel.SYSTEM_MODE).isSuccess(),'High-value sanction marker required.');
    }
    @IsTest static void testRepaymentAndScheduler() {
        User manager=MeridianLoanTestFactory.manager();
        System.runAs(manager) {
            Loan_Product__c p=MeridianLoanTestFactory.product();Contact c=MeridianLoanTestFactory.contact('Repayment');
            Loan_Application__c app=MeridianLoanTestFactory.draft(c.Id,p.Id,100000);insert app;
            MeridianLoanTestFactory.verifyKyc(app.Id);app.Status__c='Underwriting';update app;
            app.Status__c='Approved';update app;
            Test.startTest();app.Status__c='Disbursed';update app;Test.stopTest();
            List<Repayment_Schedule__c> schedule=[SELECT Id,Installment_Number__c,Due_Date__c,EMI_Amount__c,Payment_Status__c FROM Repayment_Schedule__c WHERE Loan_Application__c=:app.Id ORDER BY Installment_Number__c];
            System.assertEquals(6,schedule.size(),'Repayment flow must be active.');
            System.assertEquals(Date.today().addMonths(1),schedule[0].Due_Date__c);
            System.assert(schedule[0].EMI_Amount__c>0);
            MeridianRepaymentSchedule.generate(new Set<Id>{app.Id});
            System.assertEquals(6,[SELECT COUNT() FROM Repayment_Schedule__c WHERE Loan_Application__c=:app.Id]);
        }
    }
    @IsTest static void testOverdueBatch() {
        User manager=MeridianLoanTestFactory.manager();
        System.runAs(manager) {
            Loan_Product__c p=MeridianLoanTestFactory.product();Contact c=MeridianLoanTestFactory.contact('Overdue');
            Loan_Application__c app=MeridianLoanTestFactory.draft(c.Id,p.Id,100000);insert app;
            Repayment_Schedule__c past=new Repayment_Schedule__c(Loan_Application__c=app.Id,Installment_Number__c=1,Due_Date__c=Date.today().addDays(-1),EMI_Amount__c=1000,Payment_Status__c='Scheduled');
            Repayment_Schedule__c future=new Repayment_Schedule__c(Loan_Application__c=app.Id,Installment_Number__c=2,Due_Date__c=Date.today().addDays(15),EMI_Amount__c=1000,Payment_Status__c='Scheduled');
            insert new List<Repayment_Schedule__c>{past,future};
            Test.startTest();Database.executeBatch(new OverdueInstallmentBatch(),200);String job=OverdueInstallmentScheduler.scheduleNightly();Test.stopTest();
            System.assertNotEquals(null,job);
            System.assertEquals('Overdue',[SELECT Payment_Status__c FROM Repayment_Schedule__c WHERE Id=:past.Id].Payment_Status__c);
            System.assertEquals('Scheduled',[SELECT Payment_Status__c FROM Repayment_Schedule__c WHERE Id=:future.Id].Payment_Status__c);
        }
    }
    @IsTest static void testEligibilityController() {
        User manager=MeridianLoanTestFactory.manager();
        System.runAs(manager) {
            Loan_Product__c p=MeridianLoanTestFactory.product();Contact c=MeridianLoanTestFactory.contact('Simulator');
            Loan_Application__c app=MeridianLoanTestFactory.draft(c.Id,p.Id,100000);insert app;
            LoanEligibilityController.EligibilitySummary details=LoanEligibilityController.getApplicationFinancials(app.Id);
            System.assertEquals(250000,details.monthlyIncome);System.assertEquals(10.5,details.interestRate);
            try {LoanEligibilityController.getApplicationFinancials(null);System.assert(false);}catch(AuraHandledException expected){}
        }
    }
    @IsTest static void testPipelineController() {
        User manager=MeridianLoanTestFactory.manager();
        System.runAs(manager) {
            Loan_Product__c p=MeridianLoanTestFactory.product();Contact c=MeridianLoanTestFactory.contact('Pipeline');
            Loan_Application__c app=MeridianLoanTestFactory.draft(c.Id,p.Id,100000);insert app;
            System.assertEquals(1,MeridianPipelineController.getSummary().total);
        }
    }
    @IsTest static void testEvaluators() {
        Loan_Application__c app=new Loan_Application__c(Credit_Score__c=780,Employer_Name__c='Demo Employer',Employment_Tenure_Years__c=3);
        ILoanEligibility sal=new SalariedLoanEvaluator(), business=new SelfEmployedLoanEvaluator();
        System.assert(sal.evaluate(app,10).startsWith('Low'));
        app.Business_Name__c='Demo Shop';app.Annual_Turnover__c=1000000;
        System.assert(business.evaluate(app,40).startsWith('Medium'));
        System.assert(business.evaluate(app,95).startsWith('High'));
        app.Credit_Score__c=null;System.assert(business.evaluate(app,20).startsWith('Review'));
    }
    @IsTest static void testOnlineRouting() {
        List<Group> queue=[SELECT Id FROM Group WHERE Type='Queue' AND DeveloperName='Meridian_Underwriting' WITH SYSTEM_MODE];
        System.assertEquals(1,queue.size(),'Deploy Meridian Underwriting queue before testing.');
        Lead inquiry=new Lead(LastName='Synthetic Online Inquiry',Company='Individual',Meridian_Inquiry__c=true);
        insert as system inquiry;
        System.assertEquals(queue[0].Id,[SELECT OwnerId FROM Lead WHERE Id=:inquiry.Id WITH SYSTEM_MODE].OwnerId);
        Loan_Product__c p=MeridianLoanTestFactory.product();Contact c=MeridianLoanTestFactory.contact('Online');
        Loan_Application__c app=MeridianLoanTestFactory.draft(c.Id,p.Id,100000);app.Channel__c='Online';app.Source_Lead__c=inquiry.Id;insert as system app;
        System.assertEquals(true,[SELECT Meridian_Handled__c FROM Lead WHERE Id=:inquiry.Id WITH SYSTEM_MODE].Meridian_Handled__c);
        Lead unrelated=new Lead(LastName='Unrelated',Company='Other');insert as system unrelated;
        System.assertEquals(UserInfo.getUserId(),[SELECT OwnerId FROM Lead WHERE Id=:unrelated.Id WITH SYSTEM_MODE].OwnerId);
    }
    private class BureauMock implements HttpCalloutMock {
        private Id id; private Integer status; private String body;
        BureauMock(Id id,Integer status,String body){this.id=id;this.status=status;this.body=body;}
        public HttpResponse respond(HttpRequest request) {
            System.assertEquals('POST',request.getMethod());
            System.assert(!request.getBody().contains('TESTA9876X'));
            HttpResponse response=new HttpResponse();response.setStatusCode(status);
            response.setBody(body==null?JSON.serialize(new Map<String,Object>{'scores'=>new Map<String,Object>{String.valueOf(id)=>810}}):body);
            return response;
        }
    }
    private static Loan_Application__c underwriting() {
        Loan_Product__c p=MeridianLoanTestFactory.product();Contact c=MeridianLoanTestFactory.contact('Bureau');
        Loan_Application__c app=MeridianLoanTestFactory.draft(c.Id,p.Id,100000);insert as system app;
        MeridianLoanTestFactory.verifyKyc(app.Id);app.Status__c='Underwriting';update as system app;return app;
    }
    @IsTest static void testMockBureau() {
        Loan_Application__c app=underwriting();
        Test.startTest();System.enqueueJob(new CreditBureauQueueable(new Set<Id>{app.Id},'Mock'));Test.stopTest();
        app=[SELECT Credit_Score__c,Bureau_Score__c,Credit_Bureau_Status__c FROM Loan_Application__c WHERE Id=:app.Id WITH SYSTEM_MODE];
        System.assertEquals(780,app.Credit_Score__c);System.assertEquals(750,app.Bureau_Score__c);System.assertEquals('Mock - Demo Only',app.Credit_Bureau_Status__c);
    }
    @IsTest static void testLiveBureauContractMocked() {
        Loan_Application__c app=underwriting();Test.setMock(HttpCalloutMock.class,new BureauMock(app.Id,200,null));
        Test.startTest();System.enqueueJob(new CreditBureauQueueable(new Set<Id>{app.Id},'Live'));Test.stopTest();
        app=[SELECT Credit_Score__c,Credit_Bureau_Status__c FROM Loan_Application__c WHERE Id=:app.Id WITH SYSTEM_MODE];
        System.assertEquals(810,app.Credit_Score__c);System.assertEquals('Received',app.Credit_Bureau_Status__c);
    }
    @IsTest static void testBureauMalformed() {
        Loan_Application__c app=underwriting();Test.setMock(HttpCalloutMock.class,new BureauMock(app.Id,200,'not-json'));
        Test.startTest();System.enqueueJob(new CreditBureauQueueable(new Set<Id>{app.Id},'Live'));Test.stopTest();
        app=[SELECT Credit_Score__c,Credit_Bureau_Status__c FROM Loan_Application__c WHERE Id=:app.Id WITH SYSTEM_MODE];
        System.assertEquals(780,app.Credit_Score__c);System.assertEquals('Unavailable',app.Credit_Bureau_Status__c);
    }
}
