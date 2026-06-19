trigger ProductBundleTrigger on ProductBundles__c (
    after insert,
    after update,
    after delete
) {
    ProductBundleTriggerHandler handler = new ProductBundleTriggerHandler();

    if (Trigger.isInsert && Trigger.isAfter) {
        handler.handleInsert(Trigger.new);
    }

    if (Trigger.isUpdate && Trigger.isAfter) {
        handler.handleUpdate(Trigger.new, Trigger.oldMap);
    }

    if (Trigger.isDelete && Trigger.isAfter) {
        handler.handleDelete(Trigger.old);
    }
}