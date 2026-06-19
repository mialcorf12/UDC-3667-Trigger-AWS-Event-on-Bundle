# Overview

Implement a self-serve onboarding flow for new users arriving on the uLab website or uDesign Cloud. The flow covers signup form submission, duplicate detection, Terms & Agreement acceptance, Salesforce account creation, account activation, and a parallel human review step.

## User Story

As a uLab customer/practice owner,  
I want to sign up for a uLab account directly from the website,  
So that I can gain access to uDesign and uDesign Cloud without manual intervention from the sales team.

## Workflow

### 1. Signup Form

User fills out the signup form with the following fields:  
- Doctor info  
- Practice / Org info  
- Professional License #  
- Email address  
- Captcha (human verification)  

### 2. Duplicate Detection

Before proceeding, the system validates:  
- Is the email already associated with an existing account?  
  - Yes — Show error / support path (do not create a new account). [Consider other possibility for security to prevent account enumeration]  
  - No — Continue with the following checks:  
    - Does the org already exist?  
    - Check physical address  

### 3. Terms & Agreement

- Terms page must be on a separate, easily updatable page  
- If terms are updated: send a notification to existing users; show acknowledgment prompt on website (click to acknowledge)  
  - User accepts?  
    - No — Cannot submit signup; capture as a lead and send to RSM  
    - Yes — Proceed to submit signup  

*(Note: "Processing..." and "Taking screenshot and generating Markdown" appear to be OCR artifacts and are excluded.)*


### 4. Signup Submission & Salesforce  
- Submit the signup  
- Create or update Account and Contact in Salesforce (see Salesforce Data Requirements below)  
- Trigger the processing workflow  


### 5. Activation  
- Send activation / invite email to the user  
- User clicks the activation link  
- User creates login credentials  
- Account becomes active; pricing tier is assigned  


### 6. Access Grant  
- User can access approved uLab apps: uDesign, uDesign Cloud (and potentially others)  
- User enters credit card info when opening uDesign Cloud for the first time  
- Note: users can still access uDesign (desktop) without credit card entry  
- Find a way to block uDesign (Desktop) API calls if credit card is not registered.  


### 7. Human Review (runs in parallel with access grant)  
- Customer Success / Inside Sales validates submitted information  
  - Review: doctor details, license validity, practice details  
- Notification sent to the relevant pod  
- Review passed?  
  - Yes — Account remains active  
  - No — Admin revokes or deactivates access

# Salesforce Data Requirements

## Company (Account) Record

### Fields and Values

| Field               | Value 1 Notes                          |
|---------------------|----------------------------------------|
| Company Name        | From signup form                       |
| Type                | Orthodontic Practice                   |
| Phone               | From signup form                       |
| Billing Address     | Including 2-char country code (US)     |
| Shipping Address    | Including 2-char country code (US)     |
| Signed Agreement    | Checkbox — must be checked             |

## Related Contact Record

### Fields and Values

| Field               | Value / Notes                          |
|---------------------|----------------------------------------|
| Company User Type   | Must be set to Account Owner           |
| First Name + Last Name | From signup form                    |
| Role                | From signup form                       |
| Phone               | From signup form                       |
| Email               | From signup form                       |
| Mailing Address     | Including 2-char country code (US)     |
| Signed Agreement    | Checkbox — must be checked             |


# Acceptance Criteria

- Signup form collects all required fields including captcha verification
- Duplicate email check prevents creation of duplicate accounts and surfaces a support path
- Add format validator in email and phone number
- Org, physical address, and domain checks are performed before proceeding
  - Add SmartyStreets address completion and Fedex address validation in address billing and shipping
- Terms & Agreement page is separately maintained and updatable without a deploy
- Checkbox-based acceptance is recorded; no e-signature is collected
- Users who decline terms are captured as leads and routed to RSM (Could be in a future release)
- Salesforce Account and Contact are created/updated on successful signup with all required fields
- Countries restricted to: Consider only US location can create an account. Invite the user to contact Customer Success in other situations
- Activation email is sent upon successful submission
- Pricing tier is assigned automatically upon account activation
- Human review workflow is triggered in parallel; pod is notified
- Admin can revoke/deactivate access if review fails
- Users cannot access uDesign (desktop) and uDesign Cloud if no credit card entered
- Automatically create orgs as Orthodontic Practice type (350)

## Open Notes

- Org duplication validation is done through the address billing or address shipping
- Netsuite will automatically assign to a pricing tiers that is available and the management will have decided

Screenshot 2026-06-08 at 8.46.30 AM.png
Screenshot 2026-06-08 at 8.47.06 AM.png
Screenshot 2026-06-08 at 8.47.46 AM.png
Screenshot 2026-06-08 at 8.48.29 AM.png
Screenshot 2026-06-08 at 8.48.57 AM.png
CleanShot 2026-05-12 at 13.15.44@2x-20260512-204129.png

### Comment by Vasantha Kumar [2amayi26]  

Stephane Soucy, Tam Vo: Please clarify the following  

1. Which pricing tier will be assigned automatically during organization creation?  

2. How can the human review workflow be validated once the account becomes active?  

3. If account activation fails during the review process, how will the user be notified?  

4. If a credit card is not added in UDC, will the user still be able to access UDesign?  

5. Apart from UDesign, what other applications will the user have access to (for example, Portal1) after onboarding?  


### Comment by Stephane Soucy [28Mayz26]  

Vasantha Kumar: Here are the answers  

1. Which pricing tier will be assigned automatically during organization creation?  
   Actual workflow on new onboarded it's called ustart  

2. How can the human review workflow be validated once the account becomes active?  
   To be determined with SFDC Team.  

3. If account activation fails during the review process, how will the user be notified?  
   There is an email sent by SFDC: An email is sent. The content and layout still need to be determined with the management team.  

4. If a credit card is not added in UDC, will the user still be able to access UDesign?  
   - **NOT ACTIVE**: Read-only access and will not have access to download UDesign.  
   - **ACTIVE**: Phase 1, yes they will be able to create cases in UDesign. (To verify if possible with SSO to inject the credit card popup before calling UDesign callback)  

5. Apart from UDesign, what other applications will the user have access to (for example, Portal1) after onboarding?  
   Only UDesign and uDesing.cloud  


### Comment by Tam Vo [2snayizs]  
Vasantha Kumar: Some additional info as per today’s team discussion:  
1. The user can add new/other users to their org even when their account is pending review by uLab. The rest of the pages are read-only as planned. We need to check with DEV on what would happen if new users are added.  
2. Default material will be Reva for the new orgs, after approval by uLab.  