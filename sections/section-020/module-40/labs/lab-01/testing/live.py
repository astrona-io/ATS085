# Live checks for this lab. check.py runs this file in its own globals, so
# wants(), kubectl(), get() and command() are available here.
NS = 'starfleet-085-020-04-01'
HOST = 'scout.starfleet.test'


def ingress():
    item = get('ingress', 'scout', NS)
    assert item['spec'].get('ingressClassName') == 'cilium', 'The Ingress scout must use the class cilium'
    return item


def address():
    found = ingress()['status'].get('loadBalancer', {}).get('ingress') or []
    assert found and found[0].get('ip'), 'The Ingress scout has no address yet'
    return found[0]['ip']


def paths():
    for rule in ingress()['spec'].get('rules') or []:
        if rule.get('host') == HOST:
            return {item.get('path'): item for item in (rule.get('http') or {}).get('paths') or []}
    raise AssertionError('The Ingress has no rule for the host ' + HOST)


def ask(host, path, expected):
    target = address()
    result = command(['kubectl', '-n', NS, 'exec', 'shuttle', '--', 'curl', '-s', '-m', '5', '-H', 'Host: ' + host, f'http://{target}{path}'], success=False)
    answer = result.stdout.strip()
    assert answer == expected, f'Host {host} path {path} must answer {expected!r}, but got: ' + (answer or 'no answer')


def routes_to(path, service):
    item = paths().get(path)
    assert item, f'The rule for {HOST} has no path {path}'
    backend = (item.get('backend') or {}).get('service') or {}
    assert item.get('pathType') == 'Prefix', f'The path {path} must use pathType Prefix'
    assert backend.get('name') == service and (backend.get('port') or {}).get('number') == 80, f'The path {path} must send to the Service {service} on port 80'


if wants('ingress-uses-cilium'):
    address()
if wants('host-rule'):
    routes_to('/v2', 'scout-v2')
if wants('v2-path'):
    routes_to('/v2', 'scout-v2')
    ask(HOST, '/v2', 'scout v2')
if wants('v1-path'):
    routes_to('/v1', 'scout-v1')
    ask(HOST, '/v1', 'scout v1')
if wants('default-backend'):
    backend = (ingress()['spec'].get('defaultBackend') or {}).get('service') or {}
    assert backend.get('name') == 'scout-v1' and (backend.get('port') or {}).get('number') == 80, 'The default backend must be the Service scout-v1 on port 80'
    ask('other.starfleet.test', '/v2', 'scout v1')
