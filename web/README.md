# Online application inquiry
Use Setup > Web-to-Lead > Create Web-to-Lead Form. Select Last Name, Company, Email
(optional; do not use real data in testing), Meridian Loan Inquiry, Requested Loan
Amount, Requested Loan Tenure and Preferred Branch. Generate HTML with your org's
own ID and custom field IDs. Ensure the generated checkbox Meridian Loan Inquiry
is submitted as checked. Add Salesforce-supported reCAPTCHA and a privacy/consent
notice before public use. Use a local synthetic form for demonstration.
The Lead trigger routes only opted-in leads to Meridian_Underwriting. An authorized
Salesforce-licensed user runs Meridian Online Inquiry Intake, selecting the lead,
Contact and product. The application stores Source Lead and an idempotent LEAD-<Id>
reference and marks the inquiry handled. Activate Escalate Meridian Inquiries
after verifying its next run date/time. It moves unhandled, over-48-hour inquiries
to the escalation queue and stamps the SLA flag. No email or PII is transmitted
by this flow. Never publish test org forms for real customers.
