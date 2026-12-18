# Meridian technical decisions

- Original GitHub baseline retained API names; unrelated retrieved standard apps/layouts/profile files removed from the delivery. Permission sets layer restricted access.
- Application keys enforce active Contact and normalized hashed PAN uniqueness across private records and concurrent transactions. Hash is a technical key, not anonymization; do not expose it. Terminal status releases keys. Existing legacy records need guarded backfill.
- KYC flow creates 3 Pending docs on creation, individual rollups require verified PAN, Aadhaar, and Bank Statement. Existing records are reviewed manually.
- Fixed business sanction thresholds: >=10 lakh Branch Manager; >=25 lakh additional Credit Head queue. Legacy active process must be reconciled and retired. High-value sanction marker hidden by permission sets; authorized admins remain trusted. Collateral policy >15 lakh requires 50% verified value (date not future); UI highlights collateral above 5 lakh.
- Queueable repayment generation locks parent, uses stable installment key and 50-loan chunks (up to 4,200 rows). Disbursement date retained for repeat generation. Historical disbursements without date require reviewed repair.
- Auto risk tier existing DTI, simulator projected DTI includes proposed EMI. Human credit review required. Fixed approval tiers and 48-hour requirement should be reviewed together when policy changes.
- Mock broker score stays separate from actual credit score. Live integration needs contract/authentication; no real callout enabled.
- LWC controller uses record sharing, field stripping and user-mode aggregates; LDS respects CRUD/FLS. Profile grants must be reviewed since permission sets cannot revoke.
- Native reports/dashboard optional deployment stage; org-specific joined report, cross-filter, native dashboard filters, subscriptions, and second org proof remain.
- Salesforce app metadata contains no users, passwords, auth tokens or real customer data.

## Data relationships (ERD)
Contact 1:N Loan Application; Product 1:N Loan Application; Loan Application 1:N Document, Collateral, Repayment Schedule; Co-Applicant junction links Loan Application and Contact; Lead 0:1 online intake application via source and unique external reference.

## Apex UML relationships
LoanApplicationTriggerHandler uses MeridianPolicy and CreditBureauQueueable. BaseLoanEvaluator implements ILoanEligibility, extended by SalariedLoanEvaluator and SelfEmployedLoanEvaluator. LoanEligibilityController selects evaluator. MeridianRepaymentSchedule is invoked by Flow, implements Queueable. OverdueInstallmentScheduler starts OverdueInstallmentBatch. MeridianPipelineController performs role-aware SOQL aggregates.

## References
Original Meridian GitHub history and provided SmartBridge Salesforce CRM Project Documentation Guidelines. Salesforce Metadata API Developer Guide (https://developer.salesforce.com/docs/platform/api-metadata/references/meta-types), Named Credential guidance (https://developer.salesforce.com/docs/platform/named-credentials/guide/get-started.html), Salesforce CLI (https://developer.salesforce.com/tools/salesforcecli).
