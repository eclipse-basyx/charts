Install the Helm unittest plugin once:

```bash
helm plugin install https://github.com/helm-unittest/helm-unittest --verify=false
```

Run the chart tests with:

```bash
helm unittest .
```

The suites cover stable chart contracts such as:

- default ABAC config and derived trust list
- ABAC enablement, disablement and legacy override compatibility
- precedence of service-local ABAC overrides over global defaults
- ABAC mounts and rollout checksum annotations in backend deployments
- optional AAS Environment deployment, ingress and ABAC wiring
- optional DPP API deployment, ingress and ABAC wiring
- Catena-X example values and marker-based ABAC wiring
- common OIDC and ingress configuration
- Web UI infrastructure pruning of disabled chart-managed components
- structured logging, optional OTLP traces and metrics, telemetry Secret wiring, and CloudNativePG PodMonitors
- additional custom CA certificate mounts and trust-store wiring
- runtime `helm test` hook for custom CA mount checks
- service account helper behavior
- operation delegation authentication: service-local env, client secret mount from an existing Secret, and rejection of inline secrets
- digest-aware image rendering
- schema validation for required values and basic formats
- managed PostgreSQL storage, WAL, resources, scheduling and parameters
- optional CloudNativePG read-write and read-only Pooler rendering, reader routing, and monitoring
- optional CPU and memory HorizontalPodAutoscalers for every shared BaSyx Go backend deployment
- shared per-pod PostgreSQL pool defaults and Configuration Service propagation
- keycloak init resources and a runtime `helm test` realm check
- Gateway API HTTPRoute rendering, parentRefs precedence and fail-fast validation
- optional self-managed Gateway rendering, className validation and derived HTTPRoute parentRefs
- optional BaSyx Studio deployment, derived infrastructure, Keycloak client, Ingress and HTTPRoute, and Secret handling
- a Studio data key that GitOps renders (Argo CD) cannot generate or replace
- Studio apps: one origin per installation with wildcard routing and TLS, the trust store of signed apps, managed packages downloaded by an init container or mounted, and connections and app settings on the derived infrastructure
- the Studio outbound proxy: proxy variables on Studio and the package download init container, and none without `basyxStudio.proxy`
- the experimental AAS Environment MCP endpoint: `MCP_*` variables, the protected resource metadata route on the Ingress and the HTTPRoute, the trust list audience check and the Keycloak realm preparation for MCP clients
