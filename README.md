# BaSyx Go Helm Charts

This repository contains a Helm chart for deploying an Eclipse BaSyx Go based environment on Kubernetes.

The chart installs the BaSyx Go backend services, a PostgreSQL database, optional Keycloak-based authentication, optional ABAC authorization, ingress resources (or Gateway API `HTTPRoute` resources as an opt-in alternative), certificates, the AAS Web UI or BaSyx Studio and optional supporting runtime tests.

The repository follows the common Helm multi-chart layout:

```text
charts/basyx/           Helm chart for BaSyx Go
examples/postman/       Postman collections for example setups
values/                 Custom values examples and deployment overlays
```

The main chart is located at `charts/basyx`. All commands below are written from the repository root.

## What Gets Deployed

The `basyx` chart can deploy these components:

| Component | Purpose |
| --- | --- |
| `keycloak` | Identity provider for the Web UI and secured BaSyx services |
| `aasDiscovery` | AAS discovery service |
| `aasRegistry` | AAS registry service |
| `aasRepository` | AAS repository service |
| `aasEnvironment` | Integrated AAS environment service bundling AAS, submodel, concept description, registry and discovery APIs |
| `dppApi` | Digital Product Passport API service |
| `submodelRegistry` | Submodel registry service |
| `submodelRepository` | Submodel repository service |
| `cdRepository` | Concept description repository |
| `companyLookup` | Company endpoint directory for dataspace participants |
| `digitalTwinRegistry` | Digital twin registry |
| `aasWebGui` | Web UI for browsing and uploading AAS data |
| `basyxStudio` | BaSyx Studio, a web workbench for the services of the release and others; instead of or next to the Web UI |
| `datalink` | BaSyx DataLink, which runs the mappings of AIMC submodels and writes asset values to the AAS |
| `database` | PostgreSQL cluster managed by CloudNativePG |
| `configurationService` | One-shot BaSyx Go job that initializes and migrates the PostgreSQL schema |

## How The Deployment Works

A deployment is one Helm release, usually named `basyx`, installed into one Kubernetes namespace.

The default chart values live in:

```text
charts/basyx/values.yaml
```

Custom values files live outside the chart, for example:

```text
values/values.catena-x.example.yaml
values/values.example.yaml
values/values.gatewayapi-managed.example.yaml
values/values.gatewayapi.example.yaml
values/values.minimal.yaml
values/values.observability.example.yaml
values/values.autoscaling.example.yaml
values/values.secured.example.yaml
values/values.studio.example.yaml
```

A custom values file usually defines the public host, enabled services, image tags, TLS settings, and optional security settings such as Keycloak users or ABAC rules.

## Prerequisites

You need:

- A Kubernetes cluster and a working `kubectl` context
- Helm 3
- An ingress controller, for example nginx ingress or Azure Application Gateway Ingress Controller
- cert-manager, because the chart renders `cert-manager.io/v1` resources
- CloudNativePG, because the chart renders `postgresql.cnpg.io/v1` database clusters
- Optional: `helm-unittest` for local chart tests

Check the current cluster context before installing:

```bash
kubectl config current-context
kubectl get nodes
```

If you work with multiple clusters, pass the context explicitly:

```bash
--kube-context custom-rke
```

## Install Required Operators

Install CloudNativePG if it is not already installed:

```bash
helm repo add cnpg https://cloudnative-pg.github.io/charts
helm repo update

helm upgrade --install cnpg cnpg/cloudnative-pg \
  --namespace cnpg-system \
  --create-namespace
```

Install cert-manager if it is not already installed:

```bash
helm repo add jetstack https://charts.jetstack.io --force-update
helm repo update

helm upgrade --install cert-manager jetstack/cert-manager \
  --namespace cert-manager \
  --create-namespace \
  --version v1.19.3 \
  --set crds.enabled=true
```

Verify the required CRDs are available:

```bash
kubectl api-resources | grep cert-manager.io
kubectl api-resources | grep postgresql.cnpg.io
```

## Create A Custom Values File

Start by copying one of the provided example values files:

```bash
# Unsecured deployment without Keycloak and ABAC.
cp values/values.example.yaml values/values.my-environment.yaml

# Minimal deployment with only AAS Environment and Web UI.
cp values/values.minimal.yaml values/values.my-minimal-environment.yaml

# Secured deployment with Keycloak and ABAC.
cp values/values.secured.example.yaml values/values.my-secured-environment.yaml

# Catena-X oriented deployment with marker-based DTR and Submodel access.
cp values/values.catena-x.example.yaml values/values.my-catena-x-environment.yaml

# Optional logging and tracing overlay for an existing Collector.
cp values/values.observability.example.yaml values/values.my-observability.yaml

# Optional HPA overlay for a BaSyx Go backend.
cp values/values.autoscaling.example.yaml values/values.my-autoscaling.yaml

# Optional BaSyx Studio overlay.
cp values/values.studio.example.yaml values/values.my-studio.yaml
```

The unsecured example enables the core BaSyx Go services and the Web UI:

```yaml
instanceName: example
host: basyx.example.com

tls:
  enabled: true
  hosts:
    - basyx.example.com

ingress:
  issuer: internal-issuer

internal:
  certificateIssuer:
    name: internal-issuer
    autocreateCa: true
    autocreateCaSecretName: internal-issuer-ca

keycloak:
  enabled: false

aasDiscovery:
  enabled: true
aasRegistry:
  enabled: true
aasRepository:
  enabled: true
aasEnvironment:
  enabled: false
dppApi:
  enabled: false
submodelRegistry:
  enabled: true
submodelRepository:
  enabled: true
cdRepository:
  enabled: true
companyLookup:
  enabled: false
aasWebGui:
  enabled: true
  infrastructureConfig:
    infrastructures:
      default: main
      main:
        security:
          type: None

abac:
  enabled: false
```

The `aasWebGui.infrastructureConfig...security.type: None` override is intentional for unsecured deployments. Without it, the Web UI would inherit the chart's secured default configuration.

Use `values/values.secured.example.yaml` when you want authentication and authorization enabled from the start. It enables Keycloak, initializes an example admin user and enables ABAC with the chart default rule that grants full access to users with token claim `role=admin`.

Use `values/values.minimal.yaml` when you want the BaSyx Go MinimalExample style deployment. It enables only `aasEnvironment` and `aasWebGui`; the individual AAS/Submodel registries and repositories stay disabled because the AAS Environment exposes those APIs through one component.

For DPP API deployments, enable `dppApi` in your own values file. DPP commonly runs together with `aasEnvironment` and `aasWebGui`, but it is configured through the same service block pattern as the other optional BaSyx Go services.

Use `values/values.catena-x.example.yaml` when you want a Catena-X oriented setup. It enables Keycloak, ABAC, Digital Twin Registry and Submodel Repository with BPN-based marker access rules.

Use `values/values.observability.example.yaml` as an overlay when BaSyx logs
should use JSON and traces should be exported to an existing OpenTelemetry
Collector. It does not deploy an observability backend.

Do not publish production passwords or client secrets. For public examples, use placeholders and inject real credentials through your deployment pipeline or an external secret management solution.

## Render Before Installing

Always render the chart before the first install. This catches schema errors and missing CRDs early:

```bash
helm lint charts/basyx -f values/values.example.yaml
helm lint charts/basyx -f values/values.minimal.yaml
helm lint charts/basyx -f values/values.secured.example.yaml
helm lint charts/basyx -f values/values.catena-x.example.yaml
helm lint charts/basyx -f values/values.minimal.yaml -f values/values.observability.example.yaml
helm lint charts/basyx -f values/values.example.yaml -f values/values.autoscaling.example.yaml

helm template basyx charts/basyx \
  -n basyx-custom \
  -f values/values.example.yaml
```

If you use chart-local custom certificates, render from the repository root so the chart can read files under `charts/basyx/config-files/`.

## Install BaSyx Go

Install the release:

```bash
helm upgrade --install basyx charts/basyx \
  --kube-context custom-rke \
  -n basyx-custom \
  --create-namespace \
  -f values/values.example.yaml
```

If you are already on the correct Kubernetes context, `--kube-context` is optional:

```bash
helm upgrade --install basyx charts/basyx \
  -n basyx-custom \
  --create-namespace \
  -f values/values.example.yaml
```

## Check The Deployment

Check the Helm release:

```bash
helm --kube-context custom-rke status basyx -n basyx-custom
helm --kube-context custom-rke history basyx -n basyx-custom
```

Check Kubernetes resources:

```bash
kubectl --context custom-rke get pods,svc,ingress \
  -n basyx-custom
```

Wait for a service rollout:

```bash
kubectl --context custom-rke rollout status \
  deployment/basyx-aas-registry \
  -n basyx-custom
```

Check logs:

```bash
kubectl --context custom-rke logs \
  -n basyx-custom \
  deploy/basyx-aas-registry \
  -c aas-registry
```

Run runtime Helm tests:

```bash
helm --kube-context custom-rke test basyx \
  -n basyx-custom \
  --logs
```

## Access The Services

With the default paths, services are exposed below one host:

| Service | URL pattern |
| --- | --- |
| AAS Web UI | `https://<host>/aas-gui/` |
| BaSyx Studio | `https://<host>/studio/` |
| Keycloak | `https://<host>/identity-management` |
| AAS Discovery | `https://<host>/aas-discovery` |
| AAS Registry | `https://<host>/aas-registry` |
| AAS Repository | `https://<host>/aas-repository` |
| AAS Environment | `https://<host>/aas-environment` |
| DPP API | `https://<host>/dpp-api/v1/dpps` |
| Submodel Registry | `https://<host>/submodel-registry` |
| Submodel Repository | `https://<host>/submodel-repo` or your custom override |
| Concept Description Repository | `https://<host>/cd-repository` |
| Company Lookup | `https://<host>/company-lookup/companies` |
| Digital Twin Registry | `https://<host>/digital-twin-registry` |

Company Lookup intentionally has no resource at the bare `/company-lookup` path. Use `/company-lookup/companies`, `/company-lookup/description`, `/company-lookup/swagger` or `/company-lookup/health`.

DPP API exposes its main API below `/dpp-api/v1/dpps`, Swagger UI below `/dpp-api/swagger`, OpenAPI below `/dpp-api/api-docs/openapi.yaml` and health below `/dpp-api/health` when using the default path.

## Upgrade A Deployment

Change the custom values and run:

```bash
helm upgrade basyx charts/basyx \
  --kube-context custom-rke \
  -n basyx-custom \
  -f values/values.example.yaml
```

For safer upgrades, render first and optionally use the Helm diff plugin:

```bash
helm diff upgrade basyx charts/basyx \
  --kube-context custom-rke \
  -n basyx-custom \
  -f values/values.example.yaml
```

See [CHANGELOG.md](CHANGELOG.md) for the changes in each chart version and the steps an upgrade needs. Read the entries between your current and the target version before upgrading.

## Uninstall

Uninstall the Helm release:

```bash
helm uninstall basyx \
  --kube-context custom-rke \
  -n basyx-custom
```

CloudNativePG database PVCs and manually created secrets may need separate cleanup, depending on your cluster retention policy.

## Configuration Overview

### Global Values

| Value | Description |
| --- | --- |
| `instanceName` | Logical deployment name. Useful for templated certificate paths and UI labels. |
| `host` | Public DNS host used by ingress, default chart-managed Keycloak issuer URLs and Web UI URLs. |
| `nameOverride` | Overrides the chart name used in generated resource names. |
| `fullnameOverride` | Overrides the generated release name. |
| `paths.*` | Public URL paths for the services. All paths should start with `/`. |
| `environment.common.*` | Shared environment variables loaded by BaSyx backend services. |

### TLS And Certificates

| Value | Description |
| --- | --- |
| `tls.enabled` | Enables TLS-related mounts and ingress TLS rendering. |
| `tls.hosts` | Hosts included in rendered TLS resources. |
| `tls.secretName` | Existing TLS Secret used by all generated ingress resources. Defaults to `<release-name>-tls-secret` when empty. |
| `ingress.className` | Global `spec.ingressClassName` default inherited by all service ingress resources. Defaults to `nginx`. |
| `ingress.annotations` | Global ingress annotations merged into all service ingress resources. Service-local annotations override global annotations. |
| `ingress.issuer` | Existing namespaced cert-manager issuer for ingress certificates. |
| `ingress.clusterIssuer` | Existing cluster issuer for ingress certificates. |
| `internal.certificateIssuer.autocreateCa` | Creates an internal self-signed CA and issuer. |
| `internal.certificateIssuer.name` | Internal issuer name used by generated certificates. |

The chart sets `spec.privateKey.rotationPolicy: Always` on the generated CA certificate to avoid cert-manager v1.18+ default-change warnings.

### Ingress Controllers

The chart defaults to nginx ingress, but the generated Kubernetes Ingress resources are not nginx-specific. Configure another ingress controller globally with `ingress.className` and `ingress.annotations`; individual services can still override those settings under `<service>.ingress`.

Service routes use Kubernetes `pathType: Prefix` by default because it is portable across common ingress controllers. Override `<service>.ingress.hosts[].paths[].pathType` only when your controller explicitly requires another mode such as `ImplementationSpecific`.

Example for Azure Application Gateway Ingress Controller:

```yaml
host: basyx.example.com

tls:
  enabled: true
  secretName: tls-secret
  hosts:
    - "{{ .Values.host }}"

ingress:
  className: azure-application-gateway
  clusterIssuer: letsencrypt
  annotations:
    appgw.ingress.kubernetes.io/ssl-redirect: "true"
    nginx.ingress.kubernetes.io/proxy-body-size: null
```

Use `ingress.className` for AGIC instead of the legacy `kubernetes.io/ingress.class` annotation. Kubernetes rejects manifests when both values are set and do not match exactly. `null` removes an inherited default annotation, which is useful when switching away from nginx and avoiding nginx-specific annotations on non-nginx controllers.

### Gateway API (HTTPRoute)

As an alternative to Ingress, each service can optionally be exposed through a [Gateway API](https://gateway-api.sigs.k8s.io/) `HTTPRoute` resource instead. This is opt-in and disabled by default per service; Ingress remains the default routing mechanism for the chart.

Using this feature requires the Gateway API CRDs to already be installed in the cluster, and either a `Gateway` resource that already exists (bring-your-own, the default) or `gatewayApi.gateway.enabled: true` to let the chart create its own (see below).

Enable `<service>.httpRoute.enabled` per service to render its `HTTPRoute`. Every `HTTPRoute` needs at least one `parentRefs` entry, resolved in this order:

1. `<service>.httpRoute.parentRefs`, if non-empty.
2. Otherwise the chart-wide `gatewayApi.parentRefs` default.
3. Otherwise, if `gatewayApi.gateway.enabled: true`, a `parentRefs` entry pointing at the Gateway the chart itself creates (see below) - no need to also set `gatewayApi.parentRefs` in that case.
4. If all of the above are empty while `httpRoute.enabled: true`, the chart fails the render with an explicit error instead of emitting an `HTTPRoute` with an invalid empty `spec.parentRefs`, which the Gateway API rejects.

Example pointing at an existing Gateway and enabling Gateway API routing for Keycloak:

```yaml
gatewayApi:
  parentRefs:
    - name: my-gateway
      namespace: gateway-system
      sectionName: https

keycloak:
  httpRoute:
    enabled: true
```

A service can override the chart-wide default by setting its own `<service>.httpRoute.parentRefs`, which then takes precedence over `gatewayApi.parentRefs`.

| Value | Description |
| --- | --- |
| `gatewayApi.parentRefs` | Chart-wide default `parentRefs`, used by any `HTTPRoute` that does not define its own. |
| `<service>.httpRoute.enabled` | Enables rendering an `HTTPRoute` for the service. Disabled by default. |
| `<service>.httpRoute.parentRefs` | Service-local `parentRefs`. Overrides `gatewayApi.parentRefs` when non-empty. |
| `<service>.httpRoute.annotations` | Annotations added to the service's `HTTPRoute` metadata. |
| `<service>.httpRoute.hosts` | Hostnames and paths routed to the service. Uses the Gateway API `pathType` values (`Exact`, `PathPrefix`, `RegularExpression`), which are not the same enum as the Ingress `pathType`. |

#### Optionally letting the chart create its own Gateway

A `Gateway` is cluster-operator-owned, shared infrastructure in the Gateway API model - normally one `Gateway` serves `HTTPRoute`s from many applications, and every self-created `Gateway` typically provisions its own LoadBalancer. For that reason `gatewayApi.gateway.enabled` defaults to `false` and bring-your-own via `gatewayApi.parentRefs` remains the primary, recommended path. Enable it for standalone/demo deployments that don't have a pre-existing shared `Gateway` to attach to:

```yaml
gatewayApi:
  gateway:
    enabled: true
    className: envoy-gateway # GatewayClass name - required, no cluster-portable default

keycloak:
  httpRoute:
    enabled: true
```

This renders one `Gateway` (named `<release-name>-gateway` unless `gatewayApi.gateway.name` is set, carrying the same `app.kubernetes.io/*`/`helm.sh/chart` labels as every other chart resource) with a fixed `http` listener and, unless `gatewayApi.gateway.tls.enabled: false`, a fixed `https` listener terminating TLS with the certificate named by `gatewayApi.gateway.tls.secretName` (defaults to `tls.secretName` / `<release-name>-tls-secret` - the same secret name the Ingress path uses, so the two can share a certificate if you point both at the same issuer). Both listeners are scoped to `host`, matching how the Ingress path is host-scoped too - required for cert-manager's [gateway-shim](https://cert-manager.io/docs/usage/gateway/) to know which hostname to request a certificate for.

To have cert-manager actually issue that certificate, set `gatewayApi.gateway.issuer` or `gatewayApi.gateway.clusterIssuer`; the chart then annotates the Gateway with `cert-manager.io/issuer`/`cert-manager.io/cluster-issuer` accordingly, so gateway-shim issues the certificate independently of whether any Ingress is ever rendered. This is deliberately its own, separate setting rather than a reuse of `ingress.issuer`/`ingress.clusterIssuer`/`ingress.certificateIssuer` - Gateway API usage should not implicitly depend on the Ingress-shaped values. Point it at the same Issuer name as the Ingress path (e.g. `internal-issuer` when using the internal CA, see `internal.certificateIssuer`) to reuse that certificate, or at a different one to issue the Gateway its own. `gatewayApi.gateway.annotations` always takes precedence over the derived annotation, for full manual control. If you need more control over listeners than these opinionated defaults offer, use the bring-your-own path (`gatewayApi.parentRefs`) against a `Gateway` you manage yourself instead.

The derived `parentRefs` (see step 3 above) always target the `https` listener while `gatewayApi.gateway.tls.enabled` is `true` (the default). The `http` listener is still created and its port is still exposed, but no `HTTPRoute` attaches to it automatically, and the chart does not configure an HTTP-to-HTTPS redirect. To route plain HTTP traffic for a service instead, set that service's own `<service>.httpRoute.parentRefs` with `sectionName: http` explicitly.

| Value | Description |
| --- | --- |
| `gatewayApi.gateway.enabled` | Lets the chart create its own `Gateway` instead of requiring one to already exist. Disabled by default. |
| `gatewayApi.gateway.name` | Name of the chart-created `Gateway`. Defaults to `<release-name>-gateway`. |
| `gatewayApi.gateway.className` | `GatewayClass` name. Required when enabled. |
| `gatewayApi.gateway.annotations` | Annotations added to the `Gateway` metadata. Takes precedence over the derived cert-manager annotation below. |
| `gatewayApi.gateway.issuer` | Namespaced cert-manager `Issuer` name, annotated as `cert-manager.io/issuer`. Independent of `ingress.issuer`. |
| `gatewayApi.gateway.clusterIssuer` | Cert-manager `ClusterIssuer` name, annotated as `cert-manager.io/cluster-issuer`. Independent of `ingress.clusterIssuer`. Ignored when `issuer` is also set. |
| `gatewayApi.gateway.port` | Port for the fixed `http` listener. Defaults to `80`. |
| `gatewayApi.gateway.tls.enabled` | Whether to also render the fixed `https` listener. Defaults to `true`. |
| `gatewayApi.gateway.tls.port` | Port for the `https` listener. Defaults to `443`. |
| `gatewayApi.gateway.tls.secretName` | TLS certificate secret for the `https` listener. Defaults to `tls.secretName` / `<release-name>-tls-secret`. |

### Additional CA Certificates

BaSyx services sometimes need to call HTTPS endpoints that use private CAs. Add those CAs with `internal.CACertificates.trustStore`.

Inline certificate bundle:

```yaml
internal:
  CACertificates:
    trustStore:
      additionalCACertificates: |-
        -----BEGIN CERTIFICATE-----
        ...
        -----END CERTIFICATE-----
```

Chart-local certificate directory:

```yaml
instanceName: custom

internal:
  CACertificates:
    trustStore:
      chartFileDirectory: /config-files/certs/{{ .Values.instanceName }}
```

Expected directory inside the chart:

```text
charts/basyx/config-files/certs/custom/
  partner-root-ca.crt
  external-service-ca.crt
```

The chart projects configured certificate sources into the pods and updates `SSL_CERT_DIR` automatically.

### Database

By default, the chart creates a CloudNativePG cluster:

```yaml
database:
  clusterName: basyx-database
  type: postgres
  database: basyx
  owner: basyx
  instances: 3
  storage:
    size: 10Gi
```

For smaller development deployments, reduce the number of database instances and storage size:

```yaml
database:
  instances: 1
  storage:
    size: 5Gi
```

The values `postgres`, `managed` and `cnpg` all keep this managed database behavior for backwards compatibility.

#### Production CloudNativePG configuration

The chart can select storage classes independently for `PGDATA` and WAL, set PostgreSQL resources and parameters, and pass CloudNativePG scheduling rules through to the managed cluster. Start from [`values/values.postgres-production.example.yaml`](values/values.postgres-production.example.yaml):

```yaml
database:
  instances: 3
  storage:
    size: 100Gi
    storageClass: low-latency-block
  walStorage:
    enabled: true
    size: 20Gi
    storageClass: low-latency-block
  resources:
    requests:
      cpu: "2"
      memory: 8Gi
    limits:
      cpu: "2"
      memory: 8Gi
  affinity:
    enablePodAntiAffinity: true
    podAntiAffinityType: preferred
    topologyKey: topology.kubernetes.io/zone
  topologySpreadConstraints:
    - maxSkew: 1
      topologyKey: topology.kubernetes.io/zone
      whenUnsatisfiable: ScheduleAnyway
      labelSelector: {}
      matchLabelKeys:
        - cnpg.io/cluster
  postgresql:
    parameters:
      max_connections: "300"
      shared_buffers: 2GB
      effective_cache_size: 6GB
```

Treat these values as a starting point, not universal production settings. Resource limits, PostgreSQL parameters, volume sizes, and topology rules must match the workload and the available nodes. The example uses equal CPU and memory requests and limits to give the PostgreSQL pods Guaranteed Kubernetes QoS. It uses preferred zone anti-affinity and `ScheduleAnyway` topology spreading so a labeled single-zone or capacity-constrained cluster can still schedule the database. `matchLabelKeys` derives the cluster label value from each incoming CloudNativePG pod instead of duplicating `database.clusterName`.

Before using the zone rules, verify that every eligible database node has a zone label:

```bash
kubectl get nodes -L topology.kubernetes.io/zone
```

Nodes without the configured topology key are not eligible for these pods. If the cluster does not use zone labels, change both `database.affinity.topologyKey` and `database.topologySpreadConstraints[].topologyKey` to `kubernetes.io/hostname`, or add consistent zone labels before deployment. Change either scheduling rule to a hard requirement only after verifying that enough eligible zones and nodes always exist.

Benchmark every candidate StorageClass on the target infrastructure before selecting it. CloudNativePG provides an `fio` command for its `kubectl cnpg` plugin. Run destructive storage benchmarks only in staging or pre-production:

```bash
kubectl cnpg fio basyx-storage-test \
  --namespace basyx-storage-test \
  --storageClass low-latency-block \
  --pvcSize 20Gi
```

Compare latency, IOPS, throughput, and sustained write behavior with a PostgreSQL-like block size. Also run workload-level tests such as `pgbench` or the BaSyx load test before changing production. See the [CloudNativePG benchmarking guide](https://cloudnative-pg.io/docs/1.30/benchmarking/).

The example intentionally leaves workload-dependent memory settings such as `work_mem` and `maintenance_work_mem` at their PostgreSQL defaults. `work_mem` can be allocated by several operations in one query and across concurrent connections. Set these parameters only after budgeting shared memory, connection overhead, autovacuum and maintenance memory, per-query memory, and operating-system headroom below the pod memory limit.

Enabling `database.walStorage.enabled` creates a dedicated WAL PVC for every instance. CloudNativePG does not support removing `walStorage` from an existing cluster after it has been enabled. Decide on the WAL layout before production rollout, include both PGDATA and WAL in capacity monitoring, backup, recovery, and instance-recreation procedures, and always treat an instance's PGDATA and WAL volumes as a pair.

Increasing `storage.size` or `walStorage.size` requires a StorageClass that supports volume expansion. Kubernetes PVCs cannot be shrunk. Changing `storageClass` in values does not migrate existing PVCs to new storage; moving a cluster requires a planned CloudNativePG migration or volume-recreation procedure. Follow the [CloudNativePG 1.30 storage guidance](https://cloudnative-pg.io/docs/1.30/storage/) before changing an existing cluster.

The chart fields in this section, including the nested affinity and label-selector structures, are validated against the stable `postgresql.cnpg.io/v1` API documented for CloudNativePG 1.30. Confirm compatibility with the operator version installed in the target cluster during upgrades.

Render and review the production example before installing:

```bash
helm lint charts/basyx -f values/values.postgres-production.example.yaml
helm template basyx charts/basyx \
  -f values/values.postgres-production.example.yaml \
  > rendered-postgres-production.yaml
```

#### Existing PostgreSQL Database

To use an existing PostgreSQL database instead of deploying CloudNativePG, set `database.type` to `external`.

Recommended for production: point the chart to an existing Kubernetes Secret:

```yaml
database:
  type: external
  existingSecret: basyx-external-postgres
```

The Secret must exist in the same namespace as the BaSyx release and contain these keys:

```text
host
port
dbname
user
password
jdbc-uri
```

For BaSyx Go backend services, the Secret can additionally contain optional PostgreSQL keys:

```text
sslmode
sslcert
sslkey
sslrootcert
connectTimeoutSeconds
applicationName
fallbackApplicationName
searchPath
options
timezone
```

These optional keys are rendered as optional `POSTGRES_*` environment variables. `searchPath` becomes `POSTGRES_SEARCHPATH` for BaSyx Go. For generated inline Secrets, it is also translated into the JDBC parameter `currentSchema` so Keycloak can use the same generated `jdbc-uri`.

Create such a Secret, for example:

```bash
kubectl -n basyx-custom create secret generic basyx-external-postgres \
  --from-literal=host='postgres.example.internal' \
  --from-literal=port='5432' \
  --from-literal=dbname='basyx' \
  --from-literal=user='basyx' \
  --from-literal=password='change-me' \
  --from-literal=jdbc-uri='jdbc:postgresql://postgres.example.internal:5432/basyx?sslmode=require&currentSchema=myschema' \
  --from-literal=sslmode='require' \
  --from-literal=searchPath='myschema'
```

Then install with the external database overlay:

```bash
helm upgrade --install basyx charts/basyx \
  -n basyx-custom \
  --create-namespace \
  -f values/values.example.yaml \
  -f values/values.external-db.example.yaml
```

For quick test deployments, the connection values can also be provided inline. In that case, the chart renders a Secret automatically:

```yaml
database:
  type: external
  existingSecret: ""
  external:
    host: postgres.example.internal
    port: "5432"
    dbname: basyx
    user: basyx
    password: change-me
    sslmode: require
    searchPath: myschema
```

Inline values are easier to use, but less safe: the password is stored in the values file and in Helm release data. Do not commit real database passwords to Git. Use `existingSecret` for shared, production or GitOps-managed environments.

When the external database is independently managed and expected to be reachable before installing the chart, the Configuration Service database wait initContainer can be disabled:

```yaml
configurationService:
  waitForDatabase:
    enabled: false
```

#### Service-Specific PostgreSQL Databases

The global `database` block is used by all BaSyx Go backend services by default. Individual services can override that connection when a deployment needs separate databases, for example when registries should use a shared core database while repositories use a namespace-local database.

Recommended for production: reference an existing Secret on the service:

```yaml
database:
  type: postgres
  clusterName: basyx-company-database

aasRegistry:
  enabled: true
  database:
    existingSecret: basyx-core-postgres

aasDiscovery:
  enabled: true
  database:
    existingSecret: basyx-core-postgres

aasRepository:
  enabled: true
  # No override: uses the global database above.
```

The referenced Secret must contain the same required keys as the global external database Secret: `host`, `port`, `dbname`, `user`, `password` and `jdbc-uri`. It can also contain the optional PostgreSQL keys listed above, for example `sslmode` and `searchPath`.

For quick test deployments, a service can also define the connection inline. The chart renders a service-specific Secret automatically:

```yaml
aasRegistry:
  enabled: true
  database:
    type: external
    host: postgres.example.internal
    port: "5432"
    dbname: basyx_registry
    user: basyx_registry
    password: change-me
    sslmode: require
    searchPath: registry_schema
```

Service-specific database overrides are runtime connections only. The built-in `configurationService` migrates the global database connection of the release. If a service points to a different external database, that database must already be initialized by another BaSyx release, by a separate Configuration Service run, or by an operational migration process.

For the Catena-X example, use the same overlay pattern:

```bash
helm upgrade --install basyx charts/basyx \
  -n basyx-catena-x \
  --create-namespace \
  -f values/values.catena-x.example.yaml \
  -f values/values.external-db.example.yaml
```

When global `database.type: external` is used, the chart does not render a CloudNativePG `Cluster`. The configured external database user must be allowed to create and migrate the BaSyx schema. The `configurationService` still runs by default and initializes or migrates the schema in the existing database. `configurationService.waitForDatabase.enabled: false` only disables the Configuration Service wait initContainer.

#### PostgreSQL connection pool budget

Every BaSyx Go pod owns an independent `database/sql` connection pool. Horizontal scaling therefore multiplies the possible database connections; replicas do not share a pool. The chart uses these common per-pod defaults:

```yaml
environment:
  common:
    POSTGRES_MAXOPENCONNECTIONS: 50
    POSTGRES_MAXIDLECONNECTIONS: 25
    POSTGRES_CONNMAXLIFETIMEMINUTES: 5
    POSTGRES_CONNMAXIDLETIMEMINUTES: 0
```

Budget connections before increasing a service's `replicaCount` or
`autoscaling.maxReplicas`. Use `replicaCount` as the maximum when autoscaling is
disabled and `autoscaling.maxReplicas` when it is enabled. For all pods that
connect to the same PostgreSQL primary, keep:

```text
sum(BaSyx maximum replicas × POSTGRES_MAXOPENCONNECTIONS)
+ Keycloak and other application pools
+ temporary rolling-update pods
+ migration jobs
+ operational connections
< PostgreSQL max_connections
```

Calculate this separately for each PostgreSQL primary. Leave capacity for CloudNativePG management, monitoring, migrations, administrators, failover, and the maximum pod overlap allowed during rolling updates. Keycloak's database pool defaults to 100 connections per pod; when Keycloak shares the database, set an explicit limit under `keycloak.environment.KC_DB_POOL_MAX_SIZE` and include it in the calculation. For example:

```yaml
keycloak:
  environment:
    KC_DB_POOL_MAX_SIZE: 20
```

Six BaSyx backend pods at the default maximum can request up to 300 connections before Keycloak or reserves are included. If PostgreSQL is configured for 300 connections, the per-pod pools must be reduced because no reserve remains. Set `postgresql.parameters.max_connections` only after checking database memory consumption and workload behavior; raising it is not a substitute for connection budgeting or a pooler.

`POSTGRES_MAXIDLECONNECTIONS` must not exceed the open limit. With the BaSyx Go pool configuration tracked in [basyx-go-components#535](https://github.com/eclipse-basyx/basyx-go-components/issues/535) and implemented by [PR #537](https://github.com/eclipse-basyx/basyx-go-components/pull/537), zero for max open, max idle, or maximum lifetime selects the application default of 50, 25, or 5 minutes respectively. When the explicit open limit is below 25 and idle is zero, the effective idle limit is capped to the open limit. Zero for `POSTGRES_CONNMAXIDLETIMEMINUTES` has different semantics: it disables recycling based on idle time. These settings and validation rules require BaSyx Go 1.0.5 or later.

#### Optional CloudNativePG read-write Pooler

For a managed CloudNativePG database, the chart can place a PgBouncer access
layer between BaSyx runtime pods and the PostgreSQL primary:

```yaml
database:
  pooler:
    enabled: true
    instances: 2
    poolMode: transaction
    maxClientConn: 1000
    defaultPoolSize: 25
    preparedStatements:
      enabled: true
      maxPreparedStatements: 100
    parameters:
      reserve_pool_size: "5"
    resources:
      requests:
        cpu: 250m
        memory: 256Mi
    nodeSelector: {}
    affinity: {}
    tolerations: []
    topologySpreadConstraints: []
```

The Pooler is disabled by default and is rendered only for a managed database.
When enabled, BaSyx runtime services using the global database connect to
`<database.clusterName>-rw-pooler`. They reuse the user, password, database and
port from the CloudNativePG application Secret. Service-specific database
overrides are not redirected. For long cluster names, the chart truncates the
cluster-name portion of the Pooler service name to keep the generated name
within 63 characters and distinct from the CloudNativePG Cluster name.

The Configuration Service wait container and migration container always use
the direct CloudNativePG read-write service from the application Secret.
Migrations use session-level advisory locks and must not run through a
transaction Pooler. Keycloak also continues to use the direct JDBC URI.

`maxClientConn` is the maximum number of client connections accepted by each
PgBouncer pod. `defaultPoolSize` is the default number of PostgreSQL server
connections maintained by each PgBouncer pod for each user/database pair. A
useful starting budget for the primary is:

```text
Pooler instances × (defaultPoolSize + reserve_pool_size)
+ direct Keycloak connections
+ migration, monitoring, administration and failover reserve
< PostgreSQL max_connections
```

Adjust the formula when multiple user/database pairs use the Pooler or when
additional PgBouncer limits are configured. The BaSyx per-pod
`POSTGRES_MAXOPENCONNECTIONS` values still bound client connections into
PgBouncer. They may collectively exceed the PgBouncer server pool because
PgBouncer queues work, but they must remain below the aggregate client capacity
and within acceptable queueing latency:

```text
sum(BaSyx maximum replicas × POSTGRES_MAXOPENCONNECTIONS)
< Pooler instances × maxClientConn
```

This is an absolute aggregate ceiling, not a production target. Client
connections are persistent and can be distributed unevenly across Pooler pods.
For deployments that must tolerate one Pooler restart or failure, budget
against `(Pooler instances - 1) × maxClientConn` and leave additional headroom
for distribution skew. A single Pooler instance has no client-capacity
redundancy.

A Pooler controls connection concurrency; it does not add write capacity to the
single PostgreSQL primary. If latency rises while PgBouncer clients wait for
server connections, first inspect query time, lock contention, storage latency
and primary CPU before increasing `defaultPoolSize`.

Transaction pooling requires PgBouncer prepared-statement tracking for clients
that use protocol-level prepared statements. The chart enables
`max_prepared_statements` with a value of `100` by default when the Pooler is
enabled. Set `preparedStatements.enabled: false` only for a verified workload
that does not use them. Additional values under `parameters` must be strings
and must be supported by the PgBouncer version bundled with the installed
CloudNativePG operator. The first-class connection limits and prepared
statement settings take precedence over duplicate parameter keys.

Before production rollout, verify the exact CloudNativePG and PgBouncer
versions, render the `Pooler` resource, and run the BaSyx integration and load
tests through the Pooler. Include bulk endpoints, large-object operations,
rolling updates, primary switchovers and connection saturation. Watch
`cnpg_pgbouncer_*` metrics together with the BaSyx PostgreSQL pool metrics to
distinguish application-pool waits from PgBouncer queueing and PostgreSQL
execution time.

#### PostgreSQL reader routing and read-only Pooler

BaSyx Go 1.0.7 can route eligible reads through a separate PostgreSQL
connection. Chart 3.9.0 exposes this as `database.reader` and keeps it disabled
by default. Without reader configuration, no `POSTGRES_READER_*` variables are
rendered and every service continues to reuse its writer pool.

For a managed CloudNativePG database, enabling the reader routes reads to the
native `<database.clusterName>-ro` Service. When using this native endpoint,
the cluster must have at least two instances:

```yaml
database:
  instances: 3
  reader:
    enabled: true
    maxOpenConnections: 50
    maxIdleConnections: 25
    connMaxLifetimeMinutes: 5
    connMaxIdleTimeMinutes: 0
```

The optional read-only Pooler uses the same PgBouncer, resource and scheduling
settings as the read-write Pooler:

```yaml
database:
  instances: 3
  reader:
    enabled: true
    pooler:
      enabled: true
      instances: 2
      poolMode: transaction
      maxClientConn: 1000
      defaultPoolSize: 25
      preparedStatements:
        enabled: true
        maxPreparedStatements: 100
```

This creates a CloudNativePG `Pooler` of type `ro` named
`<database.clusterName>-ro-pooler` and uses its Service as the reader host.
Writer traffic remains on the direct read-write Service or the separately
configured `database.pooler`.

For an external PostgreSQL deployment, reference a complete reader Secret:

```yaml
database:
  type: external
  existingSecret: basyx-postgres-writer
  reader:
    enabled: true
    existingSecret: basyx-postgres-reader
```

The reader Secret must contain `host`, `port`, `dbname`, `user` and `password`.
It can also contain the optional PostgreSQL keys accepted by the writer Secret.
Alternatively, configure only a separate endpoint and reuse the effective
writer Secret for omitted fields:

```yaml
database:
  type: external
  existingSecret: basyx-postgres-writer
  reader:
    enabled: true
    host: postgres-reader.example.internal
    sslmode: verify-full
```

Inline reader connection values are stored in a generated Secret. Prefer
existing Secrets, TLS with server verification and a least-privilege read-only
user in production. For endpoints that do not enforce read-only transactions,
consider `options: "-c default_transaction_read_only=on"` as an additional
safeguard after verifying provider compatibility. A managed writer with one
instance can use an explicit external reader `host` or `existingSecret`.
Setting only `reader.enabled: true` for an external database deliberately
reuses the complete writer endpoint; it is compatible with the reader routing
feature but does not add database capacity.

Each charted BaSyx Go HTTP service supports a complete local reader replacement
at `<component>.database.reader`: AAS and Submodel Registry, Discovery Service,
Digital Twin Registry, AAS and Submodel Repository, Concept Description
Repository, AAS Environment, Company Lookup Service and DPP API. A reader-only
local override retains the global writer. A service-local writer override
without a local reader disables global reader inheritance so that the service
cannot accidentally query another database. The Configuration Service and
Keycloak remain writer-only. BaSyx Go also supports reader routing in the AASX
File Server, but that service is not currently deployed by this chart.

Reader results are eventually consistent. Replication lag can briefly expose
the preceding state after writes, deletions and authorization-relevant
attribute changes. Mutation, transaction, guard and read-after-write work
continues to use the writer. Deployments requiring immediate revocation or
read-after-write consistency must leave the affected service on the writer or
use replication guarantees that meet their consistency window. Reader startup
fails if the configured endpoint is unavailable; requests are not silently
routed back to the writer.

Budget the four reader pool values independently for every BaSyx pod and
destination standby. Aggregate BaSyx clients must fit the capacity of the
surviving read-only Pooler pods. PostgreSQL server-connection budgeting must
include every active read-only Pooler pod, every user/database pool, and
distribution or failover across the standbys. Monitor replication lag together
with BaSyx `db.client.connections.*` and CloudNativePG `cnpg_pgbouncer_*`
metrics before increasing limits. Start from
[`values/values.read-replica.example.yaml`](values/values.read-replica.example.yaml).

#### Database and Pooler PodMonitors

The chart can create Prometheus Operator `PodMonitor` resources for the managed
CloudNativePG instances, the read-write Pooler and the read-only Pooler. All are
disabled by default, and the chart does not install Prometheus Operator or the
`monitoring.coreos.com` CRDs.

```yaml
database:
  monitoring:
    enabled: true
    # Add labels required by the Prometheus podMonitorSelector.
    labels:
      release: kube-prometheus-stack
    annotations: {}
    interval: 30s
    scrapeTimeout: 10s
    # Empty selects pods in the Helm release namespace.
    namespaceSelector: {}
    relabelings: []
    metricRelabelings:
      - sourceLabels:
          - __name__
        regex: go_.*
        action: drop
  pooler:
    enabled: true
    monitoring:
      enabled: true
      labels:
        release: kube-prometheus-stack
      annotations: {}
      interval: 30s
      scrapeTimeout: 10s
      namespaceSelector: {}
      relabelings: []
      metricRelabelings: []
  reader:
    enabled: true
    pooler:
      enabled: true
      monitoring:
        enabled: true
        labels:
          release: kube-prometheus-stack
        annotations: {}
        interval: 30s
        scrapeTimeout: 10s
        namespaceSelector: {}
        relabelings: []
        metricRelabelings: []
```

PostgreSQL and Pooler monitoring can be enabled independently. The PostgreSQL
monitor is rendered only for a managed database. Each Pooler monitor is
rendered only when its corresponding managed Pooler is enabled. None of these
monitors is rendered for `database.type: external`; monitoring an external
database remains the responsibility of that database's platform.

The chart selects PostgreSQL pods through `cnpg.io/cluster` and Pooler pods
through `cnpg.io/poolerName`. Both exporters are scraped through the named
`metrics` port at `/metrics`. An empty `namespaceSelector` keeps target
discovery in the PodMonitor's namespace. If `matchNames` or `any` is configured,
make sure it cannot select an unrelated CloudNativePG resource with the same
name in another namespace.

Prometheus must be configured to discover `PodMonitor` resources in the Helm
release namespace and to match the configured metadata `labels`. `annotations`
are applied to the `PodMonitor` itself. `relabelings` modify discovered targets,
while `metricRelabelings` modify or discard samples before ingestion. Review
metric relabeling rules carefully because they can silently remove metrics.
Prometheus Operator rejects a `scrapeTimeout` greater than the `interval`.

Useful starting points for dashboards and alerts include:

| Area | Metrics |
| --- | --- |
| PostgreSQL availability | `cnpg_collector_up`, `cnpg_collector_last_collection_error` |
| PostgreSQL connection pressure | `cnpg_backends_total`, `cnpg_backends_waiting_total`, `cnpg_backends_max_tx_duration_seconds` |
| WAL and archiving | `cnpg_collector_pg_wal`, `cnpg_collector_pg_wal_archive_status`, `cnpg_collector_wal_bytes`, `cnpg_collector_wal_write_time`, `cnpg_collector_wal_sync_time` |
| Replication | `cnpg_pg_replication_lag`, `cnpg_pg_replication_is_wal_receiver_up`, `cnpg_pg_replication_streaming_replicas`, `cnpg_collector_sync_replicas` |
| Database size | `cnpg_pg_database_size_bytes` |
| Pooler pressure | `cnpg_pgbouncer_pools_cl_active`, `cnpg_pgbouncer_pools_cl_waiting`, `cnpg_pgbouncer_pools_maxwait` |
| Pooler server use | `cnpg_pgbouncer_pools_sv_active`, `cnpg_pgbouncer_pools_sv_idle` |
| Pooler throughput and waits | `cnpg_pgbouncer_stats_total_query_count`, `cnpg_pgbouncer_stats_total_xact_count`, `cnpg_pgbouncer_stats_total_wait_time` |

Some PostgreSQL query metrics depend on the default monitoring queries shipped
with the installed CloudNativePG version. For storage capacity and latency,
combine these database metrics with Kubernetes PVC and node/storage metrics
such as `kubelet_volume_stats_available_bytes`; those are not emitted by the
CloudNativePG PodMonitor.

### BaSyx Configuration Service

BaSyx Go requires the database schema to be prepared before DB-backed services start. The chart enables `configurationService` by default for this. It renders a Kubernetes `Job` using `eclipsebasyx/basyxconfigurationservice-go` and the same PostgreSQL Secret as the runtime services.

The Configuration Service image is versioned independently from the BaSyx runtime service images. Set `configurationService.image.tag` or, preferably for reproducible deployments, `configurationService.image.digest` explicitly when a schema migration image changes.

The default job runs as a Helm hook:

```yaml
configurationService:
  enabled: true
  image:
    tag: "1.0.2"
  waitForDatabase:
    enabled: true
  hook:
    enabled: true
    events:
      - post-install
      - pre-upgrade
```

`pre-upgrade` runs schema migrations before updated runtime pods are rolled out. `post-install` is used for fresh installs because the PostgreSQL database must exist before the job can connect.

When the chart is deployed by Argo CD, enable the optional Argo CD sync annotations. Argo CD uses `helm template` and maps Helm hooks into its own sync phases, so the chart can explicitly run the Configuration Service as a `Sync` hook in wave `10` and the runtime Deployments in wave `20`. This lets Argo CD recreate prerequisites such as the ServiceAccount, database resources, and generated PostgreSQL Secret before starting the schema job, while still keeping runtime pods behind the migration. These annotations are disabled by default and are not needed for plain Helm installations.

```yaml
argocd:
  enabled: true
  runtimeSyncWave: "20"

configurationService:
  hook:
    argocd:
      enabled: true
      hook: Sync
      syncWave: "10"
      deletePolicy:
        - BeforeHookCreation
```

On fresh installs, PostgreSQL may need some time before it accepts connections. The chart therefore adds a `wait-for-database` init container that polls PostgreSQL with `pg_isready` before starting the Configuration Service. This avoids slow Kubernetes Job backoff loops when the database is simply not ready yet.

After deployment, verify the job and logs with:

```bash
kubectl -n basyx-custom get job basyx-configuration
kubectl -n basyx-custom logs job/basyx-configuration
```

The successful database state is stored in the `basyxsystem` table with `state=clean`.

### Keycloak

Keycloak is disabled in the unsecured example and enabled in `values/values.secured.example.yaml`. When enabling it, configure at least admin and client credentials:

```yaml
keycloak:
  enabled: true
  realm: basyx
  secrets:
    admin:
      username: admin
      password: change-me
    client:
      name: basyx-ui
      clientPassword: change-me
```

The chart can also create roles, clients, protocol mappers and users through `keycloak.initialization.*`.
The default chart values initialize a generic admin user named `basyx.admin` with the password `changeit`.
Override `keycloak.initialization.users` and `keycloak.secrets.*` before using Keycloak in any shared or production environment.

At installation time, the chart provides `keycloak.initialization.users` to the
initialization Job as the `users.json` entry in the Secret selected by
`keycloak.secrets.name`. Existing values files do not require any changes.

To add realm clients, roles or users without re-declaring the chart defaults,
use `keycloak.initialization.extraClients`, `keycloak.initialization.extraRoles`
and `keycloak.initialization.extraUsers`. Helm replaces lists instead of merging
them, so overriding `keycloak.initialization.clients` would require copying the
default `basyx-ui` and `discovery-service` definitions verbatim (and likewise for
`roles` and `users`). The `extra*` values each default to `[]` and are appended
to the corresponding default list, so existing releases render unchanged:

```yaml
keycloak:
  initialization:
    extraClients:
      - clientId: my-service
        serviceAccountsEnabled: true
        secret: "..."
    extraRoles:
      - operator
    extraUsers:
      - username: extra.user
        enabled: true
```

An externally managed Keycloak or compatible OIDC provider can be used without
deploying Keycloak from this chart. Set `keycloak.enabled: false` and provide the
complete issuer URL, including the realm or tenant path:

```yaml
keycloak:
  enabled: false
  issuer: https://login.example.org/realms/basyx
  webUiClientId: basyx-ui

environment:
  common:
    OIDC_AUDIENCE: basyx-api
```

`keycloak.issuer` selects the issuer used by the Web UI login, the legacy backend
`OIDC_ISSUER` environment value and the default single-provider trust list. When
it is empty, the chart keeps the existing behavior and derives the issuer from
`host`, `paths.keycloak` and `keycloak.realm`. Backend token validation itself is
driven by the mounted OIDC trust list. Use `oidc.providers` when the BaSyx services
must accept tokens from more than one issuer.

`keycloak.webUiClientId` optionally overrides the public client ID configured for
the Web UI. When omitted or empty, it uses `keycloak.secrets.client.name`, which
defaults to `basyx-ui`. Existing deployments that customize the legacy client name
therefore continue to use it without adding a new value. An explicitly set
`keycloak.webUiClientId` takes precedence, including an explicit `basyx-ui` value.
The resolved ID is also used by the default chart-managed Keycloak client and as
the default trust list's audience fallback when `environment.common.OIDC_AUDIENCE`
is empty. An explicit audience or custom trust list keeps its configured value.

The external provider must supply this client, the configured API audience and all
token claims referenced by the ABAC rules. If a provider uses a private CA, add
that CA through `internal.CACertificates.trustStore`.

| Value | Description |
| --- | --- |
| `keycloak.enabled` | Deploys and initializes the chart-managed Keycloak instance when `true`. |
| `keycloak.issuer` | Optional complete issuer URL for an external OIDC provider. An empty value uses the chart-derived Keycloak issuer. |
| `keycloak.realm` | Realm used by the chart-managed Keycloak instance and by the derived issuer URL. |
| `keycloak.webUiClientId` | Optional OAuth2 client ID override. Empty (the default) uses `keycloak.secrets.client.name`. |
| `keycloak.secrets.client.name` | Legacy client name and fallback for the UI client ID; defaults to `basyx-ui`. |
| `environment.common.OIDC_AUDIENCE` | Audience expected by BaSyx backend services and included in the default ABAC trust list. |
| `oidc.providers` | Structured list of OIDC providers trusted by all secured BaSyx backend services. An empty list uses the default single-provider trust list. |
| `<service>.oidc.providers` | Replaces the global provider list for one backend service. |
| `keycloak.initialization.mcp.*` | Experimental. Realm settings for MCP clients, applied while the AAS Environment serves MCP with ABAC; see [AAS Environment MCP Endpoint](#aas-environment-mcp-endpoint). |

#### Multiple OIDC issuers

BaSyx Go always reads its accepted OIDC providers from the mounted
`trustlist.json`. The chart offers two equivalent ways to generate that file:

1. `oidc.providers` provides a structured YAML interface with Helm schema
   validation.
2. `abac.trustList` accepts the complete trust list as raw JSON and preserves
   compatibility with existing or advanced configurations.

Use one method per configuration scope. Both methods support multiple issuers.

##### Structured provider configuration

Define `oidc.providers` once for all secured backend services:

```yaml
abac:
  enabled: true

oidc:
  providers:
    - issuer: https://identity-a.example.org/realms/basyx
      audience: basyx-api
      scopes:
        - email
        - profile
    - issuer: https://identity-b.example.org/realms/basyx
      audience: basyx-api
      scopes:
        - email
        - profile
```

Each service receives the global list unless it defines its own list. A
service-local list replaces, rather than extends, the global list:

```yaml
aasEnvironment:
  oidc:
    providers:
      - issuer: https://identity-a.example.org/realms/basyx
        audience: basyx-api

submodelRepository:
  oidc:
    providers:
      - issuer: https://identity-b.example.org/realms/basyx
        audience: submodel-repository
      - issuer: https://identity-c.example.org/realms/basyx
        audience: submodel-repository
```

##### Raw trust list configuration

The equivalent global configuration can be supplied directly as the JSON
content of `trustlist.json`:

```yaml
abac:
  enabled: true
  trustList: |-
    [
      {
        "issuer": "https://identity-a.example.org/realms/basyx",
        "audience": "basyx-api",
        "scopes": ["email", "profile"]
      },
      {
        "issuer": "https://identity-b.example.org/realms/basyx",
        "audience": "basyx-api",
        "scopes": ["email", "profile"]
      }
    ]
```

Override the raw trust list for an individual service under that service's
`abac` block:

```yaml
aasEnvironment:
  abac:
    trustList: |-
      [
        {
          "issuer": "https://identity-a.example.org/realms/basyx",
          "audience": "basyx-api"
        },
        {
          "issuer": "https://identity-b.example.org/realms/basyx",
          "audience": "basyx-api"
        }
      ]
```

Supported provider properties are `issuer`, `audience`, `scopes`, `discoveryUrl`,
`scopeClaims` and `claimMappings`. Issuer matching is exact. Omitting `audience`
disables audience validation and is not recommended for production deployments.
The Web UI still uses the single issuer configured through `keycloak.issuer` or
its explicit infrastructure configuration; the provider list controls which
tokens the backend services accept.

If more than one method is configured, the chart uses the following precedence:

1. `<service>.abac.trustList`
2. Legacy `abac.services.<service>.trustList`
3. `<service>.oidc.providers`
4. Non-empty global `oidc.providers`
5. Global `abac.trustList`
6. The generated single-provider default based on the effective Keycloak issuer

The first configured entry in this list supplies the complete trust list; lists
from different levels are not merged.

### BaSyx Services

Each backend service has a similar values structure:

```yaml
aasRepository:
  enabled: true
  replicaCount: 1
  image:
    repository: eclipsebasyx/aasrepository-go
    tag: "1.1.6"
    pullPolicy: IfNotPresent
  service:
    type: ClusterIP
    port: "8080"
  ingress:
    enabled: true
```

Supported service blocks:

- `aasDiscovery`
- `aasRegistry`
- `aasRepository`
- `aasEnvironment`
- `dppApi`
- `submodelRegistry`
- `submodelRepository`
- `cdRepository`
- `companyLookup`
- `digitalTwinRegistry`

Most service blocks support `enabled`, `replicaCount`, `autoscaling`, `image.*`, `imagePullSecrets`, `service.*`, `ingress.*`, `resources`, `nodeSelector`, `tolerations`, `affinity`, `topologySpreadConstraints`, `podAnnotations`, `podLabels`, `podSecurityContext`, `securityContext`, `volumes`, `volumeMounts` and optional service-local `server`, `history`, `eventing`, `general`, `abac` and `rebac` overrides.

Use topology spread constraints to distribute replicas across nodes or zones. A
dedicated pod label keeps the selector independent of the Helm release name:

```yaml
submodelRepository:
  replicaCount: 3
  podLabels:
    basyx.eclipse.org/topology-group: submodel-repository
  topologySpreadConstraints:
    - maxSkew: 1
      topologyKey: kubernetes.io/hostname
      whenUnsatisfiable: ScheduleAnyway
      labelSelector:
        matchLabels:
          basyx.eclipse.org/topology-group: submodel-repository
      matchLabelKeys:
        - pod-template-hash
```

The selector must match the labels of the service's own pods. Use
`DoNotSchedule` only after verifying that enough eligible topology domains and
capacity are available, otherwise replicas can remain pending. `matchLabelKeys`
requires Kubernetes 1.27 or later, and `minDomains` can require feature-gate
support before Kubernetes 1.30.

`aasEnvironment` uses the `eclipsebasyx/aasenvironment-go` image and defaults to service port `8082`. It can be deployed as a single BaSyx Go API endpoint backed by the chart's PostgreSQL database and Configuration Service. It enables AAS Registry, Submodel Registry and Discovery integration by default:

```yaml
aasEnvironment:
  enabled: true
  environment:
    GENERAL_AASREGISTRYINTEGRATION: true
    GENERAL_SUBMODELREGISTRYINTEGRATION: true
    GENERAL_DISCOVERYINTEGRATION: true
```

To import preconfigured AAS files, mount the files into the pod and point BaSyx Go to the mount path:

```yaml
aasEnvironment:
  enabled: true
  general:
    aasPreconfigPaths:
      - /app/preconfiguration
  volumeMounts:
    - name: aas-preconfiguration
      mountPath: /app/preconfiguration
      readOnly: true
  volumes:
    - name: aas-preconfiguration
      configMap:
        name: aas-preconfiguration
```

`dppApi` uses the `eclipsebasyx/dppapi-go` image and defaults to service port `8080`. It stores DPP data in the shared BaSyx database and defaults to audit history settings matching the BaSyx DPP API Docker Compose example:

```yaml
dppApi:
  enabled: true
  history:
    mode: audit
    auditIdentityMode: extended
```

For a DPP-oriented setup similar to the BaSyx DPP API Docker Compose example, enable DPP API together with AAS Environment and Web UI:

```yaml
dppApi:
  enabled: true

aasEnvironment:
  enabled: true

aasWebGui:
  enabled: true
  infrastructureConfig:
    infrastructures:
      default: dpp
      dpp:
        name: "DPP Shared AAS Environment"
        components:
          aasDiscovery:
            baseUrl: "https://{{ .Values.host }}{{ .Values.paths.aasEnvironment }}/lookup/shells"
          aasRegistry:
            baseUrl: "https://{{ .Values.host }}{{ .Values.paths.aasEnvironment }}/shell-descriptors"
            hasDiscoveryIntegration: true
          submodelRegistry:
            baseUrl: "https://{{ .Values.host }}{{ .Values.paths.aasEnvironment }}/submodel-descriptors"
          aasRepository:
            baseUrl: "https://{{ .Values.host }}{{ .Values.paths.aasEnvironment }}/shells"
            hasRegistryIntegration: true
          submodelRepository:
            baseUrl: "https://{{ .Values.host }}{{ .Values.paths.aasEnvironment }}/submodels"
            hasRegistryIntegration: true
          conceptDescriptionRepository:
            baseUrl: "https://{{ .Values.host }}{{ .Values.paths.aasEnvironment }}/concept-descriptions"
        security:
          type: None
          config: null
```

#### Horizontal Pod Autoscaling

Every BaSyx Go backend listed above can use an `autoscaling/v2`
`HorizontalPodAutoscaler`. Autoscaling is disabled by default. When it is
enabled, the chart omits `spec.replicas` from the Deployment so that Helm does
not reset the replica count managed by the HPA.

The HPA uses the Kubernetes resource metrics API. Install and verify a metrics
pipeline such as Metrics Server before enabling it:

```bash
kubectl get --raw /apis/metrics.k8s.io/v1beta1/nodes
kubectl top pods
```

CPU utilization requires a CPU request. Enabling a service HPA without
`resources.requests.cpu` fails chart validation. A memory request is also
required when `targetMemoryUtilizationPercentage` is configured.

```yaml
digitalTwinRegistry:
  enabled: true
  resources:
    requests:
      cpu: 500m
      memory: 512Mi
    limits:
      memory: 2Gi
  autoscaling:
    enabled: true
    minReplicas: 2
    maxReplicas: 6
    targetCPUUtilizationPercentage: 70
    targetMemoryUtilizationPercentage: 75
    behavior:
      scaleUp:
        stabilizationWindowSeconds: 0
        selectPolicy: Max
        policies:
          - type: Percent
            value: 100
            periodSeconds: 60
      scaleDown:
        stabilizationWindowSeconds: 300
```

`behavior.scaleUp` and `behavior.scaleDown` accept Kubernetes HPA
`stabilizationWindowSeconds`, `selectPolicy`, and `policies`. Leave `behavior`
empty to use Kubernetes defaults. The static `replicaCount` remains the
Deployment replica count only while autoscaling is disabled.

Set `maxReplicas` from a measured service and database budget, not only from
available Kubernetes CPU. For a service that connects directly to PostgreSQL,
keep:

```text
(maxReplicas + rollout surge pods) × POSTGRES_MAXOPENCONNECTIONS
<= that service's writer connection budget
```

The shared Deployments use Kubernetes' default rolling-update strategy, which
can create `ceil(maxReplicas × 25%)` surge pods. Include that overlap unless a
post-renderer or another deployment policy sets a different `maxSurge`. This is
the service-specific part of the complete PostgreSQL budget described above.
Calculate the same limit independently for `POSTGRES_READER_MAXOPENCONNECTIONS`
when reader routing is enabled. When PgBouncer is used, the HPA maximum must
also fit the surviving Pooler client capacity with headroom for connection
distribution, and the Pooler server pools must stay within the PostgreSQL
backend budget. PgBouncer queues connections but does not add write capacity to
the primary.

Do not use HPA to react to PostgreSQL latency or an exhausted connection pool:
adding application pods during a database incident can increase pressure.
Load-test scale-up, scale-down, rolling updates, standby loss, and the maximum
replica count before production rollout. Start from
[`values/values.autoscaling.example.yaml`](values/values.autoscaling.example.yaml).

### BaSyx Runtime Configuration

BaSyx Go runtime options can be configured globally and overridden per backend service. Global values are rendered into the shared `<fullname>-common-config` Secret, for example `basyx-common-config` when installing the chart as release `basyx`, and are loaded by all backend services. Service-local values are rendered as explicit container environment variables and therefore override the global defaults.

This applies to:

- `aasDiscovery`
- `aasRegistry`
- `aasRepository`
- `aasEnvironment`
- `dppApi`
- `submodelRegistry`
- `submodelRepository`
- `cdRepository`
- `companyLookup`
- `digitalTwinRegistry`

#### Logging, Request Correlation And Telemetry

Structured logging and tracing require BaSyx Go `1.0.4` or newer. PostgreSQL
pool metrics require BaSyx Go `1.0.6` or newer.

Logging is configured for every BaSyx Go backend and the Configuration Service:

```yaml
logging:
  format: json
  level: info
```

BaSyx writes logs to standard error. The chart does not install a log agent or
send logs directly to Loki. Collect container logs through the cluster logging
pipeline.

HTTP services automatically return `X-Request-ID` and `X-Correlation-ID` and
emit one structured access record for each request. No chart value is required
for request correlation, and these IDs must not be treated as authenticated
identity data.

Tracing and metrics are independently disabled by default. To send both signals
to an existing OpenTelemetry Collector:

```yaml
telemetry:
  tracesExporter: otlp
  metricsExporter: otlp
  endpoint: http://opentelemetry-collector.observability.svc.cluster.local:4318
  protocol: http/protobuf
  metricsExportInterval: "60000"
  metricsExportTimeout: "30000"
  existingSecret: ""
  resourceAttributes: deployment.environment.name=production
  tracesSampler: parentbased_traceidratio
  tracesSamplerArg: "0.1"
  propagators:
    - tracecontext
    - baggage
```

`metricsExportInterval` and `metricsExportTimeout` are optional positive
millisecond values. Leave them empty to use the OpenTelemetry SDK defaults.
The shared endpoint and protocol apply to traces and metrics. Advanced standard
settings, including signal-specific endpoints, headers, compression and
timeouts, can be supplied through `environment.common`,
`telemetry.existingSecret`, or a service's `environment` map.

BaSyx Go exports the following PostgreSQL writer-pool metrics without executing
additional database queries:

| Metric | Meaning |
| --- | --- |
| `db.client.connection.max` | Configured maximum open connections |
| `db.client.connection.count` with `state=used` or `state=idle` | Current pool use |
| `basyx.db.client.connection.waits` | Cumulative waits for a connection |
| `basyx.db.client.connection.wait_time` | Cumulative wait duration in seconds |
| `basyx.db.client.connection.closed` with a bounded `reason` | Cumulative closures caused by pool limits |

Use rates for cumulative counters. A rising wait rate while used connections
approach the maximum points to the BaSyx application pool. When the optional
CloudNativePG Pooler is enabled, compare these metrics with
`cnpg_pgbouncer_*` metrics to distinguish waits inside the application from
PgBouncer queueing.

The Configuration Service has no HTTP server and remains logging-only.

Do not put OTLP authorization headers into a values file. Create a Kubernetes
Secret containing the standard environment variable and reference it instead:

```bash
kubectl -n basyx create secret generic basyx-otel-credentials \
  --from-literal=OTEL_EXPORTER_OTLP_HEADERS='Authorization=Bearer%20<token>'
```

```yaml
telemetry:
  existingSecret: basyx-otel-credentials
```

Existing Secret changes do not alter the Deployment template automatically.
Restart the BaSyx backend pods after rotating telemetry credentials.

The example overlay can be combined with another values file:

```bash
helm upgrade --install basyx charts/basyx \
  -n basyx \
  -f values/values.minimal.yaml \
  -f values/values.observability.example.yaml
```

This overlay connects BaSyx services to an existing Collector. The chart
intentionally does not deploy Grafana, Loki, Tempo, Jaeger, Alloy, or the
Collector because their authentication, storage, retention, tenancy, and
resource requirements are cluster-specific.

Global runtime defaults:

```yaml
general:
  trustProxyHeaders: false
  trustedProxyCIDRs: []
  bulkBatchLimit: 1000
  aasPreconfigPaths: []

server:
  readHeaderTimeoutSeconds: 15
  readTimeoutSeconds: 300
  writeTimeoutSeconds: 300
  idleTimeoutSeconds: 60
  shutdownTimeoutSeconds: 10
  pagination:
    defaultLimit: 100
    maxLimit: 1000

history:
  mode: "off"
  immutability: "none"
  auditIdentityMode: "none"
  evidence:
    enabled: false
    provider: "none"

eventing:
  enabled: false
  topicPrefix: basyx

abac:
  policyFileImport: ""
  policyScope: ""
  managementApi:
    enabled: false
```

Service-local override example:

```yaml
history:
  mode: "off"

aasRepository:
  server:
    readTimeoutSeconds: 600
    writeTimeoutSeconds: 600
    shutdownTimeoutSeconds: 30
  history:
    mode: audit
    immutability: postgres_guarded
    auditIdentityMode: extended
    evidence:
      enabled: true
      provider: s3
      bucket: basyx-history-evidence
      endpoint: http://minio:9000
      pathStyle: true
  eventing:
    topicPrefix: aas-repository-events
  general:
    bulkBatchLimit: 500
    aasPreconfigPaths:
      - /aas/preconfigured
  abac:
    policyFileImport: if_missing
    policyScope: aas-repository
    managementApi:
      enabled: true
```

History settings can be overridden independently for each backend service. Use the
global `history` block as the default for all services, then add a service-local
`history` block where a component needs different history or audit behavior:

```yaml
history:
  mode: "off"

aasRepository:
  history:
    mode: api
    fullSnapshotInterval: 1

submodelRepository:
  history:
    mode: audit
    immutability: postgres_guarded
    auditIdentityMode: extended
```

In this example, history stays disabled globally, the AAS Repository records API
history, and the Submodel Repository uses audit-oriented history settings. The
same pattern can be used for `aasDiscovery`, `aasRegistry`, `aasEnvironment`,
`dppApi`, `submodelRegistry`, `cdRepository`, `companyLookup` and `digitalTwinRegistry`.

If you need a parameter that is not modeled as a structured value yet, use the raw environment maps:

```yaml
environment:
  common:
    BASYX_HISTORY_MODE: api

aasRepository:
  environment:
    BASYX_HISTORY_MODE: audit
```

Raw environment maps are the escape hatch and take precedence over structured values. In the example above, `aasRepository.environment.BASYX_HISTORY_MODE` wins over `aasRepository.history.mode`.

#### General Runtime Values

| Value | Rendered environment variable | Description |
| --- | --- | --- |
| `general.enableImplicitCasts` | `GENERAL_ENABLEIMPLICITCASTS` | Enables implicit value casts. |
| `general.enableDescriptorDebug` | `GENERAL_ENABLEDESCRIPTORDEBUG` | Enables descriptor debug behavior. |
| `general.discoveryIntegration` | `GENERAL_DISCOVERYINTEGRATION` | Enables AAS Discovery integration where supported. |
| `general.enableCustomMiddlewareHeaderInjection` | `GENERAL_ENABLECUSTOMMIDDLEWAREHEADERINJECTION` | Enables custom middleware header injection. |
| `general.supportsSingularSupplementalSemanticId` | `GENERAL_SUPPORTSSINGULARSUPPLEMENTALSEMANTICID` | Enables compatibility for singular supplemental semantic IDs. |
| `general.aasRegistryIntegration` | `GENERAL_AASREGISTRYINTEGRATION` | Enables AAS Registry synchronization. |
| `general.submodelRegistryIntegration` | `GENERAL_SUBMODELREGISTRYINTEGRATION` | Enables Submodel Registry synchronization. |
| `general.externalUrl` | `GENERAL_EXTERNALURL` | Public external URL used by registry synchronization. |
| `general.trustProxyHeaders` | `GENERAL_TRUSTPROXYHEADERS` | Trusts forwarded proxy headers. Only enable behind trusted reverse proxies. |
| `general.trustedProxyCIDRs` | `GENERAL_TRUSTEDPROXYCIDRS` | Comma-separated trusted proxy CIDR list. |
| `general.uploadMaxSizeBytes` | `GENERAL_UPLOADMAXSIZEBYTES` | Maximum compressed HTTP request size, including multipart overhead, in bytes. Must be greater than `0`. |
| `general.delegatedOperationResponseMaxSizeBytes` | `GENERAL_DELEGATEDOPERATIONRESPONSEMAXSIZEBYTES` | Maximum JSON response size in bytes from a delegated Submodel Operation in the Submodel Repository and AAS Environment. Defaults to `1048576`. Responses are buffered in memory. |
| `general.aasxMaxPartCount` | `GENERAL_AASXMAXPARTCOUNT` | Maximum number of non-directory entries in an AASX package. |
| `general.aasxMaxOPCMetadataSizeBytes` | `GENERAL_AASXMAXOPCMETADATASIZEBYTES` | Maximum combined expanded size of AASX OPC metadata. |
| `general.aasxMaxPartExpandedSizeBytes` | `GENERAL_AASXMAXPARTEXPANDEDSIZEBYTES` | Maximum expanded size of one AASX payload part. |
| `general.aasxMaxTotalExpandedSizeBytes` | `GENERAL_AASXMAXTOTALEXPANDEDSIZEBYTES` | Maximum combined expanded size of all AASX payload parts. |
| `general.aasxMaxThumbnailSizeBytes` | `GENERAL_AASXMAXTHUMBNAILSIZEBYTES` | Maximum expanded size of an AASX thumbnail. |
| `general.bulkBatchLimit` | `GENERAL_BULK_BATCH_LIMIT` | Maximum row count per generated bulk SQL statement. Must be greater than `0`. |
| `general.aasPreconfigPaths` | `GENERAL_AAS_PRECONFIG_PATHS` | Comma-separated paths for preconfigured AAS input. Mount matching files or directories with service-specific `volumes` and `volumeMounts`. |

`aasRepository` and `submodelRepository` already set registry integration related values in their service-local `environment` maps by default. Override these service-local values only when you intentionally want different registry synchronization behavior.

#### Operation Delegation Authentication

The Submodel Repository, the AAS Repository and the AAS Environment can invoke Submodel Operations that delegate to an external endpoint. `general.delegation` selects the `Authorization` header sent to that endpoint. Set it per service under `submodelRepository.general.delegation`, `aasRepository.general.delegation` or `aasEnvironment.general.delegation`; a global `general.delegation` fails rendering, because exchange mode needs the client secret file mounted into the service. These settings require BaSyx Go v1.1.8 or later.

| Value | Rendered environment variable | Description |
| --- | --- | --- |
| `general.delegation.authMode` | `GENERAL_DELEGATION_AUTHMODE` | `forward` passes the caller's `Authorization` header on, `exchange` sends a token obtained with OAuth 2.0 Token Exchange (RFC 8693), `none` sends no header. Empty keeps the service default, `forward`. |
| `general.delegation.tokenExchange.tokenEndpoint` | `GENERAL_DELEGATION_TOKENEXCHANGE_TOKENENDPOINT` | Token endpoint of the identity provider. Must be an `https` URL. |
| `general.delegation.tokenExchange.clientId` | `GENERAL_DELEGATION_TOKENEXCHANGE_CLIENTID` | Client ID the service uses at the token endpoint. |
| `general.delegation.tokenExchange.existingSecret` | `GENERAL_DELEGATION_TOKENEXCHANGE_CLIENTSECRETPATH` | Name of an existing Secret with the client secret. The chart mounts it read-only under `/run/secrets/basyx/delegation-token-exchange` and points the service at the file. |
| `general.delegation.tokenExchange.existingSecretKey` | | Key in `existingSecret` that holds the client secret. Defaults to `client-secret`. |
| `general.delegation.tokenExchange.clientSecretPath` | `GENERAL_DELEGATION_TOKENEXCHANGE_CLIENTSECRETPATH` | Path of a client secret file you mount yourself with `volumes` and `volumeMounts`. Cannot be combined with `existingSecret`. |
| `general.delegation.tokenExchange.targetAudience` | `GENERAL_DELEGATION_TOKENEXCHANGE_TARGETAUDIENCE` | Optional audience requested for the exchanged token. |
| `general.delegation.tokenExchange.scopes` | `GENERAL_DELEGATION_TOKENEXCHANGE_SCOPES` | Optional list of scopes, rendered comma-separated. An entry must not contain whitespace or a comma. Empty inherits the scopes of the caller's token. |

```bash
kubectl create secret generic basyx-token-exchange \
  --from-literal=client-secret='<client secret>'
```

```yaml
submodelRepository:
  general:
    delegation:
      authMode: exchange
      tokenExchange:
        tokenEndpoint: "https://idp.example.com/realms/basyx/protocol/openid-connect/token"
        clientId: basyx-submodel-repository
        existingSecret: basyx-token-exchange
        targetAudience: delegation-target
        scopes:
          - operation:invoke
```

Environment variables are rendered only for non-empty values. The service refuses to start when `tokenExchange` values are set without `authMode: exchange`, or when exchange mode lacks an `https` token endpoint, a `clientId` or a non-empty client secret. The chart does not accept an inline `clientSecret`, so the secret never appears in values or rendered manifests. The Secret is mounted without `subPath` and the service reads the file on every exchange, so a rotated Secret takes effect without a restart once the kubelet refreshes the mount.

#### Server Runtime Values

The `server` block controls BaSyx Go HTTP server timeouts and the page size limits of all paginated endpoints. All timeout values are configured in seconds and must be greater than `0`.

| Value | Rendered environment variable | Default | Description |
| --- | --- | --- | --- |
| `server.readHeaderTimeoutSeconds` | `SERVER_READ_HEADER_TIMEOUT_SECONDS` | `15` | Maximum time to read HTTP request headers. |
| `server.readTimeoutSeconds` | `SERVER_READ_TIMEOUT_SECONDS` | `300` | Maximum time to read a full HTTP request including the body. |
| `server.writeTimeoutSeconds` | `SERVER_WRITE_TIMEOUT_SECONDS` | `300` | Maximum time to write an HTTP response. |
| `server.idleTimeoutSeconds` | `SERVER_IDLE_TIMEOUT_SECONDS` | `60` | Maximum keep-alive idle time before waiting for the next request ends. |
| `server.shutdownTimeoutSeconds` | `SERVER_SHUTDOWN_TIMEOUT_SECONDS` | `10` | Maximum graceful shutdown time for in-flight requests after the service receives a termination signal. |
| `server.pagination.defaultLimit` | `SERVER_PAGINATION_DEFAULT_LIMIT` | `100` | Page size used when a request omits `limit`. Also applies to the REST Event Feed. |
| `server.pagination.maxLimit` | `SERVER_PAGINATION_MAX_LIMIT` | `1000` | Largest accepted `limit`. Larger values are rejected with HTTP `400`. Must not be smaller than the default limit. |

As with `general`, `history`, `eventing` and `abac`, these values can be set globally or overridden per backend service:

```yaml
server:
  readTimeoutSeconds: 300

aasRepository:
  server:
    readTimeoutSeconds: 900
```

#### History, Audit And Evidence Values

| Value | Rendered environment variable | Description |
| --- | --- | --- |
| `history.mode` | `BASYX_HISTORY_MODE` | History mode. Typical values are `off`, `api` or `audit`. |
| `history.retentionDays` | `BASYX_HISTORY_RETENTION_DAYS` | Retention period in days. `0` keeps the service default. |
| `history.fullSnapshotInterval` | `BASYX_HISTORY_FULL_SNAPSHOT_INTERVAL` | Interval for full history snapshots. |
| `history.immutability` | `BASYX_HISTORY_IMMUTABILITY` | Immutability mode, e.g. `none`, `postgres_guarded` or `external_anchor`. |
| `history.auditIdentityMode` | `BASYX_AUDIT_IDENTITY_MODE` | Audit identity mode, e.g. `none`, `minimal` or `extended`. |
| `history.evidence.enabled` | `BASYX_HISTORY_EVIDENCE_ENABLED` | Enables external evidence writing. |
| `history.evidence.provider` | `BASYX_HISTORY_EVIDENCE_PROVIDER` | Evidence provider, e.g. `none` or `s3`. |
| `history.evidence.bucket` | `BASYX_HISTORY_EVIDENCE_BUCKET` | Evidence storage bucket. |
| `history.evidence.prefix` | `BASYX_HISTORY_EVIDENCE_PREFIX` | Object prefix for evidence storage. |
| `history.evidence.region` | `BASYX_HISTORY_EVIDENCE_REGION` | S3-compatible region. |
| `history.evidence.endpoint` | `BASYX_HISTORY_EVIDENCE_ENDPOINT` | S3-compatible endpoint URL. |
| `history.evidence.accessKeyId` | `BASYX_HISTORY_EVIDENCE_ACCESS_KEY_ID` | Evidence storage access key ID. Prefer external secret handling for real credentials. |
| `history.evidence.secretAccessKey` | `BASYX_HISTORY_EVIDENCE_SECRET_ACCESS_KEY` | Evidence storage secret access key. Prefer external secret handling for real credentials. |
| `history.evidence.pathStyle` | `BASYX_HISTORY_EVIDENCE_PATH_STYLE` | Enables path-style S3 access. |
| `history.evidence.retentionMode` | `BASYX_HISTORY_EVIDENCE_RETENTION_MODE` | Object lock retention mode, if supported by the backend. |
| `history.evidence.retentionDays` | `BASYX_HISTORY_EVIDENCE_RETENTION_DAYS` | Object lock retention period in days. |
| `history.evidence.writeTimeoutSeconds` | `BASYX_HISTORY_EVIDENCE_WRITE_TIMEOUT_SECONDS` | Evidence write timeout in seconds. |
| `history.evidence.signing.privateKeyPath` | `BASYX_HISTORY_EVIDENCE_SIGNING_PRIVATE_KEY_PATH` | Private key path for evidence signing. Mount the key separately. |
| `history.evidence.signing.publicKeyPath` | `BASYX_HISTORY_EVIDENCE_SIGNING_PUBLIC_KEY_PATH` | Public key path for evidence verification. Mount the key separately. |
| `history.evidence.signing.required` | `BASYX_HISTORY_EVIDENCE_SIGNING_REQUIRED` | Requires signing for evidence records. |
| `history.integrityAnchor.provider` | `BASYX_HISTORY_INTEGRITY_ANCHOR_PROVIDER` | Integrity anchor provider. |

#### Eventing Values

BaSyx Go can publish AAS, asset, Submodel and PCN changes as CloudEvents over
MQTT 5, Kafka and AMQP 1.0, and serve them through the REST Event Feed. Eventing
is experimental, disabled by default and supported by `aasRepository`,
`submodelRepository` and `aasEnvironment`.

A broker transport requires `eventing.enabled: true`, `eventing.outboxEnabled: true`
and the transport in `eventing.sinks`. Several transports can run at the same
time. Pending events are stored in PostgreSQL and delivered at least once.

```yaml
general:
  externalUrl: https://basyx.example.com/aas-environment

eventing:
  enabled: true
  outboxEnabled: true
  sinks: [mqtt]
  mqtt:
    broker: tls://mosquitto.messaging.svc:8883
    usernameFile: /eventing/mqtt/username
    passwordFile: /eventing/mqtt/password

aasEnvironment:
  volumes:
    - name: mqtt-credentials
      secret:
        secretName: basyx-mqtt-credentials
  volumeMounts:
    - name: mqtt-credentials
      mountPath: /eventing/mqtt
      readOnly: true
```

Event sources and schema links default to `general.externalUrl`. Set it, or
`eventing.sourceBaseUrl`, to the public API base URL of the service.

Credentials set directly in the values are stored in the chart's
`<release>-common-config` Secret. For externally managed Secrets, mount them
with service `volumes` and `volumeMounts` and use the `*File` settings as shown
above.

| Value | Rendered environment variable | Description |
| --- | --- | --- |
| `eventing.enabled` | `BASYX_EVENTING_ENABLED` | Enables event publishing. |
| `eventing.format` | `BASYX_EVENTING_FORMAT` | Event payload format. Only `cloudevents` is supported. |
| `eventing.sinks` | `BASYX_EVENTING_SINKS` | Comma-separated transports: `mqtt`, `kafka`, `amqp`. |
| `eventing.outboxEnabled` | `BASYX_EVENTING_OUTBOX_ENABLED` | Enables the transactional outbox. Required for every transport. |
| `eventing.topicPrefix` | `BASYX_EVENTING_TOPIC_PREFIX` | MQTT topic prefix. Default `basyx`. |
| `eventing.sourceBaseUrl` | `BASYX_EVENTING_SOURCE_BASE_URL` | Optional event source base URL. Defaults to `general.externalUrl`. |
| `eventing.schemaBaseUrl` | `BASYX_EVENTING_SCHEMA_BASE_URL` | Optional base URL of the hosted event schemas. |

MQTT settings under `eventing.mqtt` (environment prefix `BASYX_EVENTING_MQTT_`):

| Value | Environment suffix | Default | Description |
| --- | --- | --- | --- |
| `broker` | `BROKER` | `""` | Required. `mqtt://host:port` or `tls://host:port` without credentials. |
| `clientId` | `CLIENT_ID` | `""` | Must be unique per connecting process. Empty uses the pod name, so every replica gets its own ID. |
| `sinkId` | `SINK_ID` | `mqtt` | Stable delivery queue identifier. Must differ from the other transports' sink IDs. |
| `qos` | `QOS` | `1` | MQTT QoS `0`, `1` or `2`. |
| `retained` | `RETAINED` | `false` | Publishes retained messages. |
| `username`, `password` | `USERNAME`, `PASSWORD` | `""` | Optional credentials. |
| `usernameFile`, `passwordFile` | `USERNAME_FILE`, `PASSWORD_FILE` | `""` | Mounted credential files. Use either a value or its file. |
| `caFile` | `CA_FILE` | `""` | Optional PEM CA bundle. Requires a `tls://` broker. |
| `certificateFile`, `keyFile` | `CERTIFICATE_FILE`, `KEY_FILE` | `""` | Optional client certificate and key for mutual TLS. Set both. |

Kafka settings under `eventing.kafka` (environment prefix `BASYX_EVENTING_KAFKA_`):

| Value | Environment suffix | Default | Description |
| --- | --- | --- | --- |
| `brokers` | `BROKERS` | `[]` | Required bootstrap brokers as `host:port`. |
| `topic` | `TOPIC` | `basyx.events` | Topic for all event families. Create it before enabling the sink. |
| `sinkId` | `SINK_ID` | `kafka` | Stable delivery queue identifier. |
| `clientId` | `CLIENT_ID` | `basyx` | Client name reported to Kafka. |
| `producerBatchMaxBytes` | `PRODUCER_BATCH_MAX_BYTES` | `0` | `0` uses the client default; otherwise `512` to `1073741824`. |
| `tlsEnabled` | `TLS_ENABLED` | `false` | Enables TLS 1.2 or later with certificate verification. |
| `caFile` | `CA_FILE` | `""` | Optional PEM CA bundle. Requires `tlsEnabled`. |
| `certificateFile`, `keyFile` | `CERTIFICATE_FILE`, `KEY_FILE` | `""` | Optional client certificate and key for mutual TLS. Set both. |
| `saslMechanism` | `SASL_MECHANISM` | `""` | Empty disables SASL; otherwise `PLAIN`, `SCRAM-SHA-256` or `SCRAM-SHA-512`. |
| `username`, `password` | `USERNAME`, `PASSWORD` | `""` | SASL credentials. |
| `usernameFile`, `passwordFile` | `USERNAME_FILE`, `PASSWORD_FILE` | `""` | Mounted SASL credential files. |

AMQP 1.0 settings under `eventing.amqp` (environment prefix `BASYX_EVENTING_AMQP_`):

| Value | Environment suffix | Default | Description |
| --- | --- | --- | --- |
| `broker` | `BROKER` | `""` | Required. `amqp://host[:port]` or `amqps://host[:port]` without credentials. |
| `address` | `ADDRESS` | `""` | Required target address, e.g. `/queues/basyx.events` for RabbitMQ 4. BaSyx does not create queues or exchanges. |
| `sinkId` | `SINK_ID` | `amqp` | Stable delivery queue identifier. |
| `hostName` | `HOST_NAME` | `""` | Optional AMQP connection hostname, e.g. `vhost:<name>` for RabbitMQ. |
| `username`, `password` | `USERNAME`, `PASSWORD` | `""` | Optional SASL PLAIN credentials. Set both. |
| `usernameFile`, `passwordFile` | `USERNAME_FILE`, `PASSWORD_FILE` | `""` | Mounted credential files. |
| `caFile` | `CA_FILE` | `""` | Optional PEM CA bundle. Requires `amqps`. |
| `certificateFile`, `keyFile` | `CERTIFICATE_FILE`, `KEY_FILE` | `""` | Optional client certificate and key for mutual TLS. Requires `amqps`. |

REST Event Feed settings under `eventing.feed` (environment prefix `BASYX_EVENTING_FEED_`).
The feed works without `eventing.enabled` and adds `GET /events` and
`/.well-known/event-feed.json` to the service. Its page size follows
`server.pagination.defaultLimit` and `server.pagination.maxLimit`:

| Value | Environment suffix | Default | Description |
| --- | --- | --- | --- |
| `enabled` | `ENABLED` | `false` | Enables the REST Event Feed. |
| `maxAgeDays` | `MAX_AGE_DAYS` | `30` | Visible retention window in days. |
| `hardDeleteGraceDays` | `HARD_DELETE_GRACE_DAYS` | `10` | Additional days before physical deletion. `0` disables the delay. |
| `sourceBaseUrl` | `SOURCE_BASE_URL` | `""` | Legacy alias of `eventing.sourceBaseUrl`. If both are set, they must match. |
| `schemaBaseUrl` | `SCHEMA_BASE_URL` | `""` | Legacy alias of `eventing.schemaBaseUrl`. If both are set, they must match. |
| `cleanupIntervalHours` | `CLEANUP_INTERVAL_HOURS` | `24` | Physical cleanup interval. |
| `publishIntervalMillis` | `PUBLISH_INTERVAL_MILLIS` | `250` | Interval for publishing committed events to the feed. |

All eventing values can be overridden per service, for example to enable the
feed only on the AAS Environment:

```yaml
aasEnvironment:
  eventing:
    feed:
      enabled: true
```

#### ABAC Runtime Values

| Value | Rendered environment variable | Description |
| --- | --- | --- |
| `abac.policyFileImport` | `ABAC_POLICY_FILE_IMPORT` | Controls startup import behavior for ABAC policy files, e.g. `always`, `if_missing` or `never`. Empty value keeps the service default. |
| `abac.policyScope` | `ABAC_POLICY_SCOPE` | Optional database namespace for stored ABAC policies. Empty value keeps the service default scope. Use different scopes to isolate deployments that share a database. |
| `abac.managementApi.enabled` | `ABAC_MANAGEMENT_API_ENABLED` | Enables the ABAC management API where supported. |

#### ReBAC Runtime Values

| Value | Rendered environment variable | Default | Description |
| --- | --- | --- | --- |
| `rebac.enabled` | `REBAC_ENABLED` | `false` | Enables relationship-based access control. Requires ABAC. |
| `rebac.subjectClaim` | `REBAC_SUBJECT_CLAIM` | `sub` | Access token claim with a stable user identifier. |
| `rebac.groupClaim` | `REBAC_GROUP_CLAIM` | `groups` | Access token claim with group names. Use `basyx.<target>` for claims mapped in the trust list. |
| `rebac.administrators` | `REBAC_ADMINISTRATORS` | `[]` | Bootstrap and recovery administrators as `issuer\|subject` or `issuer\|group:<name>`. Rendered comma-separated. |

### AAS Web UI

Enable the Web UI with:

```yaml
aasWebGui:
  enabled: true
  image:
    tag: v2-261013
```

The Web UI infrastructure is rendered from `aasWebGui.infrastructureConfig`. The defaults derive service URLs from `host` and `paths.*`.

The chart removes a component from every infrastructure when both conditions
hold, so the UI does not try to reach services this release does not deploy:

- the matching service (`aasDiscovery`, `aasRegistry`, `submodelRegistry`,
  `aasRepository`, `submodelRepository`/`submodelService`, `cdRepository` for
  `conceptDescriptionRepository`, `digitalTwinRegistry` or `companyLookup`)
  has `enabled: false`
- the component's `baseUrl` is `https://<host><paths.<service>>`, the route the
  chart would create for that service

To use a service that runs outside this release, set the component's `baseUrl`
to its URL. The chart keeps the component even when the matching chart service
is disabled.

Logo files are read from the chart-local `config-files/logos` directory.

### BaSyx Studio

[BaSyx Studio](https://github.com/eclipse-basyx/basyx-studio) is a web
workbench for AAS. The chart deploys the hosted Studio image
(`eclipsebasyx/basyx-studio`) as `basyxStudio`, either instead of the AAS Web
UI or next to it:

```yaml
basyxStudio:
  enabled: true
# Optional, once Studio replaces the Web UI:
aasWebGui:
  enabled: false
```

[`values/values.studio.example.yaml`](values/values.studio.example.yaml) is an
overlay for any of the example values files. The chart runs the Studio
release in `basyxStudio.image.tag`; set `SNAPSHOT` with `pullPolicy: Always`
for the latest build of main.

The chart wires Studio to the release:

| Aspect | What the chart does | Override |
| --- | --- | --- |
| URL | Studio is served at `https://<host><paths.basyxStudio>/`, by default `https://<host>/studio/`, through the chart's Ingress settings and TLS, or an `HTTPRoute` with `basyxStudio.httpRoute.enabled`. | `paths.basyxStudio`, `basyxStudio.publicUrl`, `basyxStudio.ingress`, `basyxStudio.httpRoute` |
| Login | With `keycloak.enabled` or `keycloak.issuer`, users log in with that issuer (`STUDIO_AUTH_MODE=oidc`); without an identity provider, Studio runs without login and every visitor is the shared user `anonymous`. Members of `basyxStudio.auth.adminRole` (`admin`) manage infrastructures and apps. | `basyxStudio.auth.*` |
| Keycloak client | With `keycloak.enabled`, the Keycloak initialization adds the public client `basyx-studio` with Studio's redirect URIs, PKCE, a mapper of the realm roles to the `roles` ID token claim, and the protocol mappers of the Web UI client. | `basyxStudio.keycloakClient.create`, or a client with the same ID in `keycloak.initialization.extraClients` |
| Infrastructure | The enabled services become one read-only infrastructure in Studio (see below). With an identity provider, Studio calls them with the signed-in user's token (`delegated_user`), so ABAC rules apply per user as with the Web UI. | `basyxStudio.infrastructures.*` |
| Internal CA | With `tls.enabled`, Studio trusts the internal CA like the BaSyx services (`NODE_EXTRA_CA_CERTS`). | `basyxStudio.extraEnv`, `basyxStudio.extraVolumes` |

The derived infrastructure uses the public URLs `https://<host><paths.*>`, like
the Web UI. Its template follows the enabled services:

| Enabled services | Studio template | Endpoints |
| --- | --- | --- |
| Separate repositories or registries | `full` | every enabled registry, discovery and repository |
| `aasEnvironment` with registries or discovery | `mono-repo` | the AAS Environment and the registries and discovery |
| `aasEnvironment` alone | `mono-all` | the AAS Environment |

The Digital Twin Registry stands in for the AAS registry and discovery when
those are disabled. The infrastructure sets `allowPrivateNetwork`, and
`basyxStudio.privateNetworkTargets` defaults to `allow`, because `host` often
resolves to a private address inside the cluster. Further infrastructures go
to `basyxStudio.infrastructures.declared` in the format Studio exports;
`basyxStudio.infrastructures.existingConfigMap` replaces the derived and
declared entries with a complete file.

Studio keeps its metadata in an embedded PGlite database on a
`ReadWriteOnce` volume (`basyxStudio.persistence`), or in PostgreSQL with
`basyxStudio.database.url` or `basyxStudio.database.existingSecret`. It runs as
one replica with the `Recreate` strategy. The data volume is kept on
uninstall.

#### Studio data key

The data key (32 random bytes, base64url) encrypts the tokens and secrets
Studio stores. Studio cannot read them with another key, and the chart offers
no rotation: keep the key for the life of the data.

Provision the key outside the chart and reference it, for example as a Secret
from External Secrets or Sealed Secrets, or one you create once:

```bash
kubectl -n <namespace> create secret generic basyx-studio-data-key \
  --from-literal=data-key="$(openssl rand -base64 32 | tr '+/' '-_' | tr -d '=')"
```

```yaml
basyxStudio:
  dataKey:
    existingSecret: basyx-studio-data-key
    existingSecretKey: data-key
```

The chart then never renders or changes the key. Without
`basyxStudio.dataKey.existingSecret` or `basyxStudio.dataKey.value`,
`helm install` generates a key into the Secret `<release>-studio`, and
`helm upgrade` reuses it through `lookup`. That needs Helm's access to the
cluster. Argo CD and `helm template` render without it and would put a new key
into every render, so the chart refuses a generated key with
`argocd.enabled: true`. Set `existingSecret` in every GitOps or render-only
pipeline, also without `argocd.enabled`. The `helm.sh/resource-policy: keep`
annotation on a generated Secret only stops Helm from deleting it; it does not
stop a sync from replacing the key.

To move an installation with a generated key to an existing Secret, for
example before managing it with Argo CD, copy the key that is in use first:

```bash
kubectl -n <namespace> get secret <release>-studio \
  -o jsonpath='{.data.data-key}' | base64 -d > studio-data-key
kubectl -n <namespace> create secret generic basyx-studio-data-key \
  --from-file=data-key=studio-data-key
```

Then set `basyxStudio.dataKey.existingSecret: basyx-studio-data-key`, or
store the same value in your secret manager. Do not use `<release>-studio`
itself: the chart still renders that Secret for an inline OIDC client secret
or database URL, without the key, and rejects the name.

Back up the key together with Studio's volume or database. A restore needs
both from the same point in time.

#### Studio outbound proxy

Where pods reach external hosts only through an HTTP proxy, set
`basyxStudio.proxy`. Each value set renders `HTTP_PROXY`, `HTTPS_PROXY` or
`NO_PROXY`, and the same variable in lower case, on Studio and on the init
container that downloads `basyxStudio.apps.packages.download`.
`basyxStudio.extraEnv` reaches the Studio container only. The package download
uses the proxy with any Studio image; Studio's own requests (infrastructures,
OIDC, connections) only with an image that includes
[basyx-studio#100](https://github.com/eclipse-basyx/basyx-studio/pull/100).

```yaml
basyxStudio:
  proxy:
    http: http://proxy.example.org:3128
    https: http://proxy.example.org:3128
    noProxy: "localhost,127.0.0.1,.svc,.cluster.local,{{ .Values.host }}"
```

`noProxy` lists the hosts reached directly and is rendered with `tpl`. Add the
in-cluster service names, `.svc` and `.cluster.local`. Studio calls the
services of the release at their public URLs `https://<host><paths.*>`, like
the OIDC issuer, so add `host` too when it is reached directly rather than
through the proxy. Credentials in a proxy URL are stored in the Deployment in
plain text. Empty values render nothing.

#### Studio apps

Apps are served from a separate origin, `basyxStudio.apps.url`. Without it,
apps are off. It has two forms
([Studio: apps origins](https://github.com/eclipse-basyx/basyx-studio/blob/main/docs/deployment/README.md#apps-origins)):

| Form | `basyxStudio.apps.url` | Routed host | Use |
| --- | --- | --- | --- |
| One origin per installation | `https://{installation}.apps.example.org` | `*.apps.example.org` | Apps that embed pages; each installation gets its own origin, cookies and storage. |
| One shared origin | `https://apps.example.org` | `apps.example.org` | Every app frame runs in an opaque origin; embedded pages often stay blank. |

The chart passes the value to `STUDIO_APPS_URL` as it is and routes the host to
Studio in the Ingress and the `HTTPRoute`. Only an origin is accepted: scheme,
host and an optional port, without user info, path, query or fragment. The
apps host must differ from
Studio's host, and the wildcard must not cover it: `{installation}.example.org`
next to Studio at `basyx.example.org` is refused. Prefer a registrable domain
of its own for apps, such as `*.example-apps.net`.

One origin per installation needs:

- a wildcard DNS record, e.g. `*.apps.example.org`, to the ingress controller
  or Gateway;
- a wildcard TLS certificate for it. ACME issues wildcard certificates with the
  DNS-01 challenge only. Either add the wildcard to `tls.hosts`, so the
  release's TLS Secret covers it, or reference a Secret of its own:

  ```yaml
  basyxStudio:
    apps:
      url: https://{installation}.apps.example.org
      tls:
        secretName: studio-apps-wildcard-tls
  ```

  With a cert-manager annotation on the Studio Ingress, cert-manager manages
  every TLS Secret the Ingress names, including this one, so its issuer must
  be able to issue the wildcard. The Studio Ingress inherits that annotation
  from `ingress.issuer`, `ingress.clusterIssuer`,
  `ingress.certificateIssuer.enabled` and `ingress.annotations`. To use a
  certificate provisioned elsewhere, remove the inherited annotation with a
  `null` override:

  ```yaml
  basyxStudio:
    ingress:
      annotations:
        cert-manager.io/issuer: null
        cert-manager.io/cluster-issuer: null
  ```

  The Studio Ingress then no longer requests the release's TLS Secret either;
  the other Ingresses of the release still do.
- with `basyxStudio.httpRoute.enabled`, a Gateway listener that accepts the
  wildcard host and terminates TLS for it. The chart's own Gateway
  (`gatewayApi.gateway`) listens on `host` only, so use a shared Gateway in
  `basyxStudio.httpRoute.parentRefs` or `gatewayApi.parentRefs`.

The ingress controller must keep the original `Host` header and must not add
`X-Frame-Options` or a `Content-Security-Policy` on the apps host.

**Signed apps.** `basyxStudio.apps.trustedPublishers.publishers` lists the
publishers whose keys may sign app packages. The chart renders them into a
ConfigMap in Studio's trust store format, mounts it and sets
`STUDIO_APPS_TRUSTED_PUBLISHERS`. Packages signed by them install without
developer mode
([Studio: signed apps](https://github.com/eclipse-basyx/basyx-studio/blob/main/docs/deployment/README.md#signed-apps)):

```yaml
basyxStudio:
  apps:
    url: https://{installation}.apps.example.org
    trustedPublishers:
      publishers:
        - name: Example GmbH
          keys:  # ECDSA P-256 public keys, e.g. cosign.pub of cosign generate-key-pair
            - |
              -----BEGIN PUBLIC KEY-----
              ...
              -----END PUBLIC KEY-----
          appIds: [org.example.*]
          permissions: [studio.timeseries.read]
          remoteCode: false
```

`existingConfigMap` (and `existingConfigMapKey`) mounts a trust store
provisioned elsewhere instead. It is mounted as a whole, so its `keys` may name
key files in the same ConfigMap. Studio reads the trust store at startup and
does not start with an invalid one; a changed inline trust store restarts the
pod. Removing a key revokes the apps it signed.

**Managed packages.** `basyxStudio.apps.packages` lists packages that Studio
installs and updates at every start (`STUDIO_APP_PACKAGES`). Packages are too
large for ConfigMaps, so an init container downloads them into an `emptyDir`:

```yaml
basyxStudio:
  apps:
    packages:
      download:
        - name: work-orders              # saved as work-orders.zip
          url: https://packages.example.org/work-orders-1.2.0.zip
          signatureUrl: https://packages.example.org/work-orders-1.2.0.zip.sig
          sha256: 3a7bd3e2360a3d29eea436fcfb7e44c735d117c42d1c1835420b6b9942dd4f1b
          headersSecret: package-registry  # optional
```

- `signatureUrl` is saved as `<name>.zip.sig` next to the package. A signature
  must verify against the trust store, or Studio skips the package and keeps
  its previous version. Unsigned managed packages are accepted: the operator
  vouches for them.
- `sha256` is checked before Studio sees the package.
- `headersSecret` (key `headersSecretKey`, default `headers`) holds request
  headers for a private registry, one `Name: value` per line, sent for the
  package and its signature:

  ```bash
  kubectl -n <namespace> create secret generic package-registry     --from-literal=headers='Authorization: Bearer <token>'
  ```

  curl follows redirects and drops `Authorization` on a redirect to another
  host, but sends other headers there too.
- A failed download or a wrong digest keeps the pod from starting, so Studio
  never runs with a package missing. The init container uses the image of
  `basyxStudio.tests` (curl) unless `downloader.image` is set, and Studio's
  restrictive `securityContext`.
- Alternatively, `existingClaim` or `volume` (any volume source) mounts
  packages that are provisioned elsewhere; the `.zip` files directly in its
  directory, or in `subPath`, are installed.
- **A managed app whose package leaves the list is uninstalled at the next
  start.** Renaming a package or moving it to another source does not, as long
  as the app is in one of the configured packages.

**Connections and app settings.** Apps that call services through Studio
declare connections in their manifest, and an infrastructure binds them to an
`http` connection with the URL and the credential
([Studio: HTTP connections](https://github.com/eclipse-basyx/basyx-studio/blob/main/docs/deployment/README.md#http-connections-for-apps)).
`basyxStudio.infrastructures.derived.connections` and `.apps` add connections
and per-infrastructure app settings to the derived infrastructure, so it need
not be re-declared:

```yaml
basyxStudio:
  infrastructures:
    derived:
      connections:
        - key: work-orders
          type: http
          url: "http://work-orders.{{ .Release.Namespace }}.svc:8080/api/v1"
          auth:
            scheme: bearer
            token: { ref: env:STUDIO_WORK_ORDERS_TOKEN }
          allowPrivateNetwork: true
          apps:
            - { app: org.example.work-orders, connection: orders }
      apps:
        - app: org.example.work-orders
          settings:
            site: north
  extraEnv:
    - name: STUDIO_WORK_ORDERS_TOKEN
      valueFrom:
        secretKeyRef:
          name: work-orders-token
          key: token
```

Both are rendered with `tpl`. Secrets are references only (`{ ref: env:NAME }`
with `extraEnv`, or `{ ref: file:/path }` with `extraVolumes`). App settings
are not for secrets: Studio stores them in plain text and sends them to the
browser. The derived infrastructure must exist for them: the chart refuses
them when it is disabled, when the enabled services fit no Studio template, or
with `infrastructures.existingConfigMap`.

`basyxStudio.branding`, `basyxStudio.legal` and `basyxStudio.switches` set the
product name, logos, colors, legal links, read-only mode and uploads. The
[Studio deployment guide](https://github.com/eclipse-basyx/basyx-studio/blob/main/docs/deployment/README.md)
describes every setting; `values.yaml` names the variable for each value.

### BaSyx DataLink

[BaSyx DataLink](https://github.com/eclipse-basyx/basyx-datalink) runs the
mappings of AIMC 2.0 submodels: it reads assets over HTTP, MQTT, Modbus or
OPC UA and writes the values to Properties in the AAS. The chart deploys
`eclipsebasyx/datalink` as `datalink`, off by default:

```yaml
aasEnvironment:
  enabled: true
eventing:
  feed:
    enabled: true
datalink:
  enabled: true
  config:
    allowlist:          # the assets DataLink may reach; empty denies all
      - 10.20.0.0/16
```

The chart writes DataLink's configuration file and merges `datalink.config`
over what it derives from the release:

- `aas.submodelRepository` is the AAS Environment inside the cluster, or the
  Submodel Repository where the release has no AAS Environment. For
  registries, set `aas` in `datalink.config`.
- With the event feed on that service (`eventing.feed.enabled`), DataLink
  follows it and starts a changed mapping within seconds. Without it,
  changes wait for the next resync, 10 minutes by default.
- With an identity provider (`keycloak.enabled` or `keycloak.issuer`), the
  admin API accepts the issuer's tokens for `datalink.audience`
  (`datalink-admin`). With `keycloak.enabled`, the chart adds the realm roles
  `datalink-viewer`, `datalink-operator` and `datalink-device` to its realm;
  give them to users there. With an external identity provider, create these
  roles there yourself. `datalink-device` runs a user's Lua in dry runs, so give it
  only to those who may write AIMC submodels. Reads, browsing and dry runs
  resolve the stored AID with DataLink's own identity, so with ABAC a holder
  of `datalink-device` reaches devices behind AIDs the access rules hide from
  them.
- With more than one replica (`datalink.replicaCount`), the replicas share the
  AIMCs through Kubernetes Leases. The chart adds a Role for them. One
  replica is replaced with `Recreate`, so its rollouts never run two copies.
  Going from one replica to more, the old replica runs every mapping until
  the new ones are ready, so mappings can run twice for a few seconds.

DataLink reaches no asset until `allowlist` lists it, and it writes to the AAS
with its own identity. With ABAC on the AAS services, add `aas.auth` with a
client of DataLink's own to `datalink.config`, and mount its secret through
`datalink.volumes` and `datalink.volumeMounts`. The [configuration
section](https://github.com/eclipse-basyx/basyx-datalink/blob/main/docs/design.md#configuration)
of DataLink's design describes every setting, including credentials for
assets and secrets from Vault.

With DataLink 0.5.0 or later, merge these options into your existing
values if you need them. Replace the mapping ID, SourceId and SinkId.
This example assumes a periodic reading with native OPC UA quality.

```yaml
datalink:
  config:
    opcua:
      queueSize: 4
    freshness:
      "urn:example:aimc#0":
        Temperature: {maxSilence: 10s}
    outputPolicy:
      "urn:example:aimc#0":
        TemperatureC: {requireGood: true}
```

The server can revise the requested queue size. This setting applies to
all OPC UA monitored items. The mapping's AAS write queue is separate.
Use `maxSilence` only if you expect periodic observations. A healthy
change-only source can stay quiet. Only OPC UA supplies native quality,
so `requireGood` blocks results from sources such as plain MQTT.

The optional `datalink.config.dataQuality` copies readings to a second
submodel. It needs a fixed repository and a provisioned target. Protect
the copy as tightly as the original before enabling it. Follow the
[deployment steps](https://github.com/eclipse-basyx/basyx-datalink/blob/v0.5.0/docs/data-quality.md#datalink-deployment).

With BaSyx Studio, the chart binds DataLink to the infrastructure Studio
derives from the release, as the `http` connection `datalink` of the asset
interfaces app. Studio then browses OPC UA servers, reads AID properties once
and dry-runs mappings through DataLink. The chart binds it only where users
sign in and DataLink takes no static `admin.token`, since DataLink checks each
user's roles: Studio forwards the user's
token (`forwardUserToken`), and the chart-managed Studio client gets an
audience mapper for `datalink.audience`. With an external identity provider,
add such a mapper there. Set `datalink.studio.bind: false` to leave Studio
alone, or declare a connection with the key `datalink` under
`basyxStudio.infrastructures.derived.connections` to replace the chart's; the
Studio client then gets no audience mapper. The Keycloak init job only adds
to the realm: after DataLink was bound once, turning it off or unbinding it
leaves the mapper and the `datalink-*` roles in the realm until you remove
them in Keycloak.

### ABAC Authorization

ABAC is controlled globally with:

```yaml
abac:
  enabled: true
```

The default rule grants full access to users with token claim `role=admin`.

You can override rules globally:

```yaml
abac:
  accessRules: |
    {
      "AllAccessPermissionRules": {
        "DEFATTRIBUTES": [],
        "DEFOBJECTS": [],
        "DEFACLS": [],
        "DEFFORMULAS": [],
        "rules": []
      }
    }
```

Or per service:

```yaml
aasRepository:
  abac:
    enabled: true
    accessRules: |
      { }
    trustList: |
      [ ]
```

The `trustList` value can contain one or multiple OIDC providers. See
[Multiple OIDC issuers](#multiple-oidc-issuers) for the structured alternative,
complete examples and configuration precedence.

When no structured providers or service-specific raw trust list are configured,
the default trust list uses the effective issuer (`keycloak.issuer` when set,
otherwise the URL derived from `host`, `paths.keycloak` and `keycloak.realm`) and
`environment.common.OIDC_AUDIENCE`.

### ReBAC Authorization

Relationship-based access control (ReBAC) lets users share their own shells,
Submodels, Concept Descriptions, descriptors, discovery entries and DPPs with
other users or groups without editing the ABAC policy. ReBAC is experimental
and runs as a strict union with ABAC: a request is allowed when ABAC or ReBAC
allows it. A ReBAC grant is not limited by ABAC filters or masks on the shared
resource.

ReBAC requires ABAC on every service where it is enabled. The chart fails to
render otherwise. Relationships are stored in the shared BaSyx database, so
enable ReBAC consistently on all services using it:

```yaml
abac:
  enabled: true

rebac:
  enabled: true
  subjectClaim: sub
  groupClaim: groups
  administrators:
    - "https://basyx.example.com/identity-management/realms/basyx|group:basyx-admins"
```

`rebac.enabled` applies to `aasDiscovery`, `aasRegistry`, `aasRepository`,
`aasEnvironment`, `dppApi`, `submodelRegistry`, `submodelRepository` and
`cdRepository`. `companyLookup` and `digitalTwinRegistry` do not support ReBAC
and ignore it. Services can override the global settings via `<service>.rebac`.

The access token must be a JWT that carries the subject and group claims. The
chart's Keycloak realm provides `sub`; add a *Group Membership* mapper named
`groups` (with **Full group path** off) to use group grants and group
administrators. The default ABAC rules already allow `/description` for
everyone, which clients use to detect ReBAC. The BaSyx Configuration Service
applies the ReBAC database schema before the services start.

### AAS Environment MCP Endpoint

> **Experimental.** The endpoint, its tools and these values may change in
> later releases.

The AAS Environment can serve a [Model Context Protocol](https://modelcontextprotocol.io)
(MCP) endpoint next to its REST API (BaSyx Go 1.1.3 or newer). MCP clients such
as Claude Code and Codex then read and, if allowed, change shells, Submodels and
Submodel elements through it. Each tool call is an AAS Environment API request
with the caller's token, so authentication, ABAC and ReBAC rules, validation,
history and eventing apply as for REST calls. See the
[BaSyx Go MCP documentation](https://github.com/eclipse-basyx/basyx-go-components/blob/main/docu/mcp/README.md)
for the tools.

```yaml
abac:
  enabled: true

aasEnvironment:
  enabled: true
  mcp:
    enabled: true
    writesEnabled: false
```

| Value | Rendered environment variable | Default | Description |
| --- | --- | --- | --- |
| `aasEnvironment.mcp.enabled` | `MCP_ENABLED` | `false` | Serves the MCP endpoint. |
| `aasEnvironment.mcp.writesEnabled` | `MCP_WRITESENABLED` | `false` | Offers the tools that create, change and delete data. ABAC still decides what each user may change. |
| `aasEnvironment.mcp.path` | `MCP_PATH` | `/mcp` | Endpoint path below `paths.aasEnvironment`, without a trailing slash. |
| `aasEnvironment.mcp.maxResultBytes` | `MCP_MAXRESULTBYTES` | `262144` | Largest API response a tool returns. Larger reads fail with a hint to page or narrow the request. |

The endpoint is `GENERAL_EXTERNALURL` followed by `aasEnvironment.mcp.path`, by
default `https://<host><paths.aasEnvironment>/mcp`, for example
`https://basyx.example.com/aas-environment/mcp`. It lies below the AAS
Environment path, so the AAS Environment Ingress or HTTPRoute already serves it.

Without ABAC the endpoint has no authentication, like the REST API. Do not
expose it then, and do not enable writes on an endpoint others can reach.

With ABAC enabled for the AAS Environment, the endpoint requires a bearer token:

- BaSyx Go publishes OAuth 2.0 protected resource metadata (RFC 9728) at
  `/.well-known/oauth-protected-resource<paths.aasEnvironment><aasEnvironment.mcp.path>`,
  for example `/.well-known/oauth-protected-resource/aas-environment/mcp`, and
  links it in the `WWW-Authenticate` challenge of HTTP 401 responses. The chart
  routes this path to the AAS Environment: the Ingress with `pathType:
  ImplementationSpecific`, because ingress-nginx rejects the dot of
  `.well-known` in `Exact` and `Prefix` paths, and the HTTPRoute with an `Exact`
  match. The challenge derives the URL from `GENERAL_EXTERNALURL`; if you point
  it at another path, route the metadata path yourself.
- The metadata names the issuers of the AAS Environment trust list as
  authorization servers. Every issuer needs an `audience`, otherwise BaSyx Go
  does not start; the chart fails to render instead. The default trust list
  uses `environment.common.OIDC_AUDIENCE` (`discovery-service`).

#### Keycloak for MCP clients

When `keycloak.enabled` is `true` and the AAS Environment trust list contains
the chart-managed Keycloak issuer with an audience, the Keycloak initialization
Job prepares the realm, also on existing realms and on every upgrade. The
chart-managed issuer is `https://<host><paths.keycloak>/realms/<keycloak.realm>`;
`keycloak.issuer` does not change it, and `keycloak.initialization.mcp.audience`
does not replace the trust list entry.

- It creates the client scope `keycloak.initialization.mcp.clientScope`
  (`basyx-aas-environment`) with the protocol mappers of the Web UI client
  (from `keycloak.initialization.clients` and `extraClients`) and an audience
  mapper for the issuer's audience in the trust list, or
  `keycloak.initialization.mcp.audience` when set, and adds it to the realm's
  default client scopes. Clients that register themselves receive it, so their
  tokens carry the claims the default ABAC rules evaluate. Clients created later
  by an administrator receive it as well; existing clients are unchanged.
- It sets the anonymous client registration policy *Trusted Hosts* to
  `keycloak.initialization.mcp.trustedHosts` (`localhost`, `127.0.0.1`): the
  redirect URIs must use these hosts, the host sending the registration request
  is not checked. Claude Code and Codex register themselves with loopback
  redirect URIs.
- It sets the anonymous policy *Allowed Client Scopes* to allow the realm's
  default scopes and `keycloak.initialization.mcp.allowedClientScopes`
  (`openid`, which Codex requests when it registers).
- It sets the anonymous policy *Allowed Protocol Mapper Types* to an empty
  list, so clients that register themselves cannot add protocol mappers.
  Keycloak's default list allows user attribute and user property mappers with
  any claim name. A client could then map a value the user can edit, such as
  the first name, to a claim that ABAC rules evaluate, such as `role`, while
  the client scope above adds the trusted audience. Mappers that MCP clients
  need belong in client scopes that an administrator manages, such as
  `keycloak.initialization.mcp.clientScope`.
- It adds the role `offline_access` to the realm's default role and maps it in
  the `offline_access` client scope. Codex requests offline tokens, and
  self-registered clients only receive roles through their scopes.

The other anonymous registration policies, such as *Consent Required*, *Max
Clients Limit* and *Full Scope Disabled*, stay as they are. Disabling MCP later
does not undo these realm changes.

MCP clients open sign-in pages only over HTTPS with a certificate they trust.
Keycloak must therefore be reachable at its issuer URL over HTTPS with a
certificate that the client machine trusts.

An external identity provider must offer dynamic client registration (RFC 7591)
or a public client registered by an administrator with the redirect URI
`http://localhost:<port>/callback`, support the authorization code flow with
PKCE (`S256`) and put the trust list audience into the access tokens.

#### Connect a client

Claude Code:

```bash
claude mcp add --transport http basyx https://basyx.example.com/aas-environment/mcp
```

Start `claude`, run `/mcp`, select `basyx` and choose *Authenticate*. With a
client registered by an administrator, add `--client-id <id> --callback-port <port>`.

Codex:

```bash
codex mcp add basyx --url https://basyx.example.com/aas-environment/mcp
codex mcp login basyx
```

## Network Policies

Network Policies are not included in this chart. For production deployments, restrict
east-west traffic between pods by deploying NetworkPolicy resources separately. Your
cluster must have a Network Policy controller installed (e.g. Calico, Cilium, or Weave).
Standard managed Kubernetes offerings (GKE, EKS, AKS) support this natively.

Recommended rules:

- Allow ingress controller → all BaSyx services (HTTP)
- Allow all BaSyx services → PostgreSQL (port 5432)
- Allow all BaSyx services → Keycloak (port 8080, when enabled)
- Deny all other ingress by default

Example policy restricting ingress to the AAS Registry:

```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: allow-ingress-to-aas-registry
  namespace: basyx-custom
spec:
  podSelector:
    matchLabels:
      app.kubernetes.io/name: aas-registry
  policyTypes:
    - Ingress
  ingress:
    - from:
        - namespaceSelector:
            matchLabels:
              kubernetes.io/metadata.name: ingress-nginx
      ports:
        - port: 8080
```

## Development And Testing

Install the Helm unittest plugin once:

```bash
helm plugin install https://github.com/helm-unittest/helm-unittest --verify=false
```

Run local chart checks:

```bash
helm lint charts/basyx
helm unittest charts/basyx
```

Run lint with custom values:

```bash
helm lint charts/basyx -f values/values.example.yaml
helm lint charts/basyx -f values/values.minimal.yaml
helm lint charts/basyx -f values/values.secured.example.yaml
helm lint charts/basyx -f values/values.catena-x.example.yaml
helm lint charts/basyx -f values/values.secured.example.yaml -f values/values.studio.example.yaml
```

Runtime smoke tests after deployment:

```bash
helm test basyx -n <namespace> --logs
```

## Debugging

Many BaSyx images are intentionally slim. Prefer ephemeral debug containers:

```bash
kubectl -n <namespace> debug -it pod/<pod-name> \
  --image=nicolaka/netshoot \
  --target=<container-name>
```

## Troubleshooting

| Symptom | What to check |
| --- | --- |
| `no matches for kind "Certificate"` | cert-manager CRDs are missing. Install cert-manager with CRDs enabled. |
| `no matches for kind "Cluster" in version "postgresql.cnpg.io/v1"` | CloudNativePG CRDs are missing. Install CloudNativePG. |
| Ingress returns 404 | Check `host`, `paths.*`, ingress class and whether the service itself has a route for that path. |
| HTTPRoute has no effect | Check `<service>.httpRoute.enabled`, that the Gateway API CRDs and the referenced `Gateway` exist in the cluster, and that `parentRefs` (service-local `<service>.httpRoute.parentRefs` or chart-wide `gatewayApi.parentRefs`) resolve to that `Gateway`. |
| Pods cannot verify Keycloak TLS | Check the internal CA secret, custom CA mounts and `SSL_CERT_DIR`. |
| `Token verification failed: expected audience ...` | Check Keycloak protocol mappers and `environment.common.OIDC_AUDIENCE`. |
| `ABAC(model): NO_MATCH` | Check token claims, ABAC object definitions, route patterns and whether pods rolled after config changes. |
| Custom CA not visible in pod | Run `helm test <release> -n <namespace> --logs` and inspect `/etc/ssl/certs/custom`. |
| Upgrade targets the wrong cluster | Pass `--kube-context <context>` explicitly. |

## Repository Layout

```text
charts/basyx/                       Helm chart
charts/basyx/Chart.yaml             Chart metadata
charts/basyx/values.yaml            Default chart values
charts/basyx/templates/             Kubernetes templates
charts/basyx/tests/                 helm-unittest suites
charts/basyx/config-files/          Chart-local files such as logos and optional certs
examples/postman/                   Postman collections for example setups
values/                             Custom values overlays
```

## Open Source Notes

Before publishing publicly:

- Keep real deployment values, passwords, client secrets and private certificates out of the public repository.
- Provide sanitized example values instead of production overlays.
- Prefer fixed image tags or digests over mutable `SNAPSHOT` tags for reproducible deployments.
- Review ABAC defaults and document deployment-specific rule sets outside the public chart when needed.

## Catena-X Quick Start

The Catena-X example values deploy the parts needed for marker-based Digital Twin access:

- `digitalTwinRegistry` stores shell descriptors and filters them through AAS descriptor markers.
- `submodelRepository` stores submodels and filters them through submodel and submodel-element markers.
- `aasWebGui` is enabled with the `catena-x` infrastructure template, which uses `digitalTwinRegistry` and `submodelService` endpoints instead of the separate `Full` component set.
- `keycloak` is enabled for a self-contained quick start and initializes demo users and token mappers.
- `abac` is enabled globally, with service-local rules for Digital Twin Registry and Submodel Repository.

Start from the example values:

```bash
cp values/values.catena-x.example.yaml values/values.my-catena-x-environment.yaml
```

Edit at least these values before installing:

```yaml
host: basyx.example.com

tls:
  hosts:
    - basyx.example.com

keycloak:
  secrets:
    admin:
      password: change-me
    client:
      clientPassword: change-me
```

Also replace the demo user passwords before using the file outside a throwaway test namespace.

Then render and install:

```bash
helm lint charts/basyx -f values/values.my-catena-x-environment.yaml

helm upgrade --install basyx charts/basyx \
  -n basyx-catena-x \
  --create-namespace \
  -f values/values.my-catena-x-environment.yaml
```

The example initializes these demo users. All example passwords are `change-me`. The Postman collection uses OAuth2 password-grant requests for demo data loading. Depending on your Keycloak policies, demo users may need to log in through the Web UI once and complete required account setup before those token requests succeed. Change the passwords and disable direct access grants before using this setup beyond a disposable demo namespace.

| User | Initial password | Purpose |
| --- | --- | --- |
| `catena-x.provider` | `change-me` | Data provider with `view_digital_twin`, `add_digital_twin`, `update_digital_twin` and `delete_digital_twin` role claims. |
| `catena-x.partner-a` | `change-me` | Consumer with `Edc-Bpn=BPN_COMPANY_001` for marker-based read access tests. |
| `catena-x.partner-b` | `change-me` | Consumer with `Edc-Bpn=BPN_COMPANY_002` for marker-based read access tests. |

### CatenaXplorer EDC UI Settings

The Catena-X example also preconfigures the AAS Web UI with the CatenaXplorer EDC backend-for-frontend environment variables from the upstream [CatenaXplorerEdcStandalone example](https://github.com/eclipse-basyx/basyx-aas-web-ui/tree/main/examples/CatenaXplorerEdcStandalone).

Non-sensitive EDC settings are stored in `aasWebGui.environment` and rendered into the Web UI ConfigMap:

```yaml
aasWebGui:
  environment:
    CX_EDC_BFF_ENABLED: "true"
    CX_EDC_BFF_PORT: "3001"
    CX_EDC_BFF_UPSTREAM_URL: "http://127.0.0.1:3001"
    CX_EDC_BFF_AUTH_MODE: none
    CX_EDC_DEFAULT_MANAGEMENT_URL: "https://consumer-edc.example.com/management"
    CX_EDC_DEFAULT_API_KEY_HEADER: X-Api-Key
    CX_EDC_DEFAULT_DSP_ENDPOINT: "https://consumer-edc.example.com/api/v1/dsp"
    CX_EDC_DEFAULT_ALLOW_MANAGEMENT_WRITES: "false"
    CX_EDC_DEFAULT_ALLOW_DATA_PUSH: "false"
    CX_EDC_ALLOWED_COUNTER_PARTY_ADDRESSES: "https://provider-edc.example.com/api/v1/dsp"
    CX_EDC_ALLOWED_DATA_PLANE_ADDRESSES: "https://provider-dataplane.example.com/api/public"
```

Replace the example addresses with those of your connector and your partners:

- `CX_EDC_ALLOWED_COUNTER_PARTY_ADDRESSES` lists the DSP endpoint prefixes of the partner connectors. The BFF speaks DSP `2025-1` only, so partners need tractusx-edc 0.11 or later.
- `CX_EDC_ALLOWED_DATA_PLANE_ADDRESSES` lists the data plane endpoint prefixes that partners name in their EDRs, usually on another host than the DSP endpoint. It is required and doesn't inherit from `CX_EDC_ALLOWED_COUNTER_PARTY_ADDRESSES`: without it, the CatenaXplorer can't load DTR descriptors and Submodels (`502 DATA_PLANE_ADDRESS_NOT_ALLOWED`).

The Eclipse Dataspace Connector module of the Web UI can create, update and delete assets, policies and contracts, and send data to partners. Both are off by default:

| Variable | Allows | Roles with `CX_EDC_BFF_AUTH_MODE: jwt` |
| --- | --- | --- |
| `CX_EDC_DEFAULT_ALLOW_MANAGEMENT_WRITES` | Creating, updating and deleting assets, policies and contracts with the Management API key | `CX_EDC_DEFAULT_MANAGEMENT_WRITE_ROLES` |
| `CX_EDC_DEFAULT_ALLOW_DATA_PUSH` | Sending data to the push assets of partner connectors in the name of this connector | `CX_EDC_DEFAULT_DATA_PUSH_ROLES` |

The example uses `CX_EDC_BFF_AUTH_MODE: none`, so every user who reaches the UI could write once a flag is `"true"`. To allow writes only to some users, switch to `jwt` and set the roles: with `jwt`, the BFF doesn't start when a flag is `"true"` without its roles. `CX_EDC_DEFAULT_READ_ROLES` restricts all requests to the EDC proxy to users with one of its roles. For details, see the upstream [Catena-X EDC BFF documentation](https://github.com/eclipse-basyx/basyx-aas-web-ui/blob/main/Docs/CatenaXEdcBffDevelopment.md).

The BFF answers a data transfer only after the contract negotiation and the EDR polling. The Web UI's own nginx waits up to 300 seconds for it, and the example lets the Web UI Ingress wait as long:

```yaml
aasWebGui:
  ingress:
    annotations:
      nginx.ingress.kubernetes.io/proxy-read-timeout: "300"
```

With another ingress controller or with `aasWebGui.httpRoute`, set the read or request timeout of the Web UI route to at least 300 seconds in your controller or Gateway. Pushed AAS and Submodels can be up to 16 MB; the global `nginx.ingress.kubernetes.io/proxy-body-size: "0"` already allows them.

The EDC Management API key is sensitive. Do not store a real API key in `aasWebGui.environment`. Use `aasWebGui.secretEnvironment` for disposable test overlays, or preferably reference an existing Secret in production:

```yaml
aasWebGui:
  existingSecretEnvironment: basyx-aas-web-ui-edc
```

Create the Secret before installing:

```bash
kubectl -n basyx-catena-x create secret generic basyx-aas-web-ui-edc \
  --from-literal=CX_EDC_DEFAULT_API_KEY='change-me'
```

If `aasWebGui.existingSecretEnvironment` is set, the chart does not render `aasWebGui.secretEnvironment`; it only references the existing Secret from the Web UI Deployment.

The upstream BaSyx Go marker example also contains demo data:

- [shell-descriptor.json](https://raw.githubusercontent.com/eclipse-basyx/basyx-go-components/main/examples/BaSyxMarkerAccessExample/data/shell-descriptor.json)
- [public-submodel.json](https://raw.githubusercontent.com/eclipse-basyx/basyx-go-components/main/examples/BaSyxMarkerAccessExample/data/public-submodel.json)
- [restricted-submodel.json](https://raw.githubusercontent.com/eclipse-basyx/basyx-go-components/main/examples/BaSyxMarkerAccessExample/data/restricted-submodel.json)

Helm does not load those objects automatically. Download the files from the upstream example and load them explicitly after deployment.

This repository also includes a generic Postman collection for the Catena-X example:

```text
examples/postman/basyx-catena-x-marker-access.postman_collection.json
```

The collection contains the marker example payloads and uses the default ingress paths from `values/values.catena-x.example.yaml`.

In the Web UI infrastructure configuration, `submodelService.baseUrl` points to the Submodel Repository service root, for example `https://basyx.example.com/submodel-repo`. The Web UI appends concrete API paths such as `/submodels/{submodelId}` itself.

Before running it, import the collection into Postman and adjust the collection variables:

| Variable | Default | Description |
| --- | --- | --- |
| `baseUrl` | `https://basyx.example.com` | Public ingress base URL without a trailing slash. |
| `realm` | `basyx` | Keycloak realm created by the example values. |
| `clientId` | `basyx-ui` | OAuth2 client used for password-grant token requests. |
| `providerUsername` | `catena-x.provider` | Demo provider user. |
| `providerPassword` | `change-me` | Demo provider password. |
| `partnerAUsername` | `catena-x.partner-a` | Demo consumer with `Edc-Bpn=BPN_COMPANY_001`. |
| `partnerAPassword` | `change-me` | Demo partner A password. |
| `partnerBUsername` | `catena-x.partner-b` | Demo consumer with `Edc-Bpn=BPN_COMPANY_002`. |
| `partnerBPassword` | `change-me` | Demo partner B password. |

Run the folders in this order:

1. `Auth` fetches OAuth2 access tokens for the provider and both partners.
2. `Setup - Write Example Data` removes old test objects if present, then creates the shell descriptor and both submodels.
3. `Read - Provider`, `Read - Partner A`, `Read - Partner B` and `Read - Anonymous` exercise the marker-based read paths with different token claims.

If Postman returns `invalid_grant` with `Account is not fully set up`, the Keycloak user still has a required action such as `UPDATE_PASSWORD`, `VERIFY_EMAIL` or user profile completion. Log in with that user through the Web UI or Keycloak account console first, complete the required setup, and run the `Auth` folder again.

Do not upload these files through the generic Web UI JSON/UML import. That import expects AAS or AAS Environment payloads and will reject `shell-descriptor.json` with `no AAS imported`. The marker example files must be written to their component APIs instead: `shell-descriptor.json` to Digital Twin Registry and the submodel JSON files to Submodel Repository. If you use the example data outside localhost, adjust embedded endpoint URLs in the descriptor to match your ingress host and paths.

The marker rules follow the BaSyx Go marker access example:

- `PUBLIC_READABLE` marks descriptors or submodels that can be read publicly.
- Partner-specific visibility is based on the `Edc-Bpn` token claim.
- Digital Twin Registry checks `specificAssetIds[].externalSubjectId.keys[].value` and `submodelDescriptors[].supplementalSemanticIds[].keys[].value`.
- Submodel Repository checks `supplementalSemanticIds[].keys[].value` on submodels and submodel elements.

For production Catena-X environments, prefer an external IAM or connector flow that issues a trustworthy `Edc-Bpn` token claim. Do not allow arbitrary external clients to set this claim through request headers. Header-to-claim injection should only be enabled behind a trusted ingress or connector mapping.

## References

This README follows the deployment-oriented structure of the Eclipse BaSyx Helm chart documentation while adapting it for the BaSyx Go chart and its current dependencies.

- Eclipse BaSyx charts: https://github.com/eclipse-basyx/charts
- Helm documentation: https://helm.sh/docs/
- CloudNativePG: https://cloudnative-pg.io/
- cert-manager: https://cert-manager.io/
