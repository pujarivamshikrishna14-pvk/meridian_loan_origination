trigger MeridianLeadTrigger on Lead (before insert,before update) {
    MeridianLeadRouter.route(Trigger.new, Trigger.isInsert ? null : Trigger.oldMap);
}
