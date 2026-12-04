/**
 * Day 3 restricted-user test for the NovaHome data model.
 *
 * Proves the security design with a Minimum Access user:
 *  1. No permission set      -> cannot read NovaHome data at all.
 *  2. NovaHome Agent Access  -> can read ALL warranties/shipments (incl. ones they don't own, OWD = Private).
 *  3. NovaHome Agent Access  -> cannot see Warranty Internal Notes (field-level security).
 *  4. NovaHome Agent Access  -> cannot edit or create (read-only, least privilege).
 * Plus the three validation rules.
 *
 * WITH USER_MODE / AccessLevel.USER_MODE make Apex enforce the running user's
 * object permissions, field-level security and sharing, the same as an agent running as that user.
 */
@IsTest
private class NovaHomeAgentAccessTest {

    private static final String TEST_USER_PREFIX = 'nhrestricted';

    @TestSetup
    static void setup() {
        // Contact MUST have an Account: Contact sharing is Controlled by Parent, and a Contact with no
        // Account is private to its owner, so the agent (and the Loyalty memberships under it) would be invisible.
        Account a = new Account(Name = 'NovaHome Customers - Test');
        insert a;
        Contact c = new Contact(FirstName = 'Test', LastName = 'Customer', Email = 'test.customer@example.com', AccountId = a.Id);
        insert c;
        Product2 p = new Product2(Name = 'Test Fridge', ProductCode = 'TST-1', IsActive = true);
        insert p;
        insert new List<Warranty__c>{
            new Warranty__c(Contact__c = c.Id, Product__c = p.Id, Order_Number__c = 'NH-T1',
                Purchase_Date__c = Date.today().addDays(-30), Expiry_Date__c = Date.today().addYears(2),
                Coverage_Type__c = 'Standard', Status__c = 'Active', Internal_Notes__c = 'Staff only'),
            new Warranty__c(Contact__c = c.Id, Product__c = p.Id, Order_Number__c = 'NH-T2',
                Purchase_Date__c = Date.today().addYears(-3), Expiry_Date__c = Date.today().addYears(-1),
                Coverage_Type__c = 'Standard', Status__c = 'Expired')
        };
        insert new Shipment__c(Contact__c = c.Id, Product__c = p.Id, Order_Number__c = 'NH-T1',
            Status__c = 'In Transit', Ship_Date__c = Date.today().addDays(-1), Estimated_Delivery__c = Date.today().addDays(3));
        insert new Loyalty_Member__c(Contact__c = c.Id, Tier__c = 'Gold', Points__c = 100);

        // Setup objects (User) must be inserted in a separate context to avoid MIXED_DML_OPERATION
        System.runAs(new User(Id = UserInfo.getUserId())) {
            Profile minAccess = [SELECT Id FROM Profile WHERE Name = 'Minimum Access - Salesforce' LIMIT 1];
            insert new User(
                Username = TEST_USER_PREFIX + DateTime.now().getTime() + '@example.com',
                LastName = 'Restricted', Alias = 'nhrst', Email = 'restricted@example.com',
                ProfileId = minAccess.Id, TimeZoneSidKey = 'America/Los_Angeles', LocaleSidKey = 'en_US',
                LanguageLocaleKey = 'en_US', EmailEncodingKey = 'UTF-8');
        }
    }

    private static User restrictedUser() {
        return [SELECT Id FROM User WHERE Username LIKE :TEST_USER_PREFIX + '%' LIMIT 1];
    }

    private static User restrictedUserWithAgentAccess() {
        User u = restrictedUser();
        System.runAs(new User(Id = UserInfo.getUserId())) {
            PermissionSet ps = [SELECT Id FROM PermissionSet WHERE Name = 'NovaHome_Agent_Access'];
            insert new PermissionSetAssignment(AssigneeId = u.Id, PermissionSetId = ps.Id);
        }
        return u;
    }

    @IsTest
    static void withoutPermissionSet_cannotReadWarranties() {
        System.runAs(restrictedUser()) {
            Boolean blocked = false;
            try {
                List<Warranty__c> rows = [SELECT Id FROM Warranty__c WITH USER_MODE];
            } catch (QueryException e) {
                blocked = true;
            }
            Assert.isTrue(blocked, 'Minimum Access user without the permission set must not read Warranty__c');
        }
    }

    @IsTest
    static void withAgentAccess_readsAllRecordsItDoesNotOwn() {
        System.runAs(restrictedUserWithAgentAccess()) {
            List<Warranty__c> warranties = [SELECT Id, Order_Number__c, Status__c, Expiry_Date__c FROM Warranty__c WITH USER_MODE];
            List<Shipment__c> shipments = [SELECT Id, Status__c, Estimated_Delivery__c FROM Shipment__c WITH USER_MODE];
            List<Loyalty_Member__c> members = [SELECT Id, Tier__c, Points__c FROM Loyalty_Member__c WITH USER_MODE];
            Assert.areEqual(2, warranties.size(), 'View All on Warranty__c should expose records owned by others (OWD Private)');
            Assert.areEqual(1, shipments.size(), 'View All on Shipment__c should expose records owned by others');
            Assert.areEqual(1, members.size(), 'Loyalty is Controlled by Parent; Contact is visible, so membership is too');
        }
    }

    @IsTest
    static void withAgentAccess_cannotSeeInternalNotes() {
        System.runAs(restrictedUserWithAgentAccess()) {
            Boolean blocked = false;
            try {
                List<Warranty__c> rows = [SELECT Id, Internal_Notes__c FROM Warranty__c WITH USER_MODE];
            } catch (QueryException e) {
                blocked = true;
            }
            Assert.isTrue(blocked, 'Internal_Notes__c must be hidden from the agent by field-level security');
        }
    }

    @IsTest
    static void withAgentAccess_cannotEditOrCreate() {
        Warranty__c w = [SELECT Id FROM Warranty__c WHERE Order_Number__c = 'NH-T1'];
        Contact c = [SELECT Id FROM Contact LIMIT 1];
        System.runAs(restrictedUserWithAgentAccess()) {
            w.Status__c = 'Claimed';
            Assert.isFalse(Database.update(new List<Warranty__c>{ w }, false, AccessLevel.USER_MODE)[0].isSuccess(),
                'Agent access is read-only: update must fail');
            Warranty__c newW = new Warranty__c(Contact__c = c.Id, Order_Number__c = 'NH-T3', Coverage_Type__c = 'Standard',
                Purchase_Date__c = Date.today(), Expiry_Date__c = Date.today().addYears(1));
            Assert.isFalse(Database.insert(new List<Warranty__c>{ newW }, false, AccessLevel.USER_MODE)[0].isSuccess(),
                'Agent access is read-only: create must fail');
        }
    }

    @IsTest
    static void validationRules_rejectBadData() {
        Contact c = [SELECT Id FROM Contact LIMIT 1];
        Warranty__c badWarranty = new Warranty__c(Contact__c = c.Id, Order_Number__c = 'NH-BAD', Coverage_Type__c = 'Standard',
            Purchase_Date__c = Date.today(), Expiry_Date__c = Date.today().addDays(-1));
        Shipment__c badShipment = new Shipment__c(Contact__c = c.Id, Order_Number__c = 'NH-BAD',
            Ship_Date__c = Date.today(), Estimated_Delivery__c = Date.today().addDays(-2));
        Loyalty_Member__c badMember = new Loyalty_Member__c(Contact__c = c.Id, Tier__c = 'Bronze', Points__c = -5);

        Assert.isTrue(Database.insert(badWarranty, false).getErrors()[0].getMessage().contains('Expiry Date must be after'));
        Assert.isTrue(Database.insert(badShipment, false).getErrors()[0].getMessage().contains('Estimated Delivery cannot be before'));
        Assert.isTrue(Database.insert(badMember, false).getErrors()[0].getMessage().contains('Points cannot be negative'));
    }
}
