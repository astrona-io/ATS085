# Live checks for this lab. check.py runs this file in its own globals, so
# wants(), kubectl(), get(), command() and json are available here.
NS = 'starfleet-085-010-01-02'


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


if wants('large-rule'):
    large_rule()
    assert ('starfleet-small', 'model-small') in model_rules(), 'Keep the rule that sends starfleet-small to model-small'
if wants('cost-total-token'):
    costs = get('aigatewayroute', 'starfleet-models', NS)['spec'].get('llmRequestCosts') or []
    assert any(item.get('metadataKey') == 'llm_total_token' and item.get('type') == 'TotalToken' for item in costs), \
        'The route needs an llmRequestCosts entry with metadataKey llm_total_token and type TotalToken'
if wants('security-policy'):
    policies = json.loads(kubectl('-n', NS, 'get', 'backendsecuritypolicy', '-o', 'json'))['items']
    assert policies, 'No BackendSecurityPolicy exists in ' + NS
    def fits(spec):
        targets = {(ref.get('group'), ref.get('kind'), ref.get('name')) for ref in spec.get('targetRefs') or []}
        return (spec.get('type') == 'APIKey'
                and ((spec.get('apiKey') or {}).get('secretRef') or {}).get('name') == 'model-large-key'
                and ('aigateway.envoyproxy.io', 'AIServiceBackend', 'model-large') in targets)
    assert any(fits(item['spec']) for item in policies), \
        'No BackendSecurityPolicy of type APIKey gives the Secret model-large-key to the AIServiceBackend model-large'
if wants('both-models-answer'):
    large_rule()
    for model in ('starfleet-small', 'starfleet-large'):
        code, answer = chat(model)
        assert code == '200', f'A request for {model} through the gateway returned {code or "no answer"}, not 200'
        assert model in answer, f'The answer for {model} does not name that model'
