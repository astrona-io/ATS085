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

import ipaddress

NS = 'starfleet-085-030-01-02'


def only_selects(spec, wanted, other):
    assert policy_selects(spec, wanted, NS), 'The policy must select the Pod ' + wanted
    assert not policy_selects(spec, other, NS), 'The policy must not select the Pod ' + other
    for entry in spec.get('selectors') or []:
        assert pins_namespace(entry, NS), 'Every selector must name the namespace ' + NS + ' with io.kubernetes.pod.namespace'
    uses_gateway(spec)


if wants('wide-policy'):
    spec = egress_policy('shuttle-wide')
    only_selects(spec, 'shuttle', 'decoy')
    assert spec.get('destinationCIDRs') == ['0.0.0.0/0'], 'shuttle-wide must have the destination 0.0.0.0/0 only'
    excluded = spec.get('excludedCIDRs') or []
    for network in ('10.244.0.0/16', '10.96.0.0/12'):
        assert network in excluded, 'shuttle-wide must exclude ' + network
    node = ipaddress.ip_address(node_ip(CLIENT))
    assert any(node in ipaddress.ip_network(item, strict=False) for item in excluded), 'shuttle-wide must exclude the network of the node addresses'
if wants('specific-policy'):
    spec = egress_policy('decoy-partner')
    only_selects(spec, 'decoy', 'shuttle')
    assert spec.get('destinationCIDRs') == ['198.51.100.0/24'], 'decoy-partner must have the destination 198.51.100.0/24 only'
if wants('shuttle-uses-wide'):
    egress_policy('shuttle-wide')
    rows = egress_rows('shuttle', NS)
    assert has_row(rows, '0.0.0.0/0', node_ip(WORKER)), 'The egress table has no 0.0.0.0/0 row for shuttle that names the gateway'
if wants('decoy-uses-specific'):
    egress_policy('decoy-partner')
    rows = egress_rows('decoy', NS)
    assert has_row(rows, '198.51.100.0/24', node_ip(WORKER)), 'The egress table has no 198.51.100.0/24 row for decoy that names the gateway'
    assert not has_row(rows, '0.0.0.0/0'), 'decoy must not have a 0.0.0.0/0 row'
