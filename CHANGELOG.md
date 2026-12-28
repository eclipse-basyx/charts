# Changelog

Changes to the `basyx` Helm chart, newest first. Each entry names the chart version and its release date and lists what changed and what an upgrade needs.

## 3.26.0 (2026-12-28)

Chart 3.26.0 updates BaSyx DataLink to `0.5.0`.

DataLink stays off by default. If you use it, test mappings that return
a Lua fallback after a device read fails. DataLink now blocks dependent
outputs even if Lua supplies a default. A changed input can cancel a
waiting unordered device command. A failure can stop later steps of an
ordered sequence, including a reset.

The new freshness and quality settings are optional. If you pin
`datalink.image.digest`, update it before using the new settings.
The digest takes precedence over the tag. See the [DataLink upgrade
notes](https://github.com/eclipse-basyx/basyx-datalink/blob/v0.5.0/CHANGELOG.md#upgrading-from-041).

## 3.25.0 (2026-12-23)

Chart 3.25.0 updates BaSyx DataLink to `0.4.1`.

DataLink 0.4.0 runs Lua transformations in worker processes with a memory
limit. If you set `datalink.resources.limits.memory` and your mappings have
transformations, check the limit before you upgrade: with the defaults, the
workers can need up to about 630 MiB on top of DataLink's own memory. For up to
1,000 mappings, start with `1536Mi`, or with `512Mi` without transformations. The
chart itself sets no memory limit.

A transformation that needs more than 128 MiB, including its source values, or
returns more than 4 MiB now makes its mapping `failing`. If a mapping needs more
memory, raise `lua.memoryLimitMiB` in `datalink.config`, and the container's
limit with it: each of the `lua.workers`, up to 4 by default, can take
`lua.memoryLimitMiB` plus about 30 MiB.

DataLink 0.4.1 fixes the growth of the container's memory over hours. If you
set `GODEBUG` in `datalink.environment`, add `disablethp=1` to it. See the
[changelog of DataLink](https://github.com/eclipse-basyx/basyx-datalink/blob/main/CHANGELOG.md).

## 3.24.0 (2026-12-22)

Chart 3.24.0 updates BaSyx DataLink to `0.3.0`.

## 3.23.0 (unreleased)

Chart 3.23.0 updates the BaSyx Go components to `1.1.8` and adds their
operation delegation authentication settings to the Submodel Repository, the AAS Repository and the AAS Environment, under
`<service>.general.delegation`. `authMode` selects whether a delegated
Operation receives the caller's token (`forward`, the default), a token
obtained with OAuth 2.0 Token Exchange (`exchange`) or no token (`none`). The
token exchange client secret comes from an existing Secret named in
`tokenExchange.existingSecret`, which the chart mounts as a file. The chart
rejects an inline `clientSecret` and a global `general.delegation`. Nothing
changes for releases that do not set these values. The settings need BaSyx Go
`1.1.8` or later; with an older image tag pinned, the service ignores them.

## 3.22.0 (2026-12-18)

Chart 3.22.0 updates BaSyx DataLink to `0.2.0`.

## 3.21.1 (2026-12-17)

Chart 3.21.1 updates the BaSyx Go components to `1.1.7`.

## 3.21.0 (2026-12-16)

Chart 3.21.0 runs the BaSyx Studio release 0.4.0 by default instead of the
moving `SNAPSHOT` tag, with `pullPolicy: IfNotPresent`. Studio's database has
no migrations since 0.4.0, so releases that ran `SNAPSHOT` can move to it. To
keep following main, set `basyxStudio.image.tag: SNAPSHOT` and
`basyxStudio.image.pullPolicy: Always`. Studio's `app.kubernetes.io/version`
label now shows the Studio image tag instead of the chart's `appVersion`.

New Studio, DataLink and BaSyx Go releases now open a pull request here once
their images are on Docker Hub, like the AAS Web UI's.

## 3.20.0 (2026-12-16)

Chart 3.20.0 adds [BaSyx DataLink](https://github.com/eclipse-basyx/basyx-datalink)
0.1.0 as the component `datalink`, off by default. DataLink runs the mappings
of AIMC 2.0 submodels and writes asset values to the AAS. The chart points it
at the release's AAS Environment, or its Submodel Repository, and at that
service's event feed where it is on. With an identity provider, DataLink's
admin API accepts the realm's tokens for the audience `datalink-admin`. With
the chart's Keycloak, the chart adds the realm roles `datalink-viewer`,
`datalink-operator` and `datalink-device`; with an external identity
provider, create them there. More than one replica share the AIMCs through Kubernetes
Leases.

With BaSyx Studio and login, the chart binds DataLink to Studio's derived
infrastructure as the `http` connection of the asset interfaces app. Studio
forwards the user's token, and the chart-managed Studio client gets an
audience mapper for `datalink-admin`, so its tokens now also carry that
audience. Turning DataLink off later leaves that mapper and the realm roles
in Keycloak; remove them there. See [BaSyx DataLink](README.md#basyx-datalink).

Releases without `datalink.enabled` render as before.

## 3.19.7 (2026-12-15)

Chart 3.19.7 updates the default AAS Web UI image to `v2-261215`.

## 3.19.6 (2026-12-10)

Chart 3.19.6 prepares the Catena-X example for the Eclipse Dataspace Connector
module of the AAS Web UI
([basyx-aas-web-ui#1286](https://github.com/eclipse-basyx/basyx-aas-web-ui/pull/1286)).
The chart's templates and defaults are unchanged.

`values/values.catena-x.example.yaml` sets the new EDC BFF variables:
`CX_EDC_ALLOWED_DATA_PLANE_ADDRESSES`, the management write and data push flags
(both `"false"`) and their empty role variables. It also sets
`nginx.ingress.kubernetes.io/proxy-read-timeout: "300"` on the Web UI Ingress,
as a data transfer through the BFF can take longer than the 60 seconds
ingress-nginx waits by default. The default Web UI image `v2-261209` predates
the module and ignores the new variables.

If you copied the Catena-X example, add these values to your copy before the
Web UI image is updated to a release with the EDC module. Without
`CX_EDC_ALLOWED_DATA_PLANE_ADDRESSES`, the CatenaXplorer can't load DTR
descriptors and Submodels anymore. Partner connectors need DSP `2025-1`, i.e.
tractusx-edc 0.11 or later. See
[CatenaXplorer EDC UI Settings](README.md#catenaxplorer-edc-ui-settings).

## 3.19.5 (2026-12-10)

Chart 3.19.5 updates the default AAS Web UI image to `v2-261209`.

## 3.19.4 (2026-12-09)

Chart 3.19.4 updates the default AAS Web UI image to `v2-261208`.

## 3.19.3 (2026-12-04)

Chart 3.19.3 updates the default BaSyx Go backend and Configuration Service
images to 1.1.6. Explicit image tags or digests continue to override the chart's
default application version.

BaSyx Go 1.1.6 migrates the database schema to `v1.2.4`. The migration rewrites
stored Property and Range values and drops columns that 1.1.5 still reads, so it
cannot run while older BaSyx Go pods use the database. It holds exclusive locks
on the Property and Range tables until it finishes. Rehearse it on a copy of the
database to size the maintenance window.

Before upgrading, check pinned images. If any `<service>.image.tag`,
`<service>.image.digest`, `configurationService.image.tag` or
`configurationService.image.digest` is set, move all of them to 1.1.6 in the
same upgrade. A backend left on 1.1.5 reads the dropped columns, and 1.1.6
backends do not start until a 1.1.6 Configuration Service has migrated the
schema. The same applies to BaSyx services outside this release that share a
database with it.

To upgrade:

1. Scale all BaSyx Go Deployments of the release to zero and wait until their
   pods have exited. Also stop BaSyx services outside this release that share
   the database, and wait until they have stopped.

   ```bash
   kubectl scale deployment \
     --kube-context custom-rke \
     -n basyx-custom \
     -l app.kubernetes.io/instance=basyx,app.kubernetes.io/name=basyx \
     --replicas=0
   kubectl wait pod \
     --kube-context custom-rke \
     -n basyx-custom \
     -l app.kubernetes.io/instance=basyx,app.kubernetes.io/name=basyx \
     --for=delete \
     --timeout=10m
   ```

2. Take a restorable backup of the release database and of every other
   database set in `<service>.database`. Rolling back after the migration
   requires restoring these backups.
3. The `pre-upgrade` hook migrates only the release database. Run the 1.1.6
   Configuration Service once against every other database set in
   `<service>.database`; see
   [Service-Specific PostgreSQL Databases](README.md#service-specific-postgresql-databases).
4. Run `helm upgrade`. The Configuration Service `pre-upgrade` hook migrates
   the release database before the new pods start.
5. Check that every Deployment runs its expected number of replicas.
   Deployments with autoscaling enabled stay at zero; scale them to one replica
   so the HorizontalPodAutoscaler takes over again.

If `configurationService.hook.enabled` is `false` or the job runs outside Helm,
run it after step 3 and before the services start. With Argo CD, the Sync hook
in wave `10` runs before the Deployments in wave `20`, but the old pods still
have to be scaled to zero first. Turn off automated sync with self-heal for the
application during the upgrade, otherwise Argo CD scales the Deployments back
up before the migration runs.

With ABAC enabled, 1.1.6 changes how temporal, cast, ordering and string
operators are evaluated. The chart's default policy does not use them, and the
`$contains` role checks in `values/values.catena-x.example.yaml` still match
the intended roles. Review custom policies that use `$timeCast` or
`$dateTimeCast`, `$sme#valueType`, `$strCast` of numbers, `$not`, or
`$contains`, `$starts-with` and `$ends-with` with `%` or `_` in a value. See the
[BaSyx Go 1.1.6](https://github.com/eclipse-basyx/basyx-go-components/releases/tag/v1.1.6)
release notes for all changes and the rules to review.

## 3.19.2 (2026-11-23)

Chart 3.19.2 updates the default BaSyx Go backend and Configuration Service
images to 1.1.5. Explicit image tags or digests continue to override the chart's
default application version.

With ABAC enabled, BaSyx Go 1.1.4 changed how ROUTE rules are matched. The
chart's default policy is not affected. Before upgrading, review the ROUTE
rules in custom policies (`abac.accessRules`, `<service>.abac.accessRules`,
and policies stored in the policy repository, including older versions that
may be activated again):

- A value containing `/` must be written as `%2F`, and a `%` inside a value as
  `%25`. An existing `%2F` or `%25` now means a slash or percent sign.
- Policies with ROUTE rules that contain any other `%`, `.` or `..` segments,
  empty segments, or leading or trailing whitespace no longer load. If such a
  policy is active in the policy repository, the service does not start; fix
  the policy and start once with `abac.policyFileImport: always`.
- Requests whose path contains `.` or `..` segments, empty segments or control
  characters are rejected with HTTP `400`.

See the [BaSyx Go 1.1.4](https://github.com/eclipse-basyx/basyx-go-components/releases/tag/v1.1.4)
and [1.1.5](https://github.com/eclipse-basyx/basyx-go-components/releases/tag/v1.1.5)
release notes for all changes.

## 3.19.1 (2026-11-13)

Chart 3.19.1 updates the default AAS Web UI image to `v2-261113`.

## 3.19.0 (2026-11-12)

Chart 3.19.0 uses BaSyx Go 1.1.3 by default. It adds the experimental MCP
endpoint of the AAS Environment as `aasEnvironment.mcp`; see
[AAS Environment MCP Endpoint](README.md#aas-environment-mcp-endpoint). MCP is disabled
by default, so existing deployments are unchanged except for the new `MCP_*`
variables with their defaults on the AAS Environment. When you enable it with
ABAC, the chart routes the endpoint's protected resource metadata, fails to
render if an issuer of the AAS Environment trust list has no audience, and the
Keycloak initialization prepares a chart-managed realm for MCP clients.

## 3.18.0 (2026-10-26)

Chart 3.18.0 adds `basyxStudio.proxy` for clusters whose pods reach external
hosts only through an HTTP proxy; see
[Studio outbound proxy](README.md#studio-outbound-proxy). It sets the proxy variables on
Studio and on the init container that downloads app packages. Existing values
render unchanged.

## 3.17.0 (2026-10-22)

Chart 3.17.0 extends `basyxStudio` for signed apps; see
[Studio apps](README.md#studio-apps). Existing values render unchanged.

- `basyxStudio.apps.url` accepts one origin per installation,
  `https://{installation}.apps.example.org`; the Ingress and the `HTTPRoute`
  route the wildcard host `*.apps.example.org`. `basyxStudio.apps.tls.secretName`
  gives the apps host a TLS Secret of its own.
- `basyxStudio.apps.trustedPublishers` renders Studio's trust store, or mounts
  an existing ConfigMap.
- `basyxStudio.apps.packages` installs managed packages: downloaded by an init
  container, or from an existing volume.
- `basyxStudio.infrastructures.derived.connections` and `.apps` add
  connections and app settings to the derived infrastructure.

## 3.16.1 (2026-10-20)

Chart 3.16.1 updates the default BaSyx Go backend and Configuration Service
images to 1.1.2. Explicit image tags or digests continue to override the chart's
default application version.

## 3.16.0 (2026-10-20)

Chart 3.16.0 adds BaSyx Studio as the optional `basyxStudio` component; see
[BaSyx Studio](README.md#basyx-studio). It is disabled by default, so existing
deployments are unchanged. `paths.basyxStudio` (`/studio`) is new; with
Keycloak and Studio enabled, the Keycloak initialization adds the client
`basyx-studio` to the realm.

## 3.15.3 (2026-10-13)

Chart 3.15.3 updates the default AAS Web UI image to `v2-261013`.

## 3.15.2 (2026-10-08)

Chart 3.15.2 stops listing disabled BaSyx services in the AAS Web UI
infrastructure. Previously, `aasWebGui.infrastructureConfig` passed every
component URL to the UI, so a disabled service such as `aasDiscovery` still
appeared and its requests failed. The chart now removes a component when its
service is disabled and its `baseUrl` still points at the chart-managed route.
Components that point at an external service or the AAS Environment are kept.
Overrides that only set a disabled component to `null` can be removed. See
[AAS Web UI](README.md#aas-web-ui).

## 3.15.1 (2026-10-08)

Chart 3.15.1 uses BaSyx Go 1.1.1 by default. BaSyx Go 1.1.1 applies one page size
policy to all paginated endpoints. The new `server.pagination.defaultLimit`
(default `100`) is used when a request omits `limit`, and
`server.pagination.maxLimit` (default `1000`) is the largest accepted `limit`;
larger values are rejected with HTTP `400`. The AAS Repository list endpoints no
longer return unbounded pages when `limit` is omitted. The value
`eventing.feed.maxPageSize` and its environment variable were removed; the REST
Event Feed uses the `server.pagination` values and ignores a leftover
`maxPageSize`. Clients that request a `limit` above `1000` must page with
cursors or you must raise `server.pagination.maxLimit`. See
[Server Values](README.md#server-runtime-values). The AAS Web UI image is updated to `v2-260924`.

## 3.15.0 (2026-09-28)

Chart 3.15.0 uses BaSyx Go 1.1.0 by default. It adds the `rebac` values for
experimental relationship-based access control and models all eventing settings,
including MQTT, Kafka, AMQP and the REST Event Feed. ReBAC and eventing stay
disabled by default. The BaSyx Configuration Service job migrates the database
schema before the updated services start. See
[Eventing Values](README.md#eventing-values) and [ReBAC Authorization](README.md#rebac-authorization).

## 3.14.0 (2026-09-17)

Adds optional Gateway API routing as an alternative to Ingress. Each service has a `<service>.httpRoute` block that renders an `HTTPRoute`, with parent Gateways set per service or in `gatewayApi.parentRefs`. Set `gatewayApi.gateway.enabled` to let the chart create its own `Gateway`; `gatewayApi.gateway.className` is then required. Ingress stays the default and HTTPRoutes are disabled by default. ([#100](https://github.com/eclipse-basyx/charts/pull/100))

## 3.13.0 (2026-09-17)

Adds `keycloak.initialization.extraClients`, `extraRoles` and `extraUsers`. Their entries are appended to the default clients, roles and users, so adding one entry no longer means copying the default lists. ([#103](https://github.com/eclipse-basyx/charts/pull/103))

## 3.12.2 (2026-09-15)

The Keycloak initialization Job now reads `users.json` from the Keycloak credentials Secret (`keycloak.secrets.name`) instead of the initialization ConfigMap. `keycloak.initialization.users` works as before. ([#106](https://github.com/eclipse-basyx/charts/pull/106))

## 3.12.1 (2026-09-10)

Updates the default BaSyx Go images to [1.0.12](https://github.com/eclipse-basyx/basyx-go-components/releases/tag/v1.0.12). The default AAS Web UI image is now `v2-260910`. ([#104](https://github.com/eclipse-basyx/charts/pull/104))

## 3.12.0 (2026-09-07)

Adds `keycloak.issuer` for an externally managed Keycloak or other OIDC provider. When set, it replaces the issuer derived from `host`, `paths.keycloak` and `keycloak.realm` in `OIDC_ISSUER`, the AAS Web UI configuration and the default ABAC trust list. `oidc.providers`, or `<service>.oidc.providers` for a single service, lists several trusted OIDC providers. `keycloak.webUiClientId` now defaults to empty and falls back to `keycloak.secrets.client.name`. ([#101](https://github.com/eclipse-basyx/charts/pull/101))

## 3.11.3 (2026-08-31)

Updates the default BaSyx Go images to [1.0.11](https://github.com/eclipse-basyx/basyx-go-components/releases/tag/v1.0.11). ([#99](https://github.com/eclipse-basyx/charts/pull/99))

## 3.11.2 (2026-08-29)

Updates the default BaSyx Go images to [1.0.10](https://github.com/eclipse-basyx/basyx-go-components/releases/tag/v1.0.10). ([#98](https://github.com/eclipse-basyx/charts/pull/98))

## 3.11.1 (2026-08-04)

Updates the default BaSyx Go images to [1.0.9](https://github.com/eclipse-basyx/basyx-go-components/releases/tag/v1.0.9). ([#96](https://github.com/eclipse-basyx/charts/pull/96))

## 3.11.0 (2026-08-01)

Adds `<service>.topologySpreadConstraints` to the BaSyx Go backend services, so replicas can be spread across nodes or zones. The list is empty by default. ([#95](https://github.com/eclipse-basyx/charts/pull/95))

## 3.10.1 (2026-08-01)

Updates the default BaSyx Go images to [1.0.8](https://github.com/eclipse-basyx/basyx-go-components/releases/tag/v1.0.8). The default AAS Web UI image is now `v2-260801`. ([#94](https://github.com/eclipse-basyx/charts/pull/94))

## 3.10.0 (2026-07-30)

Adds an optional HorizontalPodAutoscaler for each BaSyx Go backend service under `<service>.autoscaling`, disabled by default. It scales on CPU and optionally memory utilization, and it needs CPU requests and, for memory scaling, memory requests on the service. While it is enabled, the Deployment has no fixed replica count. Size `maxReplicas` so that all replicas fit the PostgreSQL connection limits. ([#93](https://github.com/eclipse-basyx/charts/pull/93))

## 3.9.0 (2026-07-30)

Updates the default BaSyx Go images to [1.0.7](https://github.com/eclipse-basyx/basyx-go-components/releases/tag/v1.0.7). Adds `database.reader` to send read traffic of the BaSyx Go services to the CloudNativePG read-only Service, an optional read-only Pooler (`database.reader.pooler`) or an external reader. Reader routing is disabled by default, and the Configuration Service and Keycloak always use the writer. A service with its own database override uses a reader only if it configures one itself. ([#92](https://github.com/eclipse-basyx/charts/pull/92))

## 3.8.0 (2026-07-30)

Adds optional Prometheus Operator `PodMonitor` resources for the managed PostgreSQL pods (`database.monitoring`) and the read-write Pooler (`database.pooler.monitoring`). Both are disabled by default. The chart does not install Prometheus Operator or its CRDs. ([#91](https://github.com/eclipse-basyx/charts/pull/91))

## 3.7.0 (2026-07-30)

Updates the default BaSyx Go images to [1.0.6](https://github.com/eclipse-basyx/basyx-go-components/releases/tag/v1.0.6). Adds an optional CloudNativePG read-write Pooler (`database.pooler`) that routes the BaSyx Go services through PgBouncer, while the Configuration Service and service-specific database overrides keep direct connections. The Pooler is disabled by default and is not rendered for external databases. Adds `telemetry.metricsExporter`, `telemetry.metricsExportInterval` and `telemetry.metricsExportTimeout` for OpenTelemetry metrics. ([#90](https://github.com/eclipse-basyx/charts/pull/90))

## 3.6.0 (2026-07-29)

Chart 3.6.0 changes the BaSyx Go per-pod PostgreSQL pool defaults from 500 open and idle connections to 50 open and 25 idle connections. This prevents a small number of replicas from exhausting a typical PostgreSQL connection budget, but workloads that relied on the previous limits can see more request queuing after the upgrade.

Review the aggregate connection budget and load-test the new limits before upgrading. To preserve the previous limits temporarily, set them explicitly:

```yaml
environment:
  common:
    POSTGRES_MAXOPENCONNECTIONS: 500
    POSTGRES_MAXIDLECONNECTIONS: 500
```

Only retain those values when PostgreSQL has enough memory and connection capacity for every replica, migration job, identity service, and operational client. Chart 3.6.0 uses BaSyx Go 1.0.5 by default because the idle-time setting and the documented zero-value and validation behavior require that release.

## 3.5.0 (2026-07-29)

Adds `argocd.enabled` for deployments through Argo CD, disabled by default. When enabled, the Configuration Service job runs as an Argo CD `Sync` hook in wave 10 (`configurationService.hook.argocd`) and the runtime Deployments get sync wave `argocd.runtimeSyncWave` (20). Without it, the rendered output is unchanged. ([#83](https://github.com/eclipse-basyx/charts/pull/83))

## 3.4.0 (2026-07-28)

Updates the default BaSyx Go images to [1.0.4](https://github.com/eclipse-basyx/basyx-go-components/releases/tag/v1.0.4). Adds `logging.format` and `logging.level` for all BaSyx Go services and a `telemetry` block for OpenTelemetry tracing to an existing Collector. OTLP headers can come from an existing Secret set in `telemetry.existingSecret`. The chart does not deploy an observability backend; `values/values.observability.example.yaml` shows how to connect to a Collector. ([#81](https://github.com/eclipse-basyx/charts/pull/81))

## 3.3.2 (2026-07-28)

The default `abac.accessRules` now allow anonymous `READ` on the `/description` endpoint of every service. Before, these routes were in the admin-only rule, so description requests without a token got `403`. If you override `abac.accessRules`, add the rule to your own policy. ([#82](https://github.com/eclipse-basyx/charts/pull/82))

## 3.3.1 (2026-07-24)

`ingress.className` and `ingress.annotations` now set the defaults for all ingress resources, and `<service>.ingress` can override them or drop an inherited annotation by setting it to `null`. The default `pathType` changed from `ImplementationSpecific` to `Prefix`. `tls.secretName` selects an existing TLS Secret for all ingress resources. The default AAS Web UI image changed to `66ff34d`. ([#80](https://github.com/eclipse-basyx/charts/pull/80))

## 3.3.0 (2026-07-22)

Updates the default BaSyx Go images to [1.0.3](https://github.com/eclipse-basyx/basyx-go-components/releases/tag/v1.0.3) and the AAS Web UI image to `v2-260721`. `database.type: external` connects BaSyx Go to an existing PostgreSQL database through `database.existingSecret` or `database.external`, and each backend service can override the connection in `<service>.database`. Adds upload and AASX package limits under `general`; `general.uploadMaxSizeBytes` now defaults to 134217728 (128 MiB) instead of 0. Also adds `aasWebGui.secretEnvironment` and `aasWebGui.existingSecretEnvironment` and a Catena-X example in `values/values.catena-x.example.yaml`. ([#78](https://github.com/eclipse-basyx/charts/pull/78))

## 3.2.0 (2026-07-13)

Updates the default BaSyx Go images to [1.0.2](https://github.com/eclipse-basyx/basyx-go-components/releases/tag/v1.0.2) and the AAS Web UI image to `v2-260707`. Adds the `server` block for HTTP server timeouts (`readHeaderTimeoutSeconds`, `readTimeoutSeconds`, `writeTimeoutSeconds`, `idleTimeoutSeconds`, `shutdownTimeoutSeconds`), with per-service overrides in `<service>.server`. ([#77](https://github.com/eclipse-basyx/charts/pull/77))

## 3.1.0 (2026-07-06)

Adds the BaSyx Go DPP API service as `dppApi`, with image `eclipsebasyx/dppapi-go` and path `/dpp-api`. It is disabled by default; set `dppApi.enabled: true` to deploy it. ([#74](https://github.com/eclipse-basyx/charts/pull/74))

## 3.0.1 (2026-07-03)

Updates the default BaSyx Go images to [1.0.1](https://github.com/eclipse-basyx/basyx-go-components/releases/tag/v1.0.1). ([#73](https://github.com/eclipse-basyx/charts/pull/73))

## 3.0.0 (2026-07-02)

First release of the chart for BaSyx Go, with default images [1.0.0](https://github.com/eclipse-basyx/basyx-go-components/releases/tag/v1.0.0). It replaces the `aas-basyx-v2-full` 2.x chart for BaSyx Java, and values files of that chart do not apply. It deploys the BaSyx Go services, the AAS Web UI, a CloudNativePG PostgreSQL cluster with the Configuration Service job and, optionally, Keycloak and ABAC; the default Keycloak passwords under `keycloak.secrets` are `changeit`, so set your own. Release candidates 3.0.0-rc.1 to 3.0.0-rc.3 came before it. ([#71](https://github.com/eclipse-basyx/charts/pull/71))
