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

SERVICES = ('probe', 'bridge', 'scout')

def scout_local():
    assert annotation('west', 'scout', 'affinity') == 'local', 'The Service scout in west needs service.cilium.io/affinity: local'

def bridge_kept():
    assert annotation('west', 'bridge', 'shared') == 'false', 'The Service bridge in west needs service.cilium.io/shared: "false"'

if wants('scout-prefers-local'):
    scout_local()
    answered_only_by('west', 'scout', 'west')
if wants('bridge-not-shared'):
    bridge_kept()
    answered_only_by('east', 'bridge', 'east')
if wants('west-bridge-both'):
    bridge_kept()
    answered_by_both('west', 'bridge')
if wants('others-unchanged'):
    scout_local()
    bridge_kept()
    for cluster in ('west', 'east'):
        for service in SERVICES:
            assert annotation(cluster, service, 'global') == 'true', f'{service} in {cluster} must stay global'
    for service in SERVICES:
        for key in ('affinity', 'shared'):
            assert annotation('east', service, key) is None, f'Do not set {key} on {service} in east'
    for key in ('affinity', 'shared'):
        assert annotation('west', 'probe', key) is None, f'Do not set {key} on probe in west'
