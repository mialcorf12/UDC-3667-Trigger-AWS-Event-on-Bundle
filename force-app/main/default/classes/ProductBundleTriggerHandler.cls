public with sharing class ProductBundleTriggerHandler {

    private static final String LOG_PREFIX = '### [ProductBundleTriggerHandler]';

    // ─── Insert ───────────────────────────────────────────────────────────────

    public void handleInsert(List<ProductBundles__c> newRecords) {
        System.debug(LoggingLevel.DEBUG,
            LOG_PREFIX + ' ══ ENTER handleInsert ══ | Record count: ' + newRecords.size()
        );

        List<sfdc_bundle_updated__e> events = new List<sfdc_bundle_updated__e>();

        for (ProductBundles__c bundle : newRecords) {
            System.debug(LoggingLevel.DEBUG,
                LOG_PREFIX + ' [INSERT] Processing bundle' +
                ' | Id: '             + bundle.Id +
                ' | Name: '           + bundle.Name +
                ' | Status__c: '      + bundle.Status__c +
                ' | Effective_Date: ' + bundle.Effective_Date__c
            );

            sfdc_bundle_updated__e evt = buildEvent(bundle, 'Created', null);
            logPayload(evt);
            events.add(evt);
        }

        publishEvents(events);

        System.debug(LoggingLevel.DEBUG,
            LOG_PREFIX + ' ══ EXIT handleInsert ══ | Events queued: ' + events.size()
        );
    }

    // ─── Update ───────────────────────────────────────────────────────────────

    public void handleUpdate(
        List<ProductBundles__c>  newRecords,
        Map<Id, ProductBundles__c> oldMap
    ) {
        System.debug(LoggingLevel.DEBUG,
            LOG_PREFIX + ' ══ ENTER handleUpdate ══ | Record count: ' + newRecords.size()
        );

        List<sfdc_bundle_updated__e> events = new List<sfdc_bundle_updated__e>();

        for (ProductBundles__c bundle : newRecords) {
            ProductBundles__c oldBundle = oldMap.get(bundle.Id);

            Boolean effectiveDateChanged = bundle.Effective_Date__c != oldBundle.Effective_Date__c;
            Boolean statusChanged        = bundle.Status__c         != oldBundle.Status__c;

            System.debug(LoggingLevel.DEBUG,
                LOG_PREFIX + ' [UPDATE] Evaluating bundle' +
                ' | Id: '   + bundle.Id +
                ' | Name: ' + bundle.Name
            );
            System.debug(LoggingLevel.DEBUG,
                LOG_PREFIX + ' [UPDATE] Effective_Date__c' +
                ' | OLD: ' + oldBundle.Effective_Date__c +
                ' | NEW: ' + bundle.Effective_Date__c +
                ' | Changed: ' + effectiveDateChanged
            );
            System.debug(LoggingLevel.DEBUG,
                LOG_PREFIX + ' [UPDATE] Status__c' +
                ' | OLD: ' + oldBundle.Status__c +
                ' | NEW: ' + bundle.Status__c +
                ' | Changed: ' + statusChanged
            );

            if (effectiveDateChanged || statusChanged) {
                List<String> changedFields = new List<String>();
                if (effectiveDateChanged) changedFields.add('Effective_Date__c');
                if (statusChanged)        changedFields.add('Status__c');

                System.debug(LoggingLevel.INFO,
                    LOG_PREFIX + ' [UPDATE] Relevant field(s) changed → building event' +
                    ' | Changed fields: ' + String.join(changedFields, ', ')
                );

                sfdc_bundle_updated__e evt = buildEvent(bundle, 'Updated', null);
                evt.Changed_Fields__c = String.join(changedFields, ', ');
                logPayload(evt);
                events.add(evt);

            } else {
                System.debug(LoggingLevel.DEBUG,
                    LOG_PREFIX + ' [UPDATE] No relevant field changes — skipping event for Id: ' + bundle.Id
                );
            }
        }

        if (!events.isEmpty()) {
            publishEvents(events);
        } else {
            System.debug(LoggingLevel.DEBUG,
                LOG_PREFIX + ' [UPDATE] No events to publish — all records had irrelevant changes'
            );
        }

        System.debug(LoggingLevel.DEBUG,
            LOG_PREFIX + ' ══ EXIT handleUpdate ══ | Events queued: ' + events.size()
        );
    }

    // ─── Delete ───────────────────────────────────────────────────────────────

    public void handleDelete(List<ProductBundles__c> oldRecords) {
        System.debug(LoggingLevel.DEBUG,
            LOG_PREFIX + ' ══ ENTER handleDelete ══ | Record count: ' + oldRecords.size()
        );

        List<sfdc_bundle_updated__e> events = new List<sfdc_bundle_updated__e>();

        for (ProductBundles__c bundle : oldRecords) {
            System.debug(LoggingLevel.DEBUG,
                LOG_PREFIX + ' [DELETE] Processing bundle' +
                ' | Id: '             + bundle.Id +
                ' | Name: '           + bundle.Name +
                ' | Status__c: '      + bundle.Status__c +
                ' | Effective_Date: ' + bundle.Effective_Date__c
            );

            sfdc_bundle_updated__e evt = buildEvent(bundle, 'Deleted', null);
            logPayload(evt);
            events.add(evt);
        }

        publishEvents(events);

        System.debug(LoggingLevel.DEBUG,
            LOG_PREFIX + ' ══ EXIT handleDelete ══ | Events queued: ' + events.size()
        );
    }

    // ─── Helpers ──────────────────────────────────────────────────────────────

    private sfdc_bundle_updated__e buildEvent(
        ProductBundles__c bundle,
        String action,
        String changedFields
    ) {
        return new sfdc_bundle_updated__e(
            Bundle_Id__c      = bundle.Id,
            Bundle_Name__c    = bundle.Name,
            Effective_Date__c = bundle.Effective_Date__c,
            Status__c         = bundle.Status__c,
            Action__c         = action,
            Changed_Fields__c = changedFields
        );
    }

    /**
     * Logs the full platform event payload as JSON so you can inspect every
     * field in the debug log before it is published to the event bus.
     */
    private void logPayload(sfdc_bundle_updated__e evt) {
        Map<String, Object> payload = new Map<String, Object>{
            'Action__c'          => evt.Action__c,
            'Bundle_Id__c'       => evt.Bundle_Id__c,
            'Bundle_Name__c'     => evt.Bundle_Name__c,
            'Effective_Date__c'  => evt.Effective_Date__c != null
                                        ? String.valueOf(evt.Effective_Date__c)
                                        : null,
            'Status__c'          => evt.Status__c,
            'Changed_Fields__c'  => evt.Changed_Fields__c
        };

        System.debug(LoggingLevel.INFO,
            LOG_PREFIX + ' ──── PAYLOAD (JSON) ────\n' +
            JSON.serializePretty(payload) +
            '\n' + LOG_PREFIX + ' ────────────────────────'
        );
    }

    private void publishEvents(List<sfdc_bundle_updated__e> events) {
        if (events.isEmpty()) {
            System.debug(LoggingLevel.DEBUG, LOG_PREFIX + ' publishEvents called with empty list — nothing to publish');
            return;
        }

        System.debug(LoggingLevel.DEBUG,
            LOG_PREFIX + ' [PUBLISH] Calling EventBus.publish() | Count: ' + events.size()
        );

        List<Database.SaveResult> results = EventBus.publish(events);

        Integer successCount = 0;
        Integer failCount    = 0;

        for (Integer i = 0; i < results.size(); i++) {
            if (results[i].isSuccess()) {
                successCount++;
                System.debug(LoggingLevel.INFO,
                    LOG_PREFIX + ' [PUBLISH] ✓ Success' +
                    ' | Index: ' + i +
                    ' | Bundle_Id: ' + events[i].Bundle_Id__c +
                    ' | Action: '    + events[i].Action__c
                );
            } else {
                failCount++;
                for (Database.Error err : results[i].getErrors()) {
                    System.debug(LoggingLevel.ERROR,
                        LOG_PREFIX + ' [PUBLISH] ✗ FAILED' +
                        ' | Index: '      + i +
                        ' | Bundle_Id: '  + events[i].Bundle_Id__c +
                        ' | StatusCode: ' + err.getStatusCode() +
                        ' | Message: '    + err.getMessage() +
                        ' | Fields: '     + err.getFields()
                    );
                }
            }
        }

        System.debug(LoggingLevel.DEBUG,
            LOG_PREFIX + ' [PUBLISH] Done | Succeeded: ' + successCount + ' | Failed: ' + failCount
        );
    }
}