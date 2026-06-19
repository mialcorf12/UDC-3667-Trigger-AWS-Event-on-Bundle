# ProductBundleTrigger - Apex Trigger Documentation

Salesforce . Apex Trigger Documentation  
ProductBundleTrigger / ProductBundleTriggerHandler  

**Object:** ProductBundles__c  
**Platform Event:** sfdc_bundle_updated__e  
**Trigger:** After Insert, After Update, After Delete  
**Version:** 1.0  
**Date:** June 2025  

**Reference Doc:** ProductBundleTrigger_Documentation.docx  
**Jira ticket:** UDC-3667: SFDC | Trigger AWS Event on Bundle Name Create/Update in Bundle List Topo  

## 1. Platform Event Details  

When a user creates, changes, or deletes a product bundle in Salesforce, other parts of the system often need to know about it. This trigger facilitates that communication.  

Two components work together:  

- **ProductBundleTrigger** - The entry point. Salesforce automatically runs this whenever a `ProductBundles__c` record is inserted, updated, or deleted.  
- **ProductBundleTriggerHandler** - Where all the actual logic occurs. The trigger calls this class to keep logic clean, organized, and testable separately.  

Together, they detect changes, package the information into a Platform Event (`sfdc_bundle_updated__e`), and publish it for interested systems to consume.

### 2. How Does It Work?

The flow is straightforward — from a user saving a record to a downstream system receiving the news:

1. A user (or automation) creates, edits, or deletes a `ProductBundles__c` record.
2. Salesforce fires `ProductBundleTrigger` automatically after the record is saved.
3. The trigger figures out what kind of operation it was (insert, update, or delete) and calls the right method on the handler.
4. The handler builds a platform event for each affected record, including all the key field values and what action happened.
5. On updates, the handler checks whether `Status` or `Effective Date` actually changed. If neither changed, no event is sent — no noise.
6. The handler calls `EventBus.publish()` once to send all the events in a single batch.


### 3. The Handler Class

#### On insert — handleInsert()

When a new bundle is created, this method loops through all the new records, builds one event per record, and queues them for publishing. Every insert always produces an event — there's no filtering, because every new record is newsworthy.

```apex
// One event per new bundle, action = "Created"
for (ProductBundles__c bundle : newRecords) {
    events.add(buildEvent(bundle, "Created", null));
}
publishEvents(events);
```

#### On update — handleUpdate()

This is the most thoughtful part of the handler. Not every update is worth broadcasting — an internal notes field changing **only** fires an event if one of two specific fields changed:

- `Status__c` — for example, a bundle moving from Draft to Active.
- `Effective_Date__c` — the date from which the bundle takes effect.

If neither field changed, the record is silently skipped and no event is published. If one or both changed, the event is built and Changed_Fields__c is populated with the exact field names so subscribers know what to look at.

```apex
// Only publish if something relevant actually changed
Boolean statusChanged = bundle.Status__c != oldBundle.Status__c;
Boolean dateChanged = bundle.Effective_Date__c != oldBundle.Effective_Date__c;

if (statusChanged || dateChanged) {
    // Build event and note which fields changed
    evt.Changed_Fields__c = "Status__c, Effective_Date__c"; // whichever changed
    events.add(evt) ;
}
```

### On delete — handleDelete()
When a bundle is deleted, the handler reads the last known state from Trigger.old (the values just before deletion) and fires a Deleted event. This lets subscribers react to the removal and know exactly which bundle was deleted and what it looked like.

### 4. Technical Details
What fields does the event carry?

| Field                                                          | Always set?                                                  | What it means                                                                 |
|----------------------------------------------------------------|--------------------------------------------------------------|------------------------------------------------------------------------------|
| Bundle_Td__c                                                    | Yes                                                          | The Salesforce record Id of the bundle.                                      |
| Bundle_Name__c                                                  | Yes                                                          | The name of the bundle at the time of the event.                             |
| status__c                                                       | Yes                                                          | The bundle's status at the time of the event.                                |
| Effective_Date__c                                              | Yes                                                          | The effective date at the time of the event.                                 |
| Action__c                                                      | Yes                                                          | One of three values: Created, Updated, or Deleted.                           |
| Changed_Fields__c                                              | Updates only                                                 | A comma-separated list of which fields changed. Only on update events.       |

### What does an event look like in practice?
A new bundle was created:

```json
{
  "Action__c": "Created",
  "Bundle_Id__c": "a8B59g888882XyZEAAB",
  "Bundle_Name__c": "Enterprise Bundle Q3",
  "Status__c": "Draft",
  "Effective_Date__c": "2025-07-01",
  "Changed_Fields__c": null
}
```

A bundle's status was changed to Active:

```json
{
  "Action__c": "Updated",
  "Bundle_Id__c": "a8B59g888802XyZEAAB",
  "Bundle_Name__c": "Enterprise Bundle Q3",
  "Status__c": "Active",
  "Effective_Date__c": "2025-07-01",
  "Changed_Fields__c": "Status__c"
}
```

Both the status and effective date changed:

```json
{
  "Action__c": "Updated",
  "Bundle_Id__c": "a8B59888882XyZEAA8",
  "Bundle_Name__c": "Enterprise Bundle Q3",
  "Status__c": "Inactive",
  "Effective_Date__c": "2025-09-01",
  "Changed_Fields__c": "Effective_Date__c, Status__c"
}
```

A bundle was deleted:

```json
{
  "Action__c": "Deleted",
  "Bundle_Id__c": "aBB59000002XyZEAAR",
  "Bundle_Name__c": "Enterprise Bundle Q3",
  "Status__c": "Inactive",
  "Effective_Date__c": "2025-09-01",
  "Changed_Fields__c": null
}
```

### 5. How Events Get Published
After the handler builds all the events for a trigger run, it sends them all at once using `EventBus.publish()`. This matters — it makes one single call for the entire batch, whether there are 1 or 200 records being processed. This is the right way to handle bulk operations in Salesforce.  

Salesforce returns a result for each event saying whether it was accepted. The handler checks every result:  
- If it succeeded, a success log is written noting the record Id and action.  
- If it failed, an error log is written with the full error code and message so it can be investigated.  

A publish failure does not roll back the record save. If a bundle is inserted successfully but the event fails to publish, the bundle is still in Salesforce. This is a known characteristic of Platform Events — the record operation and event delivery are separate concerns. Teams relying on events for critical workflows should monitor the error logs.