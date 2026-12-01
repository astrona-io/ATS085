# Live checks for this lab. check.py runs this file in its own globals, so
# wants(), kubectl(), get(), command() and json are available here.
NS = 'starfleet-085-010-02-01'


def gateway_address():
    """The in-cluster name of the Service that Envoy Gateway made for starfleet-gateway."""
    names = kubectl('-n', NS, 'get', 'service', '-l', 'gateway.envoyproxy.io/owning-gateway-name=starfleet-gateway',
                    '-o', 'jsonpath={.items[*].metadata.name}').split()
    assert names, 'The gateway starfleet-gateway has no Service'
    return names[0] + '.' + NS


def chat(model, *headers):
    """Send one chat request from shuttle through the gateway; return (status code, body)."""
    body = json.dumps({'model': model, 'messages': [{'role': 'user', 'content': 'Hello'}]})
    extra = [item for header in headers for item in ('-H', header)]
    result = command(['kubectl', '-n', NS, 'exec', 'shuttle', '--', 'curl', '-s', '-m', '15', '-w', '\n%{http_code}',
                      '-H', 'Content-Type: application/json', *extra, '-d', body,
                      'http://' + gateway_address() + ':80/v1/chat/completions'], success=False)
    answer, _, code = result.stdout.rstrip('\n').rpartition('\n')
    return code.strip(), answer

def route_status(name):
    """Assert that the HTTPRoute is Accepted with resolved references on starfleet-gateway."""
    route = get('httproute', name, NS)
    parents = [parent for parent in (route.get('status') or {}).get('parents') or []
               if (parent.get('parentRef') or {}).get('name') == 'starfleet-gateway']
    assert parents, f'The HTTPRoute {name} has no status from starfleet-gateway yet'
    conditions = {item['type']: item['status'] for item in parents[0].get('conditions') or []}
    for condition in ('Accepted', 'ResolvedRefs'):
        assert conditions.get(condition) == 'True', f'The HTTPRoute {name} reports {condition}={conditions.get(condition, "missing")}'


def pool_ready():
    """The pool and its endpoint picker must stay as the lab started them."""
    pool = get('inferencepool', 'llama-pool', NS)['spec']
    assert (pool.get('selector') or {}).get('matchLabels') == {'app': 'llama-pool'}, 'Do not change the selector of llama-pool'
    assert get('deployment', 'llama-pool', NS)['status'].get('readyReplicas') == 3, 'llama-pool must keep three ready model servers'
    assert get('deployment', 'llama-pool-epp', NS)['status'].get('readyReplicas') == 1, 'The endpoint picker llama-pool-epp must be ready'


def llama_route():
    route = get('httproute', 'llama-route', NS)['spec']
    assert any(parent.get('name') == 'starfleet-gateway' for parent in route.get('parentRefs') or []), 'llama-route must attach to starfleet-gateway'
    rules = route.get('rules') or []
    assert len(rules) == 1, 'llama-route needs exactly one rule'
    return rules[0]


if wants('route-targets-pool'):
    rule = llama_route()
    paths = [match.get('path') or {} for match in rule.get('matches') or [{}]]
    assert all(path.get('value', '/') == '/' and path.get('type', 'PathPrefix') == 'PathPrefix' for path in paths), 'The rule must match every path (PathPrefix /)'
    refs = [(ref.get('group'), ref.get('kind'), ref.get('name')) for ref in rule.get('backendRefs') or []]
    assert refs == [('inference.networking.k8s.io', 'InferencePool', 'llama-pool')], 'The rule must send requests to the InferencePool llama-pool only'
if wants('route-timeout'):
    rule = llama_route()
    assert (rule.get('timeouts') or {}).get('request') in ('120s', '2m'), 'The rule needs a request timeout of 120 seconds'
if wants('route-accepted'):
    llama_route()
    route_status('llama-route')
if wants('model-answers'):
    llama_route()
    pool_ready()
    code, answer = chat('starfleet-llama')
    assert code == '200', f'A request for starfleet-llama through the gateway returned {code or "no answer"}, not 200'
    assert 'starfleet-llama' in answer, 'The answer does not name the model starfleet-llama'
