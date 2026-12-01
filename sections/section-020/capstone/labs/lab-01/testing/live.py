# Live checks for this lab. check.py runs this file in its own globals, so
# wants(), kubectl(), get() and command() are available here.
import ipaddress
import json

NS = 'starfleet-085-020-cap-01'
FIRST, LAST = ipaddress.ip_address('192.168.250.200'), ipaddress.ip_address('192.168.250.220')


def pool():
    spec = get('ciliumloadbalancerippool', 'starfleet-pool', None)['spec']
    blocks = spec.get('blocks') or []
    assert [(item.get('start'), item.get('stop')) for item in blocks] == [('192.168.250.200', '192.168.250.220')], 'The pool needs one block from 192.168.250.200 to 192.168.250.220'
    assert not spec.get('serviceSelector'), 'The pool must serve every Service, so it has no serviceSelector'
    return spec


def l2_policy():
    spec = get('ciliuml2announcementpolicy', 'starfleet-l2', None)['spec']
    assert spec.get('loadBalancerIPs') is True, 'The policy must set loadBalancerIPs: true'
    assert spec.get('interfaces') == ['^eth[0-9]+'], 'The policy must announce on the interfaces ^eth[0-9]+'
    assert not spec.get('serviceSelector'), 'The policy must announce every Service, so it has no serviceSelector'
    return spec


def gateway_address():
    pool()
    addresses = get('gateway', 'starfleet-gateway', NS).get('status', {}).get('addresses') or []
    assert addresses and addresses[0].get('value'), 'The Gateway starfleet-gateway has no address yet'
    value = addresses[0]['value']
    assert FIRST <= ipaddress.ip_address(value) <= LAST, f'The Gateway address {value} is outside 192.168.250.200-220'
    return value


def route():
    item = get('httproute', 'scout-route', NS)
    assert any(ref.get('name') == 'starfleet-gateway' for ref in item['spec'].get('parentRefs') or []), 'The HTTPRoute must attach to starfleet-gateway'
    return item


def fetch(path, expected):
    route()
    target = gateway_address()
    result = command(['kubectl', '-n', NS, 'exec', 'shuttle', '--', 'curl', '-s', '-m', '5', f'http://{target}{path}'], success=False)
    answer = result.stdout.strip()
    assert answer == expected, f'{path} at the Gateway must answer {expected!r}, but got: ' + (answer or 'no answer')


if wants('pool-spec'):
    pool()
if wants('gateway-has-address'):
    gateway_address()
if wants('policy-spec'):
    l2_policy()
if wants('lease-exists'):
    l2_policy()
    leases = json.loads(kubectl('-n', 'kube-system', 'get', 'leases', '-o', 'json'))['items']
    prefix = 'cilium-l2announce-' + NS + '.'
    found = [item for item in leases if item['metadata']['name'].startswith(prefix)]
    assert found and (found[0].get('spec') or {}).get('holderIdentity'), f'No node holds a lease named {prefix}...'
if wants('route-accepted'):
    parents = route().get('status', {}).get('parents') or []
    conditions = {item['type']: item['status'] for parent in parents for item in parent.get('conditions') or []}
    assert conditions.get('Accepted') == 'True', 'The Gateway has not accepted the HTTPRoute scout-route'
    assert conditions.get('ResolvedRefs') == 'True', 'The HTTPRoute scout-route points at a backend that does not resolve'
if wants('default-goes-to-v1'):
    fetch('/', 'scout v1')
if wants('v2-path-goes-to-v2'):
    fetch('/v2', 'scout v2')
