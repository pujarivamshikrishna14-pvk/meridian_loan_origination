/**
 * @description Bulkified Trigger Handler for Loan_Application__c
 * @author Pujari Vamshi Krishna
 */
public with sharing class LoanApplicationTriggerHandler {

    private static final Decimal COLLATERAL_THRESHOLD = 1500000;
    private static final Decimal MIN_COLLATERAL_RATIO = 0.50;
    private static final Integer MIN_TENURE_MONTHS = 6;
    private static final Integer MAX_TENURE_MONTHS = 84;

    public static void handleBeforeInsert(List<Loan_Application__c> newApps) {
        preventDuplicateActiveApplications(newApps, null);
        validateTenureBounds(newApps);
    }

    public static void handleBeforeUpdate(
        List<Loan_Application__c> newApps,
        Map<Id, Loan_Application__c> oldAppMap
    ) {
        preventDuplicateActiveApplications(newApps, oldAppMap);
        validateTenureBounds(newApps);
        validateHighValueCollateral(newApps, oldAppMap);
    }

    /**
     * Prevents an applicant from holding more than one active in-flight loan application
     */
    private static void preventDuplicateActiveApplications(
        List<Loan_Application__c> newApps,
        Map<Id, Loan_Application__c> oldAppMap
    ) {
        Set<Id> applicantIds = new Set<Id>();
        Set<Id> currentAppIds = new Set<Id>();
        Set<String> terminalStatuses = new Set<String>{ 'Rejected', 'Closed', 'Disbursed' };

        for (Loan_Application__c app : newApps) {
            if (app.Applicant__c != null && !terminalStatuses.contains(app.Status__c)) {
                applicantIds.add(app.Applicant__c);
                if (app.Id != null) {
                    currentAppIds.add(app.Id);
                }
            }
        }

        if (applicantIds.isEmpty()) {
            return;
        }

        Set<Id> applicantsWithActiveLoans = new Set<Id>();
        for (Loan_Application__c existing : [
            SELECT Id, Applicant__c
            FROM Loan_Application__c
            WHERE Applicant__c IN :applicantIds
              AND Status__c NOT IN :terminalStatuses
              AND Id NOT IN :currentAppIds
            WITH USER_MODE
        ]) {
            applicantsWithActiveLoans.add(existing.Applicant__c);
        }

        for (Loan_Application__c app : newApps) {
            Boolean isNewlyActive = (oldAppMap == null) ||
                terminalStatuses.contains(oldAppMap.get(app.Id).Status__c);
            if (
                isNewlyActive &&
                app.Applicant__c != null &&
                !terminalStatuses.contains(app.Status__c) &&
                applicantsWithActiveLoans.contains(app.Applicant__c)
            ) {
                app.addError(
                    'This applicant already has an active Loan Application in progress. Complete or close the existing application before creating another.'
                );
            }
        }
    }

    /**
     * Enforces standard personal loan tenure bounds (6 to 84 months)
     */
    private static void validateTenureBounds(List<Loan_Application__c> newApps) {
        for (Loan_Application__c app : newApps) {
            if (
                app.Tenure_Months__c != null &&
                (app.Tenure_Months__c < MIN_TENURE_MONTHS || app.Tenure_Months__c > MAX_TENURE_MONTHS)
            ) {
                app.Tenure_Months__c.addError(
                    'Loan Tenure must be between 6 and 84 months.'
                );
            }
        }
    }

    /**
     * Requires at least 50% collateral coverage before Approving or Disbursing loans > INR 15,00,000
     */
    private static void validateHighValueCollateral(
        List<Loan_Application__c> newApps,
        Map<Id, Loan_Application__c> oldAppMap
    ) {
        for (Loan_Application__c app : newApps) {
            Loan_Application__c oldApp = oldAppMap.get(app.Id);
            Boolean movingToSanction =
                (app.Status__c == 'Approved' || app.Status__c == 'Disbursed') &&
                oldApp.Status__c != app.Status__c;

            if (
                movingToSanction &&
                app.Requested_Amount__c != null &&
                app.Requested_Amount__c > COLLATERAL_THRESHOLD
            ) {
                Decimal collateral = app.Total_Collateral_Value__c != null
                    ? app.Total_Collateral_Value__c
                    : 0;
                Decimal requiredCollateral = app.Requested_Amount__c * MIN_COLLATERAL_RATIO;

                if (collateral < requiredCollateral) {
                    app.addError(
                        'High-value applications above INR 15,00,000 require verified Collateral Assets covering at least 50% of the Requested Amount.'
                    );
                }
            }
        }
    }
}