# Live checks for this lab. check.py runs this file in its own globals, so
# wants(), kubectl(), get(), command() and CLUSTER are available here.
import json

NS = 'starfleet-085-020-03-01'
ROUTER_NS = 'bgp-085-020-03-01'


def selector_matches(selector, labels):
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


def node_address(name):
    addresses = get('node', name, None)['status'].get('addresses') or []
    found = [item['address'] for item in addresses if item['type'] == 'InternalIP']
    assert found, 'The node ' + name + ' has no InternalIP'
    return found[0]


def peer_config():
    return get('ciliumbgppeerconfig', 'router', None)['spec']


def cluster_config():
    return get('ciliumbgpclusterconfig', 'starfleet-bgp', None)['spec']


def advertisement():
    item = get('ciliumbgpadvertisement', 'services', None)
    assert (item['metadata'].get('labels') or {}).get('advertise') == 'bgp', 'The advertisement services needs the label advertise: bgp'
    return item['spec']


def vtysh(text):
    result = command(['kubectl', '-n', ROUTER_NS, 'exec', 'frr', '--', 'vtysh', '-c', text], success=False)
    assert result.returncode == 0, 'Could not read the router: ' + (result.stderr.strip().splitlines() or ['no output'])[-1]
    return result.stdout


def established():
    summary = json.loads(vtysh('show bgp summary json'))
    peers = (summary.get('ipv4Unicast') or {}).get('peers') or {}
    speaker = node_address(CLUSTER + '-worker')
    state = (peers.get(speaker) or {}).get('state')
    assert state == 'Established', f'The router session with {speaker} is {state or "missing"}, not Established'


def service_address():
    ingress = get('service', 'bridge', NS)['status'].get('loadBalancer', {}).get('ingress') or []
    assert ingress and ingress[0].get('ip'), 'The Service bridge has no external address'
    return ingress[0]['ip']


if wants('peer-config'):
    families = peer_config().get('families') or []
    assert any(item.get('afi') == 'ipv4' and item.get('safi') == 'unicast'
               and selector_matches(item.get('advertisements'), {'advertise': 'bgp'})
               and (item.get('advertisements') or {}) for item in families), \
        'The peer config needs the family ipv4/unicast with an advertisements selector for advertise=bgp'
if wants('cluster-config'):
    spec = cluster_config()
    assert (spec.get('nodeSelector') or {}).get('matchLabels') == {'bgp': 'enabled'}, 'The cluster config must select the nodes with bgp=enabled'
    instances = spec.get('bgpInstances') or []
    assert len(instances) == 1 and instances[0].get('localASN') == 65001, 'Use one BGP instance with localASN 65001'
    peers = instances[0].get('peers') or []
    router = node_address(CLUSTER + '-worker2')
    assert any(peer.get('peerASN') == 65000 and peer.get('peerAddress') == router
               and (peer.get('peerConfigRef') or {}).get('name') == 'router' for peer in peers), \
        f'The instance needs a peer with peerASN 65000, peerAddress {router} and peerConfigRef router'
if wants('advertisement'):
    spec = advertisement()
    labels = get('service', 'bridge', NS)['metadata'].get('labels') or {}
    assert any(item.get('advertisementType') == 'Service'
               and 'LoadBalancerIP' in ((item.get('service') or {}).get('addresses') or [])
               and item.get('selector') and selector_matches(item.get('selector'), labels)
               for item in spec.get('advertisements') or []), \
        'The advertisement needs type Service, the address type LoadBalancerIP and a selector that matches the Service bridge'
if wants('session-established'):
    cluster_config()
    peer_config()
    established()
if wants('route-learned'):
    advertisement()
    established()
    address = service_address()
    routes = vtysh('show bgp ipv4 unicast')
    assert address + '/32' in routes, f'The router has no BGP route for {address}/32'
