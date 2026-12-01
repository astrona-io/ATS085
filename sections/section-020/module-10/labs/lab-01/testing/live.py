# Live checks for this lab. check.py runs this file in its own globals, so
# wants(), kubectl(), get() and command() are available here.
import ipaddress
import json

NS = 'starfleet-085-020-01-01'
FIXED = '192.168.250.210'
ANNOTATION = 'io.cilium/lb-ipam-ips'


def block_addresses(block):
    """Every address of one pool block, written as a cidr or as a start and stop range."""
    if 'cidr' in block:
        network = ipaddress.ip_network(block['cidr'], strict=False)
        assert network.num_addresses <= 256, 'A block wider than /24 is not a fixed address: ' + block['cidr']
        return {str(address) for address in network}
    start, stop = int(ipaddress.ip_address(block['start'])), int(ipaddress.ip_address(block['stop']))
    assert 0 <= stop - start < 256, 'The block from ' + block['start'] + ' to ' + block['stop'] + ' is too wide'
    return {str(ipaddress.ip_address(value)) for value in range(start, stop + 1)}


def pool_addresses(pool):
    found = set()
    for block in pool['spec'].get('blocks') or []:
        found |= block_addresses(block)
    return found


def fixed_pool():
    pool = get('ciliumloadbalancerippool', 'gateway-fixed', None)
    assert not pool['spec'].get('disabled'), 'The pool gateway-fixed must not be disabled'
    assert pool_addresses(pool) == {FIXED}, 'The pool gateway-fixed must hold exactly ' + FIXED
    return pool


def requested_address():
    """The gateway asks for the fixed address with spec.addresses, and no annotation overrides it."""
    spec = get('gateway', 'starfleet-gateway', NS)['spec']
    annotations = (spec.get('infrastructure') or {}).get('annotations') or {}
    assert ANNOTATION not in annotations, 'Remove ' + ANNOTATION + ' from spec.infrastructure.annotations; it overrides spec.addresses'
    addresses = spec.get('addresses') or []
    assert len(addresses) == 1, 'spec.addresses must list exactly one address'
    assert addresses[0].get('type', 'IPAddress') == 'IPAddress', 'The address type must be IPAddress'
    assert addresses[0].get('value') == FIXED, 'spec.addresses must ask for ' + FIXED
    return spec


def condition(resource, kind):
    return next((item for item in resource.get('status', {}).get('conditions', []) if item['type'] == kind), {})


if wants('fixed-pool'):
    fixed_pool()
    original = get('ciliumloadbalancerippool', 'starfleet-pool', None)
    assert pool_addresses(original) == {'192.168.250.%d' % last for last in range(200, 206)}, 'Do not change the pool starfleet-pool'
if wants('gateway-address'):
    requested_address()
if wants('gateway-programmed'):
    requested_address()
    gateway = get('gateway', 'starfleet-gateway', NS)
    assert condition(gateway, 'Programmed').get('status') == 'True', 'The gateway is not Programmed: ' + condition(gateway, 'Programmed').get('message', 'no condition yet')
    reported = [item.get('value') for item in gateway['status'].get('addresses') or []]
    assert reported == [FIXED], 'status.addresses must be ' + FIXED + ', not ' + (', '.join(reported) or 'empty')
    services = json.loads(kubectl('-n', NS, 'get', 'service', '-o', 'json'))['items']
    external = [entry.get('ip') for service in services if service['spec'].get('type') == 'LoadBalancer'
                for entry in service.get('status', {}).get('loadBalancer', {}).get('ingress') or []]
    assert external == [FIXED], 'The LoadBalancer Service of the gateway must have the address ' + FIXED + ', not ' + (', '.join(map(str, external)) or 'none')
if wants('scout-answers'):
    requested_address()
    result = command(['kubectl', '-n', NS, 'exec', 'shuttle', '--', 'curl', '-s', '-m', '5', 'http://' + FIXED + '/'], success=False)
    assert result.stdout.strip() == 'scout v1', 'shuttle must get scout v1 from http://' + FIXED + '/ but got: ' + (result.stdout.strip() or 'no answer')
