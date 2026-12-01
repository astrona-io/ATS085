# Live checks for this lab. check.py runs this file in its own globals, so
# wants(), kubectl(), get() and command() are available here.
import ipaddress
import json

NS = 'starfleet-085-020-02-01'
FIRST, LAST = ipaddress.ip_address('192.168.250.200'), ipaddress.ip_address('192.168.250.220')


def pool():
    spec = get('ciliumloadbalancerippool', 'starfleet-pool', None)['spec']
    return spec


def l2_policy():
    return get('ciliuml2announcementpolicy', 'starfleet-l2', None)['spec']


def service_address():
    ingress = get('service', 'bridge', NS)['status'].get('loadBalancer', {}).get('ingress') or []
    assert ingress and ingress[0].get('ip'), 'The Service bridge has no external address yet'
    return ingress[0]['ip']


def fetch(url):
    result = command(['kubectl', '-n', NS, 'exec', 'shuttle', '--', 'curl', '-s', '-m', '5', url], success=False)
    return result.stdout.strip()


if wants('pool-spec'):
    spec = pool()
    blocks = spec.get('blocks') or []
    assert [(item.get('start'), item.get('stop')) for item in blocks] == [('192.168.250.200', '192.168.250.220')], 'The pool needs one block from 192.168.250.200 to 192.168.250.220'
    assert (spec.get('serviceSelector') or {}).get('matchLabels') == {'pool': 'starfleet'}, 'The pool must select only Services with pool=starfleet'
if wants('service-has-address'):
    pool()
    address = ipaddress.ip_address(service_address())
    assert FIRST <= address <= LAST, f'The address {address} is outside 192.168.250.200-220'
if wants('policy-spec'):
    spec = l2_policy()
    assert spec.get('loadBalancerIPs') is True, 'The policy must announce load balancer addresses (loadBalancerIPs: true)'
    assert (spec.get('serviceSelector') or {}).get('matchLabels') == {'pool': 'starfleet'}, 'The policy must select Services with pool=starfleet'
    assert spec.get('interfaces') == ['^eth[0-9]+'], 'The policy must announce on interfaces matching ^eth[0-9]+'
if wants('lease-exists'):
    l2_policy()
    leases = json.loads(kubectl('-n', 'kube-system', 'get', 'lease', '-o', 'json'))['items']
    names = [item['metadata']['name'] for item in leases]
    assert 'cilium-l2announce-' + NS + '-bridge' in names, 'No lease cilium-l2announce-' + NS + '-bridge in kube-system: no node announces the address'
if wants('service-answers'):
    pool()
    l2_policy()
    output = fetch('http://' + service_address() + '/')
    assert output == 'bridge', 'shuttle must receive bridge from the Service address, but got: ' + (output or 'no answer')
