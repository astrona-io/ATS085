# Shared helpers for this lab's live checks. check.py runs this file in its own
# globals, so wants(), kubectl(), get(), command(), CLUSTER and WORKER are available here.
import json

# The kind node CLUSTER-worker is the gateway candidate; CLUSTER-worker2 runs the example Pods.
CLIENT = CLUSTER + '-worker2'


def selector_matches(selector, labels):
    """Apply a Kubernetes label selector (matchLabels and matchExpressions)."""
    selector = selector or {}
    for key, value in (selector.get('matchLabels') or {}).items():
        if labels.get(key) != value:
            return False
    for expression in selector.get('matchExpressions') or []:
        key, operator, values = expression['key'], expression['operator'], expression.get('values') or []
        if operator == 'In' and labels.get(key) not in values:
            return False
        if operator == 'NotIn' and key in labels and labels[key] in values:
            return False
        if operator == 'Exists' and key not in labels:
            return False
        if operator == 'DoesNotExist' and key in labels:
            return False
    return True


def namespace_labels(namespace):
    return get('namespace', namespace, None)['metadata'].get('labels') or {}


def entry_selects(entry, name, namespace):
    """True when one entry of spec.selectors matches this pod."""
    labels = dict(get('pod', name, namespace)['metadata'].get('labels') or {})
    labels['io.kubernetes.pod.namespace'] = namespace
    if 'namespaceSelector' in entry and not selector_matches(entry['namespaceSelector'], namespace_labels(namespace)):
        return False
    return selector_matches(entry.get('podSelector'), labels)


def policy_selects(spec, name, namespace):
    return any(entry_selects(entry, name, namespace) for entry in spec.get('selectors') or [])


def pins_namespace(entry, namespace):
    """An entry must name its namespace, or it also matches pods with the same labels elsewhere."""
    labels = (entry.get('podSelector') or {}).get('matchLabels') or {}
    if labels.get('io.kubernetes.pod.namespace') == namespace:
        return True
    if 'namespaceSelector' in entry:
        items = json.loads(kubectl('get', 'namespace', '-o', 'json'))['items']
        matched = [item['metadata']['name'] for item in items if selector_matches(entry['namespaceSelector'], item['metadata'].get('labels') or {})]
        return matched == [namespace]
    return False


def egress_policy(name):
    """The spec of a CiliumEgressGatewayPolicy (cluster-scoped)."""
    return get('ciliumegressgatewaypolicy', name, None)['spec']


def uses_gateway(spec):
    gateway = spec.get('egressGateway') or {}
    labels = (gateway.get('nodeSelector') or {}).get('matchLabels') or {}
    assert labels == {'egress-node': 'true'}, 'The gateway must be the nodes with the label egress-node=true'
    assert gateway.get('interface') == 'eth0', 'The gateway must take its source address from the interface eth0'
    assert 'egressIP' not in gateway, 'Set the interface, not egressIP'


def pod_ip(name, namespace):
    address = get('pod', name, namespace)['status'].get('podIP')
    assert address, f'Pod {name} in {namespace} has no IP address'
    return address


def node_ip(name):
    for address in get('node', name, None)['status'].get('addresses') or []:
        if address['type'] == 'InternalIP':
            return address['address']
    raise AssertionError('Node ' + name + ' has no InternalIP address')


def egress_rows(name, namespace):
    """The rows of the egress table on CLIENT whose source is this pod's address."""
    agents = json.loads(kubectl('-n', 'kube-system', 'get', 'pod', '-l', 'k8s-app=cilium',
                                '--field-selector', 'spec.nodeName=' + CLIENT, '-o', 'json'))['items']
    assert agents, 'No Cilium agent runs on ' + CLIENT
    table = kubectl('-n', 'kube-system', 'exec', agents[0]['metadata']['name'], '-c', 'cilium-agent', '--',
                    'cilium-dbg', 'bpf', 'egress', 'list')
    address = pod_ip(name, namespace)
    return [line.split() for line in table.splitlines() if address in line.split()]


def has_row(rows, destination, gateway=None):
    return any(destination in row and (gateway is None or gateway in row) for row in rows)

NS, HARBOR = 'starfleet-085-030-cap-01', 'harbor-085-030-cap-01'

if wants('gateway-labelled'):
    nodes = [item['metadata']['name'] for item in json.loads(kubectl('get', 'nodes', '-l', 'egress-node=true', '-o', 'json'))['items']]
    assert nodes == [WORKER], 'Only ' + WORKER + ' may carry egress-node=true, found: ' + (', '.join(nodes) or 'none')
if wants('policy-selector'):
    spec = egress_policy('starfleet-egress')
    assert policy_selects(spec, 'shuttle', NS), 'The policy must select shuttle'
    assert not policy_selects(spec, 'decoy', NS), 'The policy must not select decoy'
    assert not policy_selects(spec, 'dock', HARBOR), 'The policy must not select dock in ' + HARBOR
    for entry in spec.get('selectors') or []:
        assert pins_namespace(entry, NS), 'Every selector must name the namespace ' + NS + ' with io.kubernetes.pod.namespace'
if wants('policy-destinations'):
    spec = egress_policy('starfleet-egress')
    assert spec.get('destinationCIDRs') == ['198.51.100.0/24'], 'destinationCIDRs must be only 198.51.100.0/24'
    assert spec.get('excludedCIDRs') == ['198.51.100.0/28'], 'excludedCIDRs must be only 198.51.100.0/28'
if wants('policy-gateway'):
    uses_gateway(egress_policy('starfleet-egress'))
if wants('egress-entries'):
    egress_policy('starfleet-egress')
    gateway = node_ip(WORKER)
    assert has_row(egress_rows('shuttle', NS), '198.51.100.0/24', gateway), 'The egress table has no 198.51.100.0/24 row for shuttle that names ' + WORKER
    assert not egress_rows('decoy', NS), 'decoy has a row in the egress table'
    assert not egress_rows('dock', HARBOR), 'dock in ' + HARBOR + ' has a row in the egress table'
