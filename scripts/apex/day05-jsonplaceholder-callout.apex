// Day 5: call the public JSONPlaceholder API through the "JSONPlaceholder" Named Credential.
// "callout:JSONPlaceholder" = the base URL stored in the Named Credential (no hard-coded endpoint,
// no Remote Site Setting needed). Run: sf apex run -f scripts/apex/day05-jsonplaceholder-callout.apex
HttpRequest req = new HttpRequest();
req.setEndpoint('callout:JSONPlaceholder/users/1');
req.setMethod('GET');
req.setHeader('Accept', 'application/json');

HttpResponse res = new Http().send(req);
System.debug('HTTP ' + res.getStatusCode() + ' ' + res.getStatus());

if (res.getStatusCode() == 200) {
    Map<String, Object> user = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
    Map<String, Object> company = (Map<String, Object>) user.get('company');
    System.debug('Record returned from JSONPlaceholder:');
    System.debug('  id      : ' + user.get('id'));
    System.debug('  name    : ' + user.get('name'));
    System.debug('  username: ' + user.get('username'));
    System.debug('  email   : ' + user.get('email'));
    System.debug('  company : ' + company.get('name'));
} else {
    System.debug('Callout failed: ' + res.getBody());
}
