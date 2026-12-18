# Meridian National Bank – deployment runbook

Use your own Salesforce Developer Edition org. This is a DX source package, not a verified deployed application. It preserves the existing object API names and replaces selected automation. Do not deploy to your healthcare challenge or production org.

## 0. Preflight / backup

- Extract ZIP and open the folder containing sfdx-project.json in VS Code.
- Update Salesforce CLI; project API 68.0 matches repository baseline.
- Back up current GitHub/source and retrieve current org components into a separate folder first. Do not overwrite your working branch without reviewing changes.
- Your manually built Auto_Generate_KYC_Document_Checklist and Loan_Application_Intake share API names with the source; deploy creates new versions. Do not keep two active KYC implementations.
- Review legacy Meridian_Loan_Sanction_Approval: complete or reconcile its pending approvals, then deactivate it before replacing routing with Meridian_Tiered_Sanction_V2. Never close real records just to make a deployment succeed. Existing already-approved loans require manual reconciliation; marker is not auto-backfilled.
- Confirm currency configuration: numeric demo amounts are INR policy units, prior org showed USD. Do not change currency for real data or mass-convert amounts.
- Confirm existing Credit_Underwriter role and whether hierarchy changes are appropriate.

    sf --version
    sf org login web --alias Meridian
    sf org display --target-org Meridian
    sf project deploy preview --manifest manifest/package.xml --target-org Meridian

Do not share access tokens or credential output.

## 1. Core deployment

    python scripts/validation/check_project.py
    sf project deploy start --dry-run --manifest manifest/package.xml --target-org Meridian --test-level RunLocalTests --wait 60

Review any component errors before proceeding. Do not skip tests to claim success. If the check succeeds:

    sf project deploy start --manifest manifest/package.xml --target-org Meridian --test-level RunLocalTests --wait 60
    sf apex run test --class-names MeridianLoanOriginationTest --target-org Meridian --code-coverage --result-format human --wait 60

The assistant ran local grammar/metadata/LWC checks, not authenticated Salesforce compilation or Apex execution. Existing data and settings can affect validation. If flows are inactive in a freshly deployed org, activate the verified versions and rerun tests; tests explicitly expect KYC and repayment automation to run.

Verify active versions of Auto_Generate_KYC_Document_Checklist, Auto_Assign_Loan_Risk_Tier, Auto_Generate_Repayment_Schedule, Loan_Application_Intake and Meridian_Online_Intake. The repayment flow now calls invocable Apex instead of the erroneous loop. Review acknowledgement email and deliverability settings before allowing real emails. Use test Contacts without email.

Escalate_Meridian_Inquiries intentionally ships Draft: configure a future start date in Flow Builder, test the scheduled path and activate. The daily run checks 48-hour age; actual escalation can occur up to a day later. For a strict 48-hour SLA use a scheduled path and test it.

## 2. Security and UI configuration

- Assign Meridian_Officer_Group or Meridian_Loan_Officer to a branch officer on a minimal profile; Meridian_Underwriter to credit personnel; Meridian_Manager to the branch manager / credit head. Assign Meridian_Manager to your demo admin for sanction testing.
- Assign Meridian_Online_Intake separately to Salesforce-licensed users who handle Leads. Salesforce Platform users should use the branch-only flow.
- Assign each officer's User.Manager to the correct Branch Manager. Assign authorized credit head users to Meridian_Credit_Review queue. Verify ownership hierarchy and queue membership.
- Permission sets ADD rights, not revoke them. Remove excessive permissions from legacy profiles (especially PAN/Credit Score). Never give the bypass permission to ordinary users.
- Verify Private internal/external OWD and underwriter sharing rule. Verify record types, layout assignments and FLS using Login As. Provide screenshots under Epic C.
- Lightning App Builder: activate Meridian Lending Home as app default for Meridian Loan Origination only. It contains meridianIntakeHome and meridianPipeline. If template differs, create a page with those components. Verify Loan_Application_Record_Page and EMI simulator placement. Add standard Path and conditional collateral information when Requested Amount > 500000.
- Add Branch, KYC, Agreed Rate and Source Lead fields to the relevant layouts if needed. For online intake, launch Meridian Online Inquiry Intake as an authorized Lead user.

## 3. Optional configuration

    sf project deploy start --dry-run --manifest manifest/optional-config.xml --target-org Meridian --wait 30
    sf project deploy start --manifest manifest/optional-config.xml --target-org Meridian --wait 30

Path, matching, duplicate, and inactive assignment rule are separated to avoid conflicts with existing org configuration. Merge or activate Meridian routing rule only in dedicated demo org. If a Path already exists for that record type, edit the existing one in Setup. Matching rule should be activated before duplicate rule if necessary. Unique intake reference and active keys guard duplicate integrity independently.

Generate Web-to-Lead HTML using your own org-specific field IDs (web/README.md). Do not publish a test org form for actual customers.

## 4. Demo data + jobs

    sf apex run --file data/seed_loan_applications.apex --target-org Meridian
    sf apex run --file data/seed_loan_applications.apex --target-org Meridian
    sf apex run --file scripts/apex/schedule_jobs.apex --target-org Meridian
    sf apex run --file scripts/apex/backfill_active_keys.apex --target-org Meridian

All seeded data is synthetic; second seed run should insert zero new applications. No approvals are fabricated. Backfill works in 200-row chunks after auditing duplicate active Contacts/PANs and does not cancel any loans. Review legacy validation errors rather than bypassing them. Overdue batch runs at 01:00 in the scheduling user's timezone.

Replace each placeholder in data/bulk_template.csv with actual IDs of fictional Contact, product, Salaried record type before bulk upsert. Use a unique external reference.

    sf data upsert bulk --sobject Loan_Application__c --file data/bulk_template.csv --external-id Intake_Reference__c --target-org Meridian --wait 30

## 5. Native analytics

    sf project deploy start --dry-run --manifest manifest/analytics.xml --target-org Meridian --wait 30
    sf project deploy start --manifest manifest/analytics.xml --target-org Meridian --wait 30

Custom report types, grouped reports, branch matrix report and dynamic dashboard source included. Native dashboard/chart and report type field metadata can vary by org; validate independently. If rejected, use report builder to reproduce included specs, while using meridianPipeline LWC for role-aware summary. Add a joined report comparing loan applications and repayments, cross-filter for incomplete KYC, folder subscriptions, and native dashboard filters Branch/Channel/Status. Compute approval rate using SUM(Approved_Flag__c) / SUM(Decision_Flag__c) with zero-denominator handling. Test two different users using Login As.

## 6. Credit bureau

Default Bureau_Mode = Disabled. For a classroom demo, Setup > Custom Metadata Types > Loan Policy Config > Manage Records > Default > Mock. Moving to Underwriting enqueues mock response labeled Mock - Demo Only, Bureau Response Score 750, without overwriting actual Credit Score. Return to Disabled afterwards.

Live mode requires an approved real provider contract and consent/authentication configuration. Example adapter expects POST /scores with applicationIds and scores map. Named Credential Credit_Bureau and External Credential are deliberately not included; configure only after confirming the contract, identifier mapping and consent. No real endpoints, real identifiers or tokens are bundled.

## 7. Final proof and GitHub

Execute UAT in EPIC_VERIFICATION.md, capture results in the actual org, and repeat in a secondary verification org. Target >=75% coverage per class and >=85% overall. Retrieve targeted changes after adjusting in Setup, review source diffs, and commit on a branch. Do not force push or commit credentials.

    sf project retrieve start --manifest manifest/package.xml --target-org Meridian
    git status
    git add .
    git diff --cached --stat
    git commit -m "Complete Meridian loan origination CRM"

If this extracted ZIP is not a Git checkout, copy reviewed files into your existing cloned repository on a new branch. Do not discard your original .git history. Keep the student documentation and original demo video for final submission.
