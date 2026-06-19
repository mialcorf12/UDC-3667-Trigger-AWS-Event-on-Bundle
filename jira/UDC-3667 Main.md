# UDC-3667 SFDC | Trigger AWS Event on Bundle Name Create/Update in Bundle List

### Description
Implement a NetSuite User Event Script (SuiteScript 2.x) that fires an outbound event to the AWS environment whenever a bundle record is created or updated in the Bundle List. This enables downstream AWS services (e.g., Lambda, EventBridge, SNS/SQS) to react in real time to bundle name changes without polling NetSuite.

- Event Name: sfdc.bundle.updated (UPDATED)

## Technical Approach

### NetSuite Side
- **Script Type**: UserEventScript (SuiteScript 2.x)
- **Entry Point**: afterSubmit  
  Triggered post-save on both CREATE and EDIT context

- **Logic**:
  1. Read bundleName (and relevant metadata) from context.newRecord
  2. On EDIT, compare against context.oldRecord to detect an actual name change  
     - Skip no-op triggers
  3. Construct a JSON payload

### SFDC - Apex trigger while bundle creation:
- **Script Type**: Apex Trigger

## Acceptance Criteria
- Script deploys to NetSuite sandbox without errors
- afterSubmit fires on both CREATE and EDIT on the Bundle List record
- On EDIT, event is dispatched only if bundleName actually changed
- JSON payload is received and logged by the AWS target endpoint
- AWS consumer returns 2xx; script handles non-2xx gracefully (retry or alert)
- All secrets/configs externalized 一 no hardcoded values
- Unit-tested with mock context objects in sandbox