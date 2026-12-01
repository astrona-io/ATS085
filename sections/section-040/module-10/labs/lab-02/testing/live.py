# Shared helpers for this lab's live checks. check.py runs this file in its own
# globals, so wants(), kubectl(), get() and command() are available here.
# The lab has two clusters: west is the lab's own context (CONTEXT) and east is
# the linked cluster with the fixed context <CONTEXT>-east.
import json
import os

NS = NAMESPACE


def east_args():
    """kubectl arguments that reach the east cluster, with the kubeconfig astrona gives when needed."""
    context = os.environ.get('ASTRONA_CLUSTER_EAST_CONTEXT') or CONTEXT + '-east'
    assert context == CONTEXT + '-east', f'Refusing to check the east context {context}; expected {CONTEXT}-east'
    if context in kubectl('config', 'get-contexts', '-o', 'name').split():
        return ['--context', context]
    kubeconfig = os.environ.get('ASTRONA_CLUSTER_EAST_KUBECONFIG')
    assert kubeconfig, 'ASTRONA_CLUSTER_EAST_KUBECONFIG is not set, so the east cluster cannot be reached'
    return ['--kubeconfig', kubeconfig, '--context', context]


CLUSTERS = {'west': ['--context', CONTEXT], 'east': east_args()}


def on(cluster, *args, success=True):
    return command(['kubectl', *CLUSTERS[cluster], *args], success=success)


def find(cluster, kind, name):
    """The object as JSON, or None when it does not exist."""
    result = on(cluster, '-n', NS, 'get', kind, name, '-o', 'json', success=False)
    return json.loads(result.stdout) if result.returncode == 0 else None


def annotation(cluster, service, key):
    found = find(cluster, 'service', service)
    assert found, f'Missing Service {service} in {NS} in {cluster}'
    return (found['metadata'].get('annotations') or {}).get('service.cilium.io/' + key)


def replies(cluster, url, count=12):
    """The distinct answers of count requests from the shuttle pod of a cluster (empty when none answer)."""
    script = f'for i in $(seq 1 {count}); do curl -s -m 1 {url}; echo; done'
    result = on(cluster, '-n', NS, 'exec', 'shuttle', '--', 'sh', '-c', script, success=False)
    return {line.strip() for line in result.stdout.splitlines() if line.strip()}


def answered_by_both(cluster, service, url=None):
    got = replies(cluster, url or 'http://' + service)
    expected = {service + ' from west', service + ' from east'}
    assert expected <= got, f'{service} from shuttle in {cluster} must be answered by both clusters but got: {sorted(got) or "no answer"}'


def answered_only_by(cluster, service, owner, url=None):
    got = replies(cluster, url or 'http://' + service)
    assert got == {f'{service} from {owner}'}, f'{service} from shuttle in {cluster} must be answered only by {owner} but got: {sorted(got) or "no answer"}'

def west_only_policy(cluster):
    """The policy probe-from-west in a cluster: selects app=probe and admits only shuttle of the cluster west."""
    policy = find(cluster, 'ciliumnetworkpolicy', 'probe-from-west')
    assert policy, f'Missing CiliumNetworkPolicy probe-from-west in {NS} in {cluster}'
    spec = policy.get('spec') or {}
    assert (spec.get('endpointSelector') or {}).get('matchLabels') == {'app': 'probe'}, f'The policy in {cluster} must select the pods labelled app=probe only'
    rules = spec.get('ingress') or []
    assert rules, f'The policy in {cluster} needs an ingress rule'
    for rule in rules:
        peers = rule.get('fromEndpoints') or []
        assert peers and set(rule) <= {'fromEndpoints', 'toPorts'}, f'Every ingress rule in {cluster} must admit pods by fromEndpoints only'
        for peer in peers:
            labels = peer.get('matchLabels') or {}
            assert labels.get('app') == 'shuttle', f'The policy in {cluster} must admit pods labelled app=shuttle only'
            assert labels.get('io.cilium.k8s.policy.cluster') == 'west', f'The policy in {cluster} must admit shuttle of the cluster west only'

if wants('policy-west'):
    west_only_policy('west')
if wants('policy-east'):
    west_only_policy('east')
if wants('west-client-allowed'):
    west_only_policy('west')
    west_only_policy('east')
    answered_by_both('west', 'probe')
if wants('east-client-denied'):
    west_only_policy('west')
    west_only_policy('east')
    got = replies('east', 'http://probe')
    assert not got, f'shuttle in east must get no answer from probe but got: {sorted(got)}'
