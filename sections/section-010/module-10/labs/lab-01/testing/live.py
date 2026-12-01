# Live checks for this lab. check.py runs this file in its own globals, so
# wants(), kubectl(), get(), command() and json are available here.
NS = 'starfleet-085-010-01-01'


def gateway_address():
    """The in-cluster name of the Service that Envoy Gateway made for starfleet-gateway."""
    name = kubectl('-n', NS, 'get', 'service', '-l', 'gateway.envoyproxy.io/owning-gateway-name=starfleet-gateway',
                   '-o', 'jsonpath={.items[*].metadata.name}').split()
    assert name, 'The gateway starfleet-gateway has no Service'
    return name[0] + '.' + NS


def chat(model):
    """Send one chat request from shuttle through the gateway; return (status code, body)."""
    body = json.dumps({'model': model, 'messages': [{'role': 'user', 'content': 'Hello'}]})
    result = command(['kubectl', '-n', NS, 'exec', 'shuttle', '--', 'curl', '-s', '-m', '15', '-w', '\n%{http_code}',
                      '-H', 'Content-Type: application/json', '-d', body,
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


if wants('large-backend'):
    backend = get('aiservicebackend', 'model-large', NS)['spec']
    assert (backend.get('schema') or {}).get('name') == 'OpenAI', 'The AIServiceBackend model-large must use the schema OpenAI'
    reference = backend.get('backendRef') or {}
    assert (reference.get('kind'), reference.get('name')) == ('Backend', 'model-large'), 'The AIServiceBackend model-large must point at the Backend model-large'
if wants('route-rules'):
    pairs = model_rules()
    assert ('starfleet-small', 'model-small') in pairs, 'Keep the rule that sends starfleet-small to model-small'
    large_rule()
if wants('both-models-answer'):
    large_rule()
    for model in ('starfleet-small', 'starfleet-large'):
        code, answer = chat(model)
        assert code == '200', f'A request for {model} through the gateway returned {code or "no answer"}, not 200'
        assert model in answer, f'The answer for {model} does not name that model'
if wants('unknown-model-refused'):
    large_rule()
    code, _ = chat('unknown-model')
    assert code and code != '000', 'The gateway did not answer a request for an unknown model'
    assert code != '200', 'A request for a model without a rule must not return 200'
