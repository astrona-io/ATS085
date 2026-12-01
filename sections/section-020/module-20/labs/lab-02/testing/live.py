# Live checks for this lab. check.py runs this file in its own globals, so
# wants(), kubectl(), get() and command() are available here.
import ipaddress

NS = 'starfleet-085-020-02-02'
SERVICES = ('bridge', 'bridge-metrics')
FIRST, LAST = ipaddress.ip_address('192.168.250.200'), ipaddress.ip_address('192.168.250.220')


def sharing_key(name):
    return (get('service', name, NS)['metadata'].get('annotations') or {}).get('lbipam.cilium.io/sharing-key')


def keys_set():
    for name in SERVICES:
        assert sharing_key(name) == 'bridge-front', f'The Service {name} needs the annotation lbipam.cilium.io/sharing-key: bridge-front, found {sharing_key(name)!r}'


def pool():
    return get('ciliumloadbalancerippool', 'starfleet-pool', None)['spec']


def address(name):
    ingress = get('service', name, NS)['status'].get('loadBalancer', {}).get('ingress') or []
    assert ingress and ingress[0].get('ip'), f'The Service {name} has no external address yet'
    return ingress[0]['ip']


def shared_address():
    keys_set()
    pool()
    first, second = address('bridge'), address('bridge-metrics')
    assert first == second, f'bridge has {first} but bridge-metrics has {second}; they must share one address'
    assert FIRST <= ipaddress.ip_address(first) <= LAST, f'The address {first} is outside 192.168.250.200-220'
    return first


if wants('sharing-keys'):
    keys_set()
if wants('pool-selector'):
    spec = pool()
    blocks = spec.get('blocks') or []
    assert [(item.get('start'), item.get('stop')) for item in blocks] == [('192.168.250.200', '192.168.250.220')], 'The pool needs one block from 192.168.250.200 to 192.168.250.220'
    assert (spec.get('serviceSelector') or {}).get('matchLabels') == {'pool': 'starfleet'}, 'The pool must select only Services with pool=starfleet'
if wants('same-address'):
    shared_address()
if wants('both-ports-answer'):
    shared = shared_address()
    for port in (80, 9090):
        result = command(['kubectl', '-n', NS, 'exec', 'shuttle', '--', 'curl', '-s', '-m', '5', f'http://{shared}:{port}/'], success=False)
        assert result.stdout.strip() == 'bridge', f'shuttle must receive bridge from {shared}:{port}, but got: ' + (result.stdout.strip() or 'no answer')
