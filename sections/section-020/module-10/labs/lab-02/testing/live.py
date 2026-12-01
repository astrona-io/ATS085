# Live checks for this lab. check.py runs this file in its own globals, so
# wants(), kubectl(), get() and command() are available here.
import ipaddress
import json

NS, OUTPOST = 'starfleet-085-020-01-02', 'outpost-085-020-01-02'
OUTPOST_RANGE = {'192.168.250.%d' % last for last in range(230, 236)}
STARFLEET_RANGE = {'192.168.250.%d' % last for last in range(200, 206)}


def block_addresses(block):
    """Every address of one pool block, written as a cidr or as a start and stop range."""
    if 'cidr' in block:
        network = ipaddress.ip_network(block['cidr'], strict=False)
        assert network.num_addresses <= 256, 'A block wider than /24 is too wide: ' + block['cidr']
        return {str(address) for address in network}
    start, stop = int(ipaddress.ip_address(block['start'])), int(ipaddress.ip_address(block['stop']))
    assert 0 <= stop - start < 256, 'The block from ' + block['start'] + ' to ' + block['stop'] + ' is too wide'
    return {str(ipaddress.ip_address(value)) for value in range(start, stop + 1)}


def pool_addresses(pool):
    found = set()
    for block in pool['spec'].get('blocks') or []:
        found |= block_addresses(block)
    return found


def selects(selector, facts):
    """Apply a pool's serviceSelector to a Service, described by its labels and the two special keys."""
    for key, value in (selector.get('matchLabels') or {}).items():
        if facts.get(key) != value:
            return False
    for expression in selector.get('matchExpressions') or []:
        key, operator, values = expression['key'], expression['operator'], expression.get('values') or []
        if operator == 'In' and facts.get(key) not in values:
            return False
        if operator == 'NotIn' and key in facts and facts[key] in values:
            return False
        if operator == 'Exists' and key not in facts:
            return False
        if operator == 'DoesNotExist' and key in facts:
            return False
    return True


def load_balancers(namespace):
    services = json.loads(kubectl('-n', namespace, 'get', 'service', '-o', 'json'))['items']
    return [service for service in services if service['spec'].get('type') == 'LoadBalancer']


def facts(service):
    found = dict(service['metadata'].get('labels') or {})
    found['io.kubernetes.service.namespace'] = service['metadata']['namespace']
    found['io.kubernetes.service.name'] = service['metadata']['name']
    return found


def outpost_pool():
    pool = get('ciliumloadbalancerippool', 'outpost-pool', None)
    spec = pool['spec']
    assert not spec.get('disabled'), 'The pool outpost-pool must not be disabled'
    assert pool_addresses(pool) == OUTPOST_RANGE, 'The pool outpost-pool must hold exactly 192.168.250.230 to 192.168.250.235'
    selector = spec.get('serviceSelector') or {}
    assert selector.get('matchLabels') or selector.get('matchExpressions'), 'outpost-pool needs a serviceSelector, or it serves every Service'
    outpost = load_balancers(OUTPOST)
    assert outpost, 'outpost-gateway has no LoadBalancer Service in ' + OUTPOST
    assert all(selects(selector, facts(service)) for service in outpost), 'outpost-pool must serve the Service of outpost-gateway'
    for service in load_balancers(NS):
        assert not selects(selector, facts(service)), 'outpost-pool must not serve Services in ' + NS
    assert not selects(selector, {'io.kubernetes.service.namespace': 'default', 'io.kubernetes.service.name': 'any'}), 'outpost-pool must serve only the namespace ' + OUTPOST
    return pool


def condition(resource, kind):
    return next((item for item in resource.get('status', {}).get('conditions', []) if item['type'] == kind), {})


def programmed_address(name, namespace, allowed):
    gateway = get('gateway', name, namespace)
    programmed = condition(gateway, 'Programmed')
    assert programmed.get('status') == 'True', name + ' is not Programmed: ' + programmed.get('message', 'no condition yet')
    reported = [item.get('value') for item in gateway['status'].get('addresses') or []]
    assert len(reported) == 1 and reported[0] in allowed, name + ' has the address ' + (', '.join(reported) or 'none') + ', outside its pool'
    return reported[0]


def answer(address):
    result = command(['kubectl', '-n', NS, 'exec', 'shuttle', '--', 'curl', '-s', '-m', '5', 'http://' + address + '/'], success=False)
    return result.stdout.strip()


if wants('outpost-pool'):
    outpost_pool()
if wants('outpost-gateway-programmed'):
    outpost_pool()
    programmed_address('outpost-gateway', OUTPOST, OUTPOST_RANGE)
if wants('outpost-answers'):
    outpost_pool()
    address = programmed_address('outpost-gateway', OUTPOST, OUTPOST_RANGE)
    output = answer(address)
    assert output == 'probe outpost', 'shuttle must get probe outpost from http://' + address + '/ but got: ' + (output or 'no answer')
if wants('starfleet-kept'):
    outpost_pool()
    original = get('ciliumloadbalancerippool', 'starfleet-pool', None)
    assert pool_addresses(original) == STARFLEET_RANGE, 'Do not change the blocks of starfleet-pool'
    assert (original['spec'].get('serviceSelector') or {}) == {'matchLabels': {'io.kubernetes.service.namespace': NS}}, 'Do not change the serviceSelector of starfleet-pool'
    address = programmed_address('starfleet-gateway', NS, STARFLEET_RANGE)
    output = answer(address)
    assert output == 'scout v1', 'shuttle must still get scout v1 from http://' + address + '/ but got: ' + (output or 'no answer')
