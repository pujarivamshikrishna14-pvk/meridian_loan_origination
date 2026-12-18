# Meridian National Bank — Personal Loan Origination CRM

## 1. Project Overview
Meridian National Bank requires an enterprise-grade **Personal Loan Origination CRM** built on Salesforce to digitize and automate its retail lending lifecycle. The platform serves Loan Officers, Credit Underwriters, and Branch Managers by centralizing multi-channel loan intake (Branch, Online, Bulk), enforcing Know Your Customer (KYC) and credit eligibility rules, routing high-value loans through tiered approvals, integrating asynchronously with an external credit bureau API, and providing real-time EMI simulation and executive analytics.

## 2. Problem Statement
Manual and disconnected personal loan processing causes delayed turnaround times, inconsistent credit eligibility checks, duplicate applicant records, and limited visibility into underwriting bottlenecks. Branch officers lack automated document checklists and real-time EMI calculation tools during customer consultations, while underwriters and branch managers lack role-based data security, audit trails on sensitive financial fields, and live pipeline dashboards to monitor approval rates and overdue repayments.

## 3. Objectives of the Project
* **Centralized Multi-Channel Intake:** Capture loan applications seamlessly across Branch (Screen Flow), Online (Web-to-Lead), and Bulk channels with automated duplicate prevention.
* **Automated KYC & Eligibility Enforcement:** Eliminate ineligible submissions using declarative Validation Rules, dynamic risk-tier stamping, and automated document checklist generation.
* **Tiered Governance & Security:** Enforce least-privilege access via Org-Wide Defaults (OWD), Role Hierarchy, Field-Level Security (FLS) on sensitive identifiers (PAN, Credit Score), and multi-step high-value loan approvals.
* **Scalable Enterprise Apex & Integration:** Implement bulkified triggers, polymorphic loan eligibility evaluators, asynchronous Credit Bureau API callouts, and nightly batch overdue tracking.
* **Real-Time Simulation & Analytics:** Empower officers with an interactive Lightning Web Component (LWC) EMI Simulator and provide leadership with dynamic, role-aware lending dashboards.

## 4. Epics & Real-Time Business User Stories

| Epic | User Story ID | Role | User Story & Business Requirement |
| :--- | :--- | :--- | :--- |
| **Epic A: Data Modeling** | US-01 | System Admin | As an Admin, I want a relational schema linking Loan Products, Applications, Applicant Documents, Collateral Assets, Co-Applicants, and Repayment Schedules so all lending data is structured and auditable. |
| **Epic A: Data Modeling** | US-02 | Loan Officer | As a Loan Officer, I want Debt-to-Income (DTI) ratio, Estimated EMI, Total Collateral Value, and Verified Document counts calculated automatically on every application so I don't compute them manually. |
| **Epic B: Configuration** | US-03 | Loan Officer | As a Loan Officer, I want distinct page layouts and Dynamic Forms for Salaried vs. Self-Employed applicants, plus conditional collateral fields for loans above ₹5,00,000, so the UI shows only relevant fields. |
| **Epic B: Configuration** | US-04 | Operations Lead | As an Operations Lead, I want incoming Web-to-Lead loan inquiries routed automatically to underwriting queues and escalated if idle over 48 hours so SLA timelines are met. |
| **Epic C: Security** | US-05 | Compliance Officer | As a Compliance Officer, I want Loan Applications set to Private OWD, PAN/Credit Score masked via FLS for junior officers, and Field History Tracking enabled so customer financial data is protected. |
| **Epic D: Automation** | US-06 | Loan Officer | As a Loan Officer, I want a guided Home Page Intake Wizard and automatic creation of mandatory KYC document checklists (PAN, Aadhaar, Bank Statement) upon application creation. |
| **Epic D: Automation** | US-07 | Branch Manager | As a Branch Manager, I want loans ≥ ₹10,00,000 routed to me for approval (and escalated to the Credit Head if ≥ ₹25,00,000) with record locking so high-value sanctions follow strict governance. |
| **Epic E: Apex & Integration** | US-08 | Credit Underwriter | As an Underwriter, I want the system to automatically fetch updated scores from an external Credit Bureau REST API when an application enters Underwriting and prevent duplicate active loans. |
| **Epic F: Testing & QA** | US-09 | Salesforce Developer | As a Developer, I want 200-record bulk unit tests with >85% org code coverage and documented root-cause debugging logs so the solution is production-safe. |
| **Epic G: LWC UI** | US-10 | Loan Officer | As a Loan Officer, I want an interactive EMI Simulator widget on the Loan Application page to adjust loan amount, tenure, and interest rate with sliders and save terms directly to the record. |
| **Epic H: Analytics** | US-11 | Branch Manager | As a Branch Manager, I want a Dynamic Dashboard showing loan pipeline by size bucket, branch approval rates, and pending KYC exceptions tailored to my role visibility. |
| **Epic I: Deployment** | US-12 | Release Manager | As a Release Manager, I want all metadata version-controlled in GitHub and verified via SFDX deployment and test execution in a secondary verification org. |

## 5. Architecture & Tech Stack
* **Environment:** Salesforce Developer Edition (Primary Build Org + Secondary Verification Org)
* **Data Model:** `Loan_Product__c`, `Loan_Application__c`, `Applicant_Document__c`, `Collateral_Asset__c`, `Co_Applicant__c`, `Repayment_Schedule__c`
* **Declarative Automation:** Validation Rules (with Custom Permission Bypass), Before/After-Save Record-Triggered Flows, Intake Screen Flow, Daily Scheduled Flow, Multi-Step Approval Process
* **Programmatic & UI:** Enterprise OOP Apex (`ILoanEligibility`, `BaseLoanEvaluator`), Bulkified Trigger Framework, `Loan_Policy_Config__mdt`, Queueable REST Callout, Batch Apex, Lightning Web Component (`loanEmiSimulator`)
## 6. Release pack
This ZIP extends repository baseline 27318ec. Start with [DEPLOYMENT.md](docs/DEPLOYMENT.md), which contains the scoped CLI commands and post-deploy configuration. [EPIC_VERIFICATION.md](docs/EPIC_VERIFICATION.md) maps SmartBridge Epics A-I to source and evidence. [TECHNICAL_NOTES.md](docs/TECHNICAL_NOTES.md) records design decisions. See [Web-to-Lead setup](web/README.md).

The package has been statically checked, not deployed to your org. Authenticated Salesforce compilation, actual tests, real security validation, and native dashboard verification remain required. Bureau calls are Disabled by default. Do not use this academic demonstration for real credit decisions.
