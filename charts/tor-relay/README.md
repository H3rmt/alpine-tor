# Tor Relay Helm Chart

This chart deploys one Tor middle relay or bridge on a Kubernetes node. The relay's data directory (including its identity keys) is stored in a persistent volume, and the pod is pinned to a node so those keys do not move.

## Install or upgrade

The chart is published as an OCI artifact in GitHub Container Registry. No `helm repo add` is needed. The current chart version is `0.0.8`; update `--version` when installing a newer chart release.

Create a `values.yaml` and set the node selector to a label/value for the node where this relay should stay. For example:

```yaml
nodeSelector:
  kubernetes.io/hostname: tor-node-1

relay:
  mode: middle
  nickname: ExampleRelay
  contactInfo: "operator@example.org"
  orPort: 9001
  hostPort: true

persistence:
  storageClass: local-path
  size: 1Gi
  labels:
    recurring-job.longhorn.io/source: enabled
  annotations:
    kustomize.toolkit.fluxcd.io/prune: disabled

```

Find the node label values with `kubectl get nodes --show-labels`. Make sure the selected node has the configured storage class (the example uses `local-path`), or change `persistence.storageClass` to one available in your cluster. You can instead set `persistence.existingClaim` to use a pre-created PVC.

The chart adds `helm.sh/resource-policy: keep` to its PVC by default so Tor identity keys and state survive `helm uninstall`. A kept PVC is not deleted with the release; remove it manually when you intentionally want to delete the relay data. Add storage-provider or other custom PVC metadata under `persistence.annotations`.

Install the chart, or upgrade the existing release, with:

```sh
helm upgrade --install tor-relay \
  oci://ghcr.io/h3rmt/charts/tor-relay \
  --version 0.0.8 \
  --namespace tor --create-namespace \
  --values values.yaml
```

The chart defaults to the image tag `1.0.1`. Override `image.tag` to use another image release.

## Network and status

With `relay.hostPort: true`, the chart binds the ORPort on the selected node. Allow inbound TCP traffic to that port (9001 in the example) through the node firewall and any upstream router or cloud firewall.

Check the deployment and logs with:

```sh
kubectl -n tor get pods,pvc
kubectl -n tor logs deploy/tor-relay
```

See [`values.yaml`](values.yaml) for relay modes, persistence, metrics, and other options. `https://grafana.com/grafana/dashboards/24570-tor-relay-stats-monitor` contains a Grafana dashboard for Tor's MetricsPort.

### Bridge mode

Set `relay.mode: bridge` to run an obfs4 bridge. For example:

```yaml
relay:
  mode: bridge
  orPort: 9001
  ptPort: 8000
```

The chart sets Tor's `PTPort` from `relay.ptPort` (default `8000`) and, when `relay.hostPort` is enabled, publishes both `relay.orPort` and `relay.ptPort` on the selected node. Allow inbound TCP traffic to both ports through the node firewall and any upstream router or cloud firewall.

### Relay families (Happy Families)

Tor 0.4.9.2-alpha and later supports Happy Families. Generate one family key
with Tor's `tor --keygen-family MyKey` command, then create a Kubernetes Secret
from the resulting `MyKey.secret_family_key` file. Keep the private key out of
Helm values and source control:

```sh
kubectl -n tor create secret generic tor-family-key \
  --from-file=family.secret_family_key=./MyKey.secret_family_key
```

Set the `FamilyId` printed by `tor --keygen-family` and reference the Secret:

```yaml
relay:
  family:
    familyId: "wweKJrJxUDs1EdtFFHCDtvVgTKftOC/crUl1mYJv830"
    existingSecret: tor-family-key
    secretKey: family.secret_family_key
```

Use your generated ID, not the example above. Apply the same family ID and
private key Secret to every relay in that family (create the Secret in each
relay's namespace if needed). A chart init container mounts the Secret outside
Tor's data directory, then copies just that file into
`/var/lib/tor/keys/chart.secret_family_key` with mode `0600`; Tor's other
identity keys remain untouched. The chart configures `FamilyId` automatically.

If you change the Secret, restart the relay pod so the startup copy is
refreshed. After startup, check the relay descriptor for a `family-cert` entry.
