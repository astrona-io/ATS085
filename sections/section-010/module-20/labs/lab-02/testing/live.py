# Live checks for this lab. check.py runs this file in its own globals, so
# wants(), kubectl(), get(), command() and json are available here.
NS = 'starfleet-085-010-02-02'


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


def objective(name, priority):
    spec = get('inferenceobjective.llm-d.ai', name, NS)['spec']
    assert spec.get('priority') == priority, f'The InferenceObjective {name} needs priority {priority}'
    pools = [(ref.get('group', 'inference.networking.k8s.io'), ref.get('kind', 'InferencePool'), ref.get('name'))
             for ref in spec.get('poolRefs') or []]
    assert ('inference.networking.k8s.io', 'InferencePool', 'llama-pool') in pools, f'The InferenceObjective {name} must list llama-pool in poolRefs'


if wants('chat-objective'):
    objective('chat', 10)
if wants('batch-objective'):
    objective('batch', -5)
if wants('tagged-requests-answer'):
    objective('chat', 10)
    objective('batch', -5)
    route_status('llama-route')
    pool_ready()
    for name in ('chat', 'batch'):
        code, _ = chat('starfleet-llama', 'x-llm-d-inference-objective: ' + name)
        assert code == '200', f'A request tagged with the objective {name} returned {code or "no answer"}, not 200'
