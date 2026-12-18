# SmartBridge Epic A–I release/evidence checklist

This is the implementation mapping and UAT plan, not claimed completed QA. Capture actual results using the official supplied documentation template.

| Epic | Source delivered | Org evidence to collect |
|---|---|---|
| A (10) | Six objects, relationships, dual master-detail junction, product lookup filter, formula/rollups, intake/active keys, tabs | Schema Builder ERD and real demo values |
| B (6) | Lightning app, layouts, dynamic forms, home, record types, paths, queues, assignment rule, duplicate/matching rule, seed and bulk template | Activate app pages/path, WtL form, bulk import twice, Storage Usage |
| C (8) | Private OWD, hierarchy, sharing, permission sets/group, FLS/history | Licensed test users, assign managers, Login As and denied access proof |
| D (12) | Validation/custom permission, KYC/risk/repayment/Screen Flows, scheduled inquiry SLA, Approval V2 | Debug, approve/reject, lock and 200-record bulk proof |
| E (12) | Interface/abstract/subclasses, custom metadata, trigger transition guard, SOQL aggregates, queueable/batch/schedule | Show classes/UML, governor stats and mock API evidence |
| F (6) | Factory, negative/positive/bulk/runAs/mock tests | Execute Apex tests, per-class >=75%, overall >=85%, debug screenshots |
| G (6) | Three LWC bundles, Apex controller, LDS save/toast, loading/error states | Live calculator save and permissions |
| H (5) | 2 custom report types, 8 reports, dynamic dashboard source, user-mode LWC portfolio | Validate native analytics, configure joined/cross filter/summary rate/subscription and dashboard filters; two users |
| I (5) | Git source, README, scoped manifests, runbook | Final documentation, video with own voice, secondary org tests, GitHub link |

## Test cases

| ID | Scenario | Expected result | Actual |
|---|---|---|---|
| T01 | Branch salaried wizard | Draft, correct RT/channel, 3 Pending KYC | Pending |
| T02 | Self-employed wizard | Correct RT and conditional fields | Pending |
| T03 | Duplicate Contact or PAN | Blocked; friendly fault screen | Pending |
| T04 | Invalid tenure/product maximum | Save blocked | Pending |
| T05 | Missing Aadhaar despite other verified docs | Underwriting blocked | Pending |
| T06 | Web-to-Lead and online intake | Routed queue, linked app, inquiry handled | Pending |
| T07 | 48h+ inquiry | SLA flag, escalation queue | Pending |
| T08 | 200 applications insert/update; repeat external keys | No duplicates; 600 checklist records | Pending |
| T09 | Below 10L, exactly 10L, exactly 25L | Standard/manager/manager+credit head approval | Pending |
| T10 | High-value missing verified collateral | Sanction blocked | Pending |
| T11 | Six-month disbursed loan | Six schedules; repeated update no duplicate | Pending |
| T12 | Past-due installment | Batch marks overdue | Pending |
| T13 | Mock/invalid bureau/disabled | Mock labeled; real score not fabricated | Pending |
| T14 | Officer versus underwriting/manager | PAN/score/private records restricted | Pending |
| T15 | EMI zero/rated, save terms | Estimate accurate; authorized draft save | Pending |
| T16 | Dashboard as two users | Running-user visibility | Pending |
| T17 | Secondary org deployment | Actual compile, tests and coverage | Pending |

## Demo video (student's own voice; confirm length with trainer)

1. Introduction and real business problem. 2. App/data model. 3. Branch intake/KYC.
4. Online and bulk intake. 5. Underwriting, approval, disbursement.
6. Reports/dashboard. 7. Login As and security. 8. Debug/test results.
9. Highlights, mock integration limitation, conclusion.
