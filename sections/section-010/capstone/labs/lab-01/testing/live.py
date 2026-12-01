# Live checks for this lab. check.py runs this file in its own globals, so
# wants(), kubectl(), get(), command() and json are available here.
NS = 'starfleet-085-010-cap-01'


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

def model_rules():
    """The (model, backend) pairs that the AIGatewayRoute routes by the x-ai-eg-model header."""
    route = get('aigatewayroute', 'starfleet-models', NS)
    pairs = set()
    for rule in route['spec'].get('rules') or []:
        for match in rule.get('matches') or []:
            for header in match.get('headers') or []:
                if header.get('name', '').lower() == 'x-ai-eg-model' and header.get('type', 'Exact') == 'Exact':
                    pairs |= {(header.get('value'), ref.get('name')) for ref in rule.get('backendRefs') or []}
    return pairs


def large_rule():
    assert ('starfleet-large', 'model-large') in model_rules(), 'The route starfleet-models has no rule that sends starfleet-large to model-large'


def pool_route():
    route = get('httproute', 'pool-route', NS)['spec']
    assert any(parent.get('name') == 'starfleet-gateway' for parent in route.get('parentRefs') or []), 'pool-route must attach to starfleet-gateway'
    assert route.get('hostnames') == ['pool.starfleet.test'], 'pool-route must match the host name pool.starfleet.test only'
    rules = route.get('rules') or []
    assert len(rules) == 1, 'pool-route needs exactly one rule'
    return rules[0]


def pool_ready():
    pool = get('inferencepool', 'llama-pool', NS)['spec']
    assert (pool.get('selector') or {}).get('matchLabels') == {'app': 'llama-pool'}, 'Do not change the selector of llama-pool'
    assert get('deployment', 'llama-pool', NS)['status'].get('readyReplicas') == 3, 'llama-pool must keep three ready model servers'
    assert get('deployment', 'llama-pool-epp', NS)['status'].get('readyReplicas') == 1, 'The endpoint picker llama-pool-epp must be ready'


if wants('large-backend'):
    backend = get('aiservicebackend', 'model-large', NS)['spec']
    assert (backend.get('schema') or {}).get('name') == 'OpenAI', 'The AIServiceBackend model-large must use the schema OpenAI'
    reference = backend.get('backendRef') or {}
    assert (reference.get('kind'), reference.get('name')) == ('Backend', 'model-large'), 'The AIServiceBackend model-large must point at the Backend model-large'
if wants('models-route'):
    large_rule()
    assert ('starfleet-small', 'model-small') in model_rules(), 'Keep the rule that sends starfleet-small to model-small'
if wants('pool-route-spec'):
    rule = pool_route()
    paths = [match.get('path') or {} for match in rule.get('matches') or [{}]]
    assert all(path.get('value', '/') == '/' and path.get('type', 'PathPrefix') == 'PathPrefix' for path in paths), 'The rule must match every path (PathPrefix /)'
    refs = [(ref.get('group'), ref.get('kind'), ref.get('name')) for ref in rule.get('backendRefs') or []]
    assert refs == [('inference.networking.k8s.io', 'InferencePool', 'llama-pool')], 'The rule must send requests to the InferencePool llama-pool only'
    assert (rule.get('timeouts') or {}).get('request') in ('120s', '2m'), 'The rule needs a request timeout of 120 seconds'
if wants('pool-route-accepted'):
    pool_route()
    parents = [parent for parent in (get('httproute', 'pool-route', NS).get('status') or {}).get('parents') or []
               if (parent.get('parentRef') or {}).get('name') == 'starfleet-gateway']
    assert parents, 'pool-route has no status from starfleet-gateway yet'
    conditions = {item['type']: item['status'] for item in parents[0].get('conditions') or []}
    for condition in ('Accepted', 'ResolvedRefs'):
        assert conditions.get(condition) == 'True', f'pool-route reports {condition}={conditions.get(condition, "missing")}'
if wants('models-answer'):
    large_rule()
    for model in ('starfleet-small', 'starfleet-large'):
        code, answer = chat(model)
        assert code == '200', f'A request for {model} through the gateway returned {code or "no answer"}, not 200'
        assert model in answer, f'The answer for {model} does not name that model'
    code, _ = chat('unknown-model')
    assert code and code != '000', 'The gateway did not answer a request for an unknown model'
    assert code != '200', 'A request for a model without a rule must not return 200'
if wants('pool-answers'):
    pool_route()
    pool_ready()
    code, answer = chat('starfleet-llama', 'Host: pool.starfleet.test')
    assert code == '200', f'A request for starfleet-llama with the host pool.starfleet.test returned {code or "no answer"}, not 200'
    assert 'starfleet-llama' in answer, 'The answer does not name the model starfleet-llama'
