{{/*
Expand the name of the chart.
*/}}
{{- define "basyx.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
If release name contains chart name it will be used as a full name.
*/}}
{{- define "basyx.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Return the configured OIDC issuer. An explicit issuer supports externally
managed identity providers; otherwise preserve the chart-managed Keycloak URL.
*/}}
{{- define "basyx.oidcIssuer" -}}
{{- if .Values.keycloak.issuer -}}
{{- .Values.keycloak.issuer -}}
{{- else -}}
{{- include "basyx.keycloakManagedIssuer" . -}}
{{- end -}}
{{- end }}

{{/*
Issuer of the realm in the chart-managed Keycloak, derived from host,
paths.keycloak and realm, independent of keycloak.issuer.
*/}}
{{- define "basyx.keycloakManagedIssuer" -}}
{{- printf "https://%s%s/realms/%s" .Values.host .Values.paths.keycloak .Values.keycloak.realm -}}
{{- end }}

{{/* Preserve the legacy client name unless an explicit UI client ID is set. */}}
{{- define "basyx.webUiClientId" -}}
{{- .Values.keycloak.webUiClientId | default .Values.keycloak.secrets.client.name -}}
{{- end }}

{{/*
The protocol mappers of the chart-managed Web UI client, as a JSON list. Like
the initialization Job, it reads clients and then extraClients, so a mapper
declared again under the same name comes later and wins.
*/}}
{{- define "basyx.webUiClientProtocolMappers" -}}
{{- $root := . -}}
{{- $mappers := list -}}
{{- $webUiClientId := include "basyx.webUiClientId" . -}}
{{- range (concat (.Values.keycloak.initialization.clients | default list) (.Values.keycloak.initialization.extraClients | default list)) -}}
{{- if eq (tpl (toString .clientId) $root) $webUiClientId -}}
{{- $mappers = concat $mappers (.protocolMappers | default list) -}}
{{- end -}}
{{- end -}}
{{- toJson $mappers -}}
{{- end }}

{{- define "basyx-keycloak.fullname" -}}
{{- printf "%s-keycloak" (include "basyx.fullname" .) | trunc 63 | trimSuffix "-" }}
{{- end }}

{{- define "basyx-keycloakInit.fullname" -}}
{{- printf "%s-keycloak-init" (include "basyx.fullname" .) | trunc 63 | trimSuffix "-" }}
{{- end }}

{{- define "basyx-keycloakInit.configName" -}}
{{- printf "%s-config" (include "basyx-keycloakInit.fullname" .) | trunc 63 | trimSuffix "-" }}
{{- end }}

{{- define "basyx-keycloakInit.scriptName" -}}
{{- printf "%s-script" (include "basyx-keycloakInit.fullname" .) | trunc 63 | trimSuffix "-" }}
{{- end }}

{{- define "basyx-aasRegistry.fullname" -}}
{{- printf "%s-aas-registry" (include "basyx.fullname" .) | trunc 63 | trimSuffix "-" }}
{{- end }}

{{- define "basyx-digitalTwinRegistry.fullname" -}}
{{- printf "%s-digital-twin-registry" (include "basyx.fullname" .) | trunc 63 | trimSuffix "-" }}
{{- end }}

{{- define "basyx-aasRepository.fullname" -}}
{{- printf "%s-aas-repository" (include "basyx.fullname" .) | trunc 63 | trimSuffix "-" }}
{{- end }}

{{- define "basyx-aasEnvironment.fullname" -}}
{{- printf "%s-aas-environment" (include "basyx.fullname" .) | trunc 63 | trimSuffix "-" }}
{{- end }}

{{- define "basyx-dppApi.fullname" -}}
{{- printf "%s-dpp-api" (include "basyx.fullname" .) | trunc 63 | trimSuffix "-" }}
{{- end }}

{{- define "basyx-cdRepository.fullname" -}}
{{- printf "%s-cd-repository" (include "basyx.fullname" .) | trunc 63 | trimSuffix "-" }}
{{- end }}

{{- define "basyx-companyLookup.fullname" -}}
{{- printf "%s-company-lookup" (include "basyx.fullname" .) | trunc 63 | trimSuffix "-" }}
{{- end }}

{{- define "basyx-submodelRepository.fullname" -}}
{{- printf "%s-submodel-repository" (include "basyx.fullname" .) | trunc 63 | trimSuffix "-" }}
{{- end }}

{{- define "basyx-submodelRegistry.fullname" -}}
{{- printf "%s-submodel-registry" (include "basyx.fullname" .) | trunc 63 | trimSuffix "-" }}
{{- end }}

{{- define "basyx-aasDiscovery.fullname" -}}
{{- printf "%s-aas-discovery" (include "basyx.fullname" .) | trunc 63 | trimSuffix "-" }}
{{- end }}

 {{- define "basyx-aasWebGui.fullname" -}}
{{- printf "%s-aas-web-ui" (include "basyx.fullname" .) | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "basyx.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Render an image reference, preferring digest over tag when provided.
*/}}
{{- define "basyx.image" -}}
{{- if .image.digest -}}
{{- printf "%s@%s" .image.repository .image.digest -}}
{{- else -}}
{{- printf "%s:%v" .image.repository (.image.tag | default .root.Chart.AppVersion) -}}
{{- end -}}
{{- end }}

{{/*
Render scalar config values. Large numeric YAML values may arrive as float64;
format them without scientific notation so environment variables stay valid.
*/}}
{{- define "basyx.configValue" -}}
{{- if kindIs "float64" .value -}}
{{- printf "%.0f" .value -}}
{{- else -}}
{{- tpl (print .value) .root -}}
{{- end -}}
{{- end }}

{{/*
Render a common config entry unless the raw environment map explicitly overrides it.
*/}}
{{- define "basyx.commonConfig.entry" -}}
{{- if not (hasKey .common .name) }}
{{ .name }}: {{ include "basyx.configValue" (dict "root" .root "value" .value) | quote }}
{{- end }}
{{- end }}

{{/*
Render a comma-separated common config entry from a list.
*/}}
{{- define "basyx.commonConfig.listEntry" -}}
{{- if not (hasKey .common .name) }}
{{ .name }}: {{ join "," (default (list) .value) | quote }}
{{- end }}
{{- end }}

{{/*
Render a service-local runtime env entry when the structured service config
explicitly sets it. The raw service environment map remains the escape hatch
and takes precedence.
*/}}
{{- define "basyx.serviceRuntimeEnv.entry" -}}
{{- if and (hasKey .config .key) (not (hasKey .environment .name)) }}
- name: {{ .name }}
  value: {{ include "basyx.configValue" (dict "root" .root "value" (get .config .key)) | quote }}
{{- end }}
{{- end }}

{{/*
Render a service-local runtime env entry from a list.
*/}}
{{- define "basyx.serviceRuntimeEnv.listEntry" -}}
{{- if and (hasKey .config .key) (not (hasKey .environment .name)) }}
- name: {{ .name }}
  value: {{ join "," (default (list) (get .config .key)) | quote }}
{{- end }}
{{- end }}

{{/*
Render structured BaSyx runtime configuration as environment variables.
The environment.common map remains the escape hatch and takes precedence.
*/}}
{{- define "basyx.commonConfig.runtimeEnv" -}}
{{- $root := . -}}
{{- $common := .Values.environment.common | default dict -}}
{{- $logging := .Values.logging | default dict -}}
{{- $telemetry := .Values.telemetry | default dict -}}
{{- $general := .Values.general | default dict -}}
{{- $server := .Values.server | default dict -}}
{{- $history := .Values.history | default dict -}}
{{- $evidence := dig "evidence" (dict) $history -}}
{{- $signing := dig "signing" (dict) $evidence -}}
{{- $integrityAnchor := dig "integrityAnchor" (dict) $history -}}
{{- $eventing := .Values.eventing | default dict -}}
{{- $abac := .Values.abac | default dict -}}
{{- if hasKey $general "delegation" }}
{{- fail "general.delegation is service-local: set it under submodelRepository.general.delegation, aasRepository.general.delegation or aasEnvironment.general.delegation" }}
{{- end }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "LOGGING_FORMAT" "value" (dig "format" "text" $logging)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "LOGGING_LEVEL" "value" (dig "level" "info" $logging)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "OTEL_TRACES_EXPORTER" "value" (dig "tracesExporter" "none" $telemetry)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "OTEL_METRICS_EXPORTER" "value" (dig "metricsExporter" "none" $telemetry)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "OTEL_EXPORTER_OTLP_ENDPOINT" "value" (dig "endpoint" "" $telemetry)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "OTEL_EXPORTER_OTLP_PROTOCOL" "value" (dig "protocol" "http/protobuf" $telemetry)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "OTEL_METRIC_EXPORT_INTERVAL" "value" (dig "metricsExportInterval" "" $telemetry)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "OTEL_METRIC_EXPORT_TIMEOUT" "value" (dig "metricsExportTimeout" "" $telemetry)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "OTEL_RESOURCE_ATTRIBUTES" "value" (dig "resourceAttributes" "" $telemetry)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "OTEL_TRACES_SAMPLER" "value" (dig "tracesSampler" "parentbased_always_on" $telemetry)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "OTEL_TRACES_SAMPLER_ARG" "value" (dig "tracesSamplerArg" "" $telemetry)) }}
{{- include "basyx.commonConfig.listEntry" (dict "common" $common "name" "OTEL_PROPAGATORS" "value" (dig "propagators" (list "tracecontext" "baggage") $telemetry)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "GENERAL_ENABLEIMPLICITCASTS" "value" (dig "enableImplicitCasts" true $general)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "GENERAL_ENABLEDESCRIPTORDEBUG" "value" (dig "enableDescriptorDebug" false $general)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "GENERAL_DISCOVERYINTEGRATION" "value" (dig "discoveryIntegration" false $general)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "GENERAL_ENABLECUSTOMMIDDLEWAREHEADERINJECTION" "value" (dig "enableCustomMiddlewareHeaderInjection" false $general)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "GENERAL_SUPPORTSSINGULARSUPPLEMENTALSEMANTICID" "value" (dig "supportsSingularSupplementalSemanticId" false $general)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "GENERAL_AASREGISTRYINTEGRATION" "value" (dig "aasRegistryIntegration" false $general)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "GENERAL_SUBMODELREGISTRYINTEGRATION" "value" (dig "submodelRegistryIntegration" false $general)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "GENERAL_EXTERNALURL" "value" (dig "externalUrl" "" $general)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "GENERAL_TRUSTPROXYHEADERS" "value" (dig "trustProxyHeaders" false $general)) }}
{{- include "basyx.commonConfig.listEntry" (dict "common" $common "name" "GENERAL_TRUSTEDPROXYCIDRS" "value" (dig "trustedProxyCIDRs" (list) $general)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "GENERAL_UPLOADMAXSIZEBYTES" "value" (dig "uploadMaxSizeBytes" 134217728 $general)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "GENERAL_DELEGATEDOPERATIONRESPONSEMAXSIZEBYTES" "value" (dig "delegatedOperationResponseMaxSizeBytes" 1048576 $general)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "GENERAL_AASXMAXPARTCOUNT" "value" (dig "aasxMaxPartCount" 10000 $general)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "GENERAL_AASXMAXOPCMETADATASIZEBYTES" "value" (dig "aasxMaxOPCMetadataSizeBytes" 16777216 $general)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "GENERAL_AASXMAXPARTEXPANDEDSIZEBYTES" "value" (dig "aasxMaxPartExpandedSizeBytes" 134217728 $general)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "GENERAL_AASXMAXTOTALEXPANDEDSIZEBYTES" "value" (dig "aasxMaxTotalExpandedSizeBytes" 134217728 $general)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "GENERAL_AASXMAXTHUMBNAILSIZEBYTES" "value" (dig "aasxMaxThumbnailSizeBytes" 16777216 $general)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "GENERAL_BULK_BATCH_LIMIT" "value" (dig "bulkBatchLimit" 1000 $general)) }}
{{- include "basyx.commonConfig.listEntry" (dict "common" $common "name" "GENERAL_AAS_PRECONFIG_PATHS" "value" (dig "aasPreconfigPaths" (list) $general)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "SERVER_READ_HEADER_TIMEOUT_SECONDS" "value" (dig "readHeaderTimeoutSeconds" 15 $server)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "SERVER_READ_TIMEOUT_SECONDS" "value" (dig "readTimeoutSeconds" 300 $server)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "SERVER_WRITE_TIMEOUT_SECONDS" "value" (dig "writeTimeoutSeconds" 300 $server)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "SERVER_IDLE_TIMEOUT_SECONDS" "value" (dig "idleTimeoutSeconds" 60 $server)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "SERVER_SHUTDOWN_TIMEOUT_SECONDS" "value" (dig "shutdownTimeoutSeconds" 10 $server)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "SERVER_PAGINATION_DEFAULT_LIMIT" "value" (dig "pagination" "defaultLimit" 100 $server)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "SERVER_PAGINATION_MAX_LIMIT" "value" (dig "pagination" "maxLimit" 1000 $server)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "ABAC_POLICY_FILE_IMPORT" "value" (dig "policyFileImport" "" $abac)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "ABAC_POLICY_SCOPE" "value" (dig "policyScope" "" $abac)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "ABAC_MANAGEMENT_API_ENABLED" "value" (dig "managementApi" "enabled" false $abac)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "BASYX_HISTORY_MODE" "value" (dig "mode" "off" $history)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "BASYX_HISTORY_RETENTION_DAYS" "value" (dig "retentionDays" 0 $history)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "BASYX_HISTORY_FULL_SNAPSHOT_INTERVAL" "value" (dig "fullSnapshotInterval" 1 $history)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "BASYX_HISTORY_IMMUTABILITY" "value" (dig "immutability" "none" $history)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "BASYX_AUDIT_IDENTITY_MODE" "value" (dig "auditIdentityMode" "none" $history)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "BASYX_HISTORY_EVIDENCE_ENABLED" "value" (dig "enabled" false $evidence)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "BASYX_HISTORY_EVIDENCE_PROVIDER" "value" (dig "provider" "none" $evidence)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "BASYX_HISTORY_EVIDENCE_BUCKET" "value" (dig "bucket" "" $evidence)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "BASYX_HISTORY_EVIDENCE_PREFIX" "value" (dig "prefix" "basyx-history-evidence" $evidence)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "BASYX_HISTORY_EVIDENCE_REGION" "value" (dig "region" "us-east-1" $evidence)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "BASYX_HISTORY_EVIDENCE_ENDPOINT" "value" (dig "endpoint" "" $evidence)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "BASYX_HISTORY_EVIDENCE_ACCESS_KEY_ID" "value" (dig "accessKeyId" "" $evidence)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "BASYX_HISTORY_EVIDENCE_SECRET_ACCESS_KEY" "value" (dig "secretAccessKey" "" $evidence)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "BASYX_HISTORY_EVIDENCE_PATH_STYLE" "value" (dig "pathStyle" false $evidence)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "BASYX_HISTORY_EVIDENCE_RETENTION_MODE" "value" (dig "retentionMode" "" $evidence)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "BASYX_HISTORY_EVIDENCE_RETENTION_DAYS" "value" (dig "retentionDays" 0 $evidence)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "BASYX_HISTORY_EVIDENCE_WRITE_TIMEOUT_SECONDS" "value" (dig "writeTimeoutSeconds" 10 $evidence)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "BASYX_HISTORY_EVIDENCE_SIGNING_PRIVATE_KEY_PATH" "value" (dig "privateKeyPath" "" $signing)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "BASYX_HISTORY_EVIDENCE_SIGNING_PUBLIC_KEY_PATH" "value" (dig "publicKeyPath" "" $signing)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "BASYX_HISTORY_EVIDENCE_SIGNING_REQUIRED" "value" (dig "required" false $signing)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "BASYX_HISTORY_INTEGRITY_ANCHOR_PROVIDER" "value" (dig "provider" "none" $integrityAnchor)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "BASYX_EVENTING_ENABLED" "value" (dig "enabled" false $eventing)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "BASYX_EVENTING_FORMAT" "value" (dig "format" "cloudevents" $eventing)) }}
{{- include "basyx.commonConfig.listEntry" (dict "common" $common "name" "BASYX_EVENTING_SINKS" "value" (dig "sinks" (list) $eventing)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "BASYX_EVENTING_OUTBOX_ENABLED" "value" (dig "outboxEnabled" false $eventing)) }}
{{- include "basyx.commonConfig.entry" (dict "root" $root "common" $common "name" "BASYX_EVENTING_TOPIC_PREFIX" "value" (dig "topicPrefix" "basyx" $eventing)) }}
{{- include "basyx.runtimeEnv.sectionEntries" (dict "root" $root "values" .Values "overrides" $common "container" false) }}
{{- end }}

{{/*
Render service-local BaSyx runtime overrides as explicit container env values.
*/}}
{{- define "basyx.serviceRuntimeEnv" -}}
{{- $root := .root -}}
{{- $values := .values | default dict -}}
{{- $environment := $values.environment | default dict -}}
{{- $general := $values.general | default dict -}}
{{- $server := $values.server | default dict -}}
{{- $serverPagination := $server.pagination | default dict -}}
{{- $history := $values.history | default dict -}}
{{- $evidence := $history.evidence | default dict -}}
{{- $signing := $evidence.signing | default dict -}}
{{- $integrityAnchor := $history.integrityAnchor | default dict -}}
{{- $eventing := $values.eventing | default dict -}}
{{- $abac := $values.abac | default dict -}}
{{- $abacManagementApi := $abac.managementApi | default dict -}}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $general "key" "enableImplicitCasts" "name" "GENERAL_ENABLEIMPLICITCASTS") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $general "key" "enableDescriptorDebug" "name" "GENERAL_ENABLEDESCRIPTORDEBUG") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $general "key" "discoveryIntegration" "name" "GENERAL_DISCOVERYINTEGRATION") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $general "key" "enableCustomMiddlewareHeaderInjection" "name" "GENERAL_ENABLECUSTOMMIDDLEWAREHEADERINJECTION") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $general "key" "supportsSingularSupplementalSemanticId" "name" "GENERAL_SUPPORTSSINGULARSUPPLEMENTALSEMANTICID") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $general "key" "aasRegistryIntegration" "name" "GENERAL_AASREGISTRYINTEGRATION") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $general "key" "submodelRegistryIntegration" "name" "GENERAL_SUBMODELREGISTRYINTEGRATION") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $general "key" "externalUrl" "name" "GENERAL_EXTERNALURL") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $general "key" "trustProxyHeaders" "name" "GENERAL_TRUSTPROXYHEADERS") }}
{{- include "basyx.serviceRuntimeEnv.listEntry" (dict "environment" $environment "config" $general "key" "trustedProxyCIDRs" "name" "GENERAL_TRUSTEDPROXYCIDRS") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $general "key" "uploadMaxSizeBytes" "name" "GENERAL_UPLOADMAXSIZEBYTES") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $general "key" "delegatedOperationResponseMaxSizeBytes" "name" "GENERAL_DELEGATEDOPERATIONRESPONSEMAXSIZEBYTES") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $general "key" "aasxMaxPartCount" "name" "GENERAL_AASXMAXPARTCOUNT") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $general "key" "aasxMaxOPCMetadataSizeBytes" "name" "GENERAL_AASXMAXOPCMETADATASIZEBYTES") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $general "key" "aasxMaxPartExpandedSizeBytes" "name" "GENERAL_AASXMAXPARTEXPANDEDSIZEBYTES") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $general "key" "aasxMaxTotalExpandedSizeBytes" "name" "GENERAL_AASXMAXTOTALEXPANDEDSIZEBYTES") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $general "key" "aasxMaxThumbnailSizeBytes" "name" "GENERAL_AASXMAXTHUMBNAILSIZEBYTES") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $general "key" "bulkBatchLimit" "name" "GENERAL_BULK_BATCH_LIMIT") }}
{{- include "basyx.serviceRuntimeEnv.listEntry" (dict "environment" $environment "config" $general "key" "aasPreconfigPaths" "name" "GENERAL_AAS_PRECONFIG_PATHS") }}
{{- include "basyx.delegation.env" (dict "root" $root "environment" $environment "general" $general) }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $server "key" "readHeaderTimeoutSeconds" "name" "SERVER_READ_HEADER_TIMEOUT_SECONDS") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $server "key" "readTimeoutSeconds" "name" "SERVER_READ_TIMEOUT_SECONDS") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $server "key" "writeTimeoutSeconds" "name" "SERVER_WRITE_TIMEOUT_SECONDS") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $server "key" "idleTimeoutSeconds" "name" "SERVER_IDLE_TIMEOUT_SECONDS") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $server "key" "shutdownTimeoutSeconds" "name" "SERVER_SHUTDOWN_TIMEOUT_SECONDS") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $serverPagination "key" "defaultLimit" "name" "SERVER_PAGINATION_DEFAULT_LIMIT") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $serverPagination "key" "maxLimit" "name" "SERVER_PAGINATION_MAX_LIMIT") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $abac "key" "policyFileImport" "name" "ABAC_POLICY_FILE_IMPORT") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $abac "key" "policyScope" "name" "ABAC_POLICY_SCOPE") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $abacManagementApi "key" "enabled" "name" "ABAC_MANAGEMENT_API_ENABLED") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $history "key" "mode" "name" "BASYX_HISTORY_MODE") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $history "key" "retentionDays" "name" "BASYX_HISTORY_RETENTION_DAYS") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $history "key" "fullSnapshotInterval" "name" "BASYX_HISTORY_FULL_SNAPSHOT_INTERVAL") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $history "key" "immutability" "name" "BASYX_HISTORY_IMMUTABILITY") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $history "key" "auditIdentityMode" "name" "BASYX_AUDIT_IDENTITY_MODE") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $evidence "key" "enabled" "name" "BASYX_HISTORY_EVIDENCE_ENABLED") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $evidence "key" "provider" "name" "BASYX_HISTORY_EVIDENCE_PROVIDER") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $evidence "key" "bucket" "name" "BASYX_HISTORY_EVIDENCE_BUCKET") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $evidence "key" "prefix" "name" "BASYX_HISTORY_EVIDENCE_PREFIX") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $evidence "key" "region" "name" "BASYX_HISTORY_EVIDENCE_REGION") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $evidence "key" "endpoint" "name" "BASYX_HISTORY_EVIDENCE_ENDPOINT") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $evidence "key" "accessKeyId" "name" "BASYX_HISTORY_EVIDENCE_ACCESS_KEY_ID") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $evidence "key" "secretAccessKey" "name" "BASYX_HISTORY_EVIDENCE_SECRET_ACCESS_KEY") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $evidence "key" "pathStyle" "name" "BASYX_HISTORY_EVIDENCE_PATH_STYLE") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $evidence "key" "retentionMode" "name" "BASYX_HISTORY_EVIDENCE_RETENTION_MODE") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $evidence "key" "retentionDays" "name" "BASYX_HISTORY_EVIDENCE_RETENTION_DAYS") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $evidence "key" "writeTimeoutSeconds" "name" "BASYX_HISTORY_EVIDENCE_WRITE_TIMEOUT_SECONDS") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $signing "key" "privateKeyPath" "name" "BASYX_HISTORY_EVIDENCE_SIGNING_PRIVATE_KEY_PATH") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $signing "key" "publicKeyPath" "name" "BASYX_HISTORY_EVIDENCE_SIGNING_PUBLIC_KEY_PATH") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $signing "key" "required" "name" "BASYX_HISTORY_EVIDENCE_SIGNING_REQUIRED") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $integrityAnchor "key" "provider" "name" "BASYX_HISTORY_INTEGRITY_ANCHOR_PROVIDER") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $eventing "key" "enabled" "name" "BASYX_EVENTING_ENABLED") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $eventing "key" "format" "name" "BASYX_EVENTING_FORMAT") }}
{{- include "basyx.serviceRuntimeEnv.listEntry" (dict "environment" $environment "config" $eventing "key" "sinks" "name" "BASYX_EVENTING_SINKS") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $eventing "key" "outboxEnabled" "name" "BASYX_EVENTING_OUTBOX_ENABLED") }}
{{- include "basyx.serviceRuntimeEnv.entry" (dict "root" $root "environment" $environment "config" $eventing "key" "topicPrefix" "name" "BASYX_EVENTING_TOPIC_PREFIX") }}
{{- $mqttClientIdFallback := include "basyx.eventing.mqttClientIdFallback" (dict "root" $root "values" $values) -}}
{{- $sectionOverrides := $environment -}}
{{- if $mqttClientIdFallback -}}
{{- $sectionOverrides = merge (dict "BASYX_EVENTING_MQTT_CLIENT_ID" "") $environment -}}
{{- end }}
{{- include "basyx.runtimeEnv.sectionEntries" (dict "root" $root "values" $values "overrides" $sectionOverrides "container" true) }}
{{- if $mqttClientIdFallback }}
- name: BASYX_EVENTING_MQTT_CLIENT_ID
  valueFrom:
    fieldRef:
      fieldPath: metadata.name
{{- end }}
{{- end }}

{{/*
Nested BaSyx runtime sections and the environment variables of their keys.
Only keys present in the values are rendered, so values.yaml holds the defaults.
*/}}
{{- define "basyx.runtimeEnv.sectionMappings" -}}
- path: [eventing]
  env:
    sourceBaseUrl: BASYX_EVENTING_SOURCE_BASE_URL
    schemaBaseUrl: BASYX_EVENTING_SCHEMA_BASE_URL
- path: [eventing, mqtt]
  env:
    broker: BASYX_EVENTING_MQTT_BROKER
    clientId: BASYX_EVENTING_MQTT_CLIENT_ID
    sinkId: BASYX_EVENTING_MQTT_SINK_ID
    qos: BASYX_EVENTING_MQTT_QOS
    retained: BASYX_EVENTING_MQTT_RETAINED
    username: BASYX_EVENTING_MQTT_USERNAME
    password: BASYX_EVENTING_MQTT_PASSWORD
    usernameFile: BASYX_EVENTING_MQTT_USERNAME_FILE
    passwordFile: BASYX_EVENTING_MQTT_PASSWORD_FILE
    caFile: BASYX_EVENTING_MQTT_CA_FILE
    certificateFile: BASYX_EVENTING_MQTT_CERTIFICATE_FILE
    keyFile: BASYX_EVENTING_MQTT_KEY_FILE
- path: [eventing, kafka]
  env:
    brokers: BASYX_EVENTING_KAFKA_BROKERS
    topic: BASYX_EVENTING_KAFKA_TOPIC
    sinkId: BASYX_EVENTING_KAFKA_SINK_ID
    clientId: BASYX_EVENTING_KAFKA_CLIENT_ID
    producerBatchMaxBytes: BASYX_EVENTING_KAFKA_PRODUCER_BATCH_MAX_BYTES
    tlsEnabled: BASYX_EVENTING_KAFKA_TLS_ENABLED
    caFile: BASYX_EVENTING_KAFKA_CA_FILE
    certificateFile: BASYX_EVENTING_KAFKA_CERTIFICATE_FILE
    keyFile: BASYX_EVENTING_KAFKA_KEY_FILE
    saslMechanism: BASYX_EVENTING_KAFKA_SASL_MECHANISM
    username: BASYX_EVENTING_KAFKA_USERNAME
    password: BASYX_EVENTING_KAFKA_PASSWORD
    usernameFile: BASYX_EVENTING_KAFKA_USERNAME_FILE
    passwordFile: BASYX_EVENTING_KAFKA_PASSWORD_FILE
- path: [eventing, amqp]
  env:
    broker: BASYX_EVENTING_AMQP_BROKER
    address: BASYX_EVENTING_AMQP_ADDRESS
    sinkId: BASYX_EVENTING_AMQP_SINK_ID
    hostName: BASYX_EVENTING_AMQP_HOST_NAME
    username: BASYX_EVENTING_AMQP_USERNAME
    password: BASYX_EVENTING_AMQP_PASSWORD
    usernameFile: BASYX_EVENTING_AMQP_USERNAME_FILE
    passwordFile: BASYX_EVENTING_AMQP_PASSWORD_FILE
    caFile: BASYX_EVENTING_AMQP_CA_FILE
    certificateFile: BASYX_EVENTING_AMQP_CERTIFICATE_FILE
    keyFile: BASYX_EVENTING_AMQP_KEY_FILE
- path: [eventing, feed]
  env:
    enabled: BASYX_EVENTING_FEED_ENABLED
    maxAgeDays: BASYX_EVENTING_FEED_MAX_AGE_DAYS
    hardDeleteGraceDays: BASYX_EVENTING_FEED_HARD_DELETE_GRACE_DAYS
    sourceBaseUrl: BASYX_EVENTING_FEED_SOURCE_BASE_URL
    schemaBaseUrl: BASYX_EVENTING_FEED_SCHEMA_BASE_URL
    cleanupIntervalHours: BASYX_EVENTING_FEED_CLEANUP_INTERVAL_HOURS
    publishIntervalMillis: BASYX_EVENTING_FEED_PUBLISH_INTERVAL_MILLIS
- path: [rebac]
  env:
    enabled: REBAC_ENABLED
    subjectClaim: REBAC_SUBJECT_CLAIM
    groupClaim: REBAC_GROUP_CLAIM
    administrators: REBAC_ADMINISTRATORS
- path: [mcp]
  env:
    enabled: MCP_ENABLED
    path: MCP_PATH
    writesEnabled: MCP_WRITESENABLED
    maxResultBytes: MCP_MAXRESULTBYTES
{{- end }}

{{/*
Resolve a nested runtime section of a values map as YAML; missing sections
resolve to an empty map.
*/}}
{{- define "basyx.runtimeEnv.lookupSection" -}}
{{- $config := .values | default dict -}}
{{- range $segment := .path }}
{{- $config = get $config $segment | default dict -}}
{{- end }}
{{- toYaml $config -}}
{{- end }}

{{/*
Resolve the effective value of a runtime setting for a backend service with
the precedence of the rendered environment: raw service environment,
structured service value, raw environment.common, structured global value.
Scalars are rendered like the emitted environment, including templates; lists
resolve to their comma-separated form.
*/}}
{{- define "basyx.runtimeEnv.effectiveValue" -}}
{{- $root := .root -}}
{{- $values := .values | default dict -}}
{{- $serviceEnv := $values.environment | default dict -}}
{{- $commonEnv := $root.Values.environment.common | default dict -}}
{{- $service := include "basyx.runtimeEnv.lookupSection" (dict "values" $values "path" .path) | fromYaml -}}
{{- $global := include "basyx.runtimeEnv.lookupSection" (dict "values" $root.Values "path" .path) | fromYaml -}}
{{- $value := get $global .key -}}
{{- if hasKey $serviceEnv .name -}}
{{- $value = get $serviceEnv .name -}}
{{- else if hasKey $service .key -}}
{{- $value = get $service .key -}}
{{- else if hasKey $commonEnv .name -}}
{{- $value = get $commonEnv .name -}}
{{- end -}}
{{- if kindIs "slice" $value -}}
{{- join "," $value -}}
{{- else if not (kindIs "invalid" $value) -}}
{{- include "basyx.configValue" (dict "root" $root "value" $value) -}}
{{- end -}}
{{- end }}

{{/*
Return "true" when a rendered value is a true boolean for BaSyx Go
(strconv.ParseBool semantics).
*/}}
{{- define "basyx.runtimeEnv.isTrue" -}}
{{- if has (trim .) (list "1" "t" "T" "true" "TRUE" "True") -}}true{{- end -}}
{{- end }}

{{/*
Render the nested runtime sections of a values map, either as common-config
Secret entries or as container env entries. Keys already present in the raw
overrides map are skipped and lists are comma-separated. Empty lists are
omitted from the common-config Secret but rendered as empty container
overrides, so a service can clear a global list.
*/}}
{{- define "basyx.runtimeEnv.sectionEntries" -}}
{{- $root := .root -}}
{{- $values := .values | default dict -}}
{{- $overrides := .overrides | default dict -}}
{{- $container := .container -}}
{{- range $mapping := include "basyx.runtimeEnv.sectionMappings" $root | fromYamlArray }}
{{- $config := include "basyx.runtimeEnv.lookupSection" (dict "values" $values "path" $mapping.path) | fromYaml -}}
{{- range $key, $name := $mapping.env }}
{{- if and (hasKey $config $key) (not (hasKey $overrides $name)) }}
{{- $value := get $config $key }}
{{- if or $container (not (and (kindIs "slice" $value) (empty $value))) }}
{{- $rendered := "" }}
{{- if kindIs "slice" $value }}
{{- $rendered = join "," $value }}
{{- else }}
{{- $rendered = include "basyx.configValue" (dict "root" $root "value" $value) }}
{{- end }}
{{- if $container }}
- name: {{ $name }}
  value: {{ $rendered | quote }}
{{- else }}
{{ $name }}: {{ $rendered | quote }}
{{- end }}
{{- end }}
{{- end }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Return "true" when a service publishes to MQTT without an effective client ID.
The pod name is then used so that every replica of every service connects with
a unique ID. A raw service environment override disables this default.
*/}}
{{- define "basyx.eventing.mqttClientIdFallback" -}}
{{- $environment := .values.environment | default dict -}}
{{- $sinks := include "basyx.runtimeEnv.effectiveValue" (dict "root" .root "values" .values "path" (list "eventing") "key" "sinks" "name" "BASYX_EVENTING_SINKS") -}}
{{- $clientId := include "basyx.runtimeEnv.effectiveValue" (dict "root" .root "values" .values "path" (list "eventing" "mqtt") "key" "clientId" "name" "BASYX_EVENTING_MQTT_CLIENT_ID") -}}
{{- if and (has "mqtt" (splitList "," (nospace $sinks))) (empty (trim $clientId)) (not (hasKey $environment "BASYX_EVENTING_MQTT_CLIENT_ID")) -}}true{{- end -}}
{{- end }}

{{/*
ReBAC extends ABAC, so BaSyx Go refuses to start a service with ReBAC but
without ABAC. Fail at render time instead. Company Lookup and Digital Twin
Registry do not support ReBAC and ignore the setting.
*/}}
{{- define "basyx.rebac.validate" -}}
{{- $root := .root -}}
{{- if not (has .component (list "companyLookup" "digitalTwinRegistry")) -}}
{{- $values := get $root.Values .component | default dict -}}
{{- $enabled := include "basyx.runtimeEnv.effectiveValue" (dict "root" $root "values" $values "path" (list "rebac") "key" "enabled" "name" "REBAC_ENABLED") -}}
{{- if and (include "basyx.runtimeEnv.isTrue" $enabled) (not (include "basyx.abac.effectiveEnabled" (dict "root" $root "component" .component "values" $values))) -}}
{{- fail (printf "%s: ReBAC requires ABAC; enable abac.enabled or %s.abac.enabled, or disable ReBAC for %s" .component .component .component) -}}
{{- end -}}
{{- end -}}
{{- end }}

{{/*
Return "true" when a backend container effectively runs with ABAC: the chart
emits ABAC_ENABLED=true for structured ABAC, otherwise the raw service
environment or environment.common decides.
*/}}
{{- define "basyx.abac.effectiveEnabled" -}}
{{- if eq (include "basyx.abac.enabled" (dict "root" .root "component" .component)) "true" -}}
true
{{- else -}}
{{- $serviceEnv := .values.environment | default dict -}}
{{- $commonEnv := .root.Values.environment.common | default dict -}}
{{- $raw := "" -}}
{{- if hasKey $serviceEnv "ABAC_ENABLED" -}}
{{- $raw = get $serviceEnv "ABAC_ENABLED" -}}
{{- else if hasKey $commonEnv "ABAC_ENABLED" -}}
{{- $raw = get $commonEnv "ABAC_ENABLED" -}}
{{- end -}}
{{- include "basyx.runtimeEnv.isTrue" (include "basyx.configValue" (dict "root" .root "value" $raw)) -}}
{{- end -}}
{{- end }}

{{/*
Render an optional HorizontalPodAutoscaler for a BaSyx Go backend service.
*/}}
{{- define "basyx.service.hpa" -}}
{{- $root := .root -}}
{{- $values := index $root.Values .component -}}
{{- $autoscaling := $values.autoscaling -}}
{{- if gt (int $autoscaling.minReplicas) (int $autoscaling.maxReplicas) -}}
{{- fail (printf "%s.autoscaling.minReplicas must not exceed %s.autoscaling.maxReplicas" .component .component) -}}
{{- end -}}
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: {{ include .fullnameHelper $root }}
  {{- if $root.Values.argocd.enabled }}
  annotations:
    argocd.argoproj.io/sync-wave: {{ $root.Values.argocd.runtimeSyncWave | quote }}
  {{- end }}
  labels:
    {{- include .labelsHelper $root | nindent 4 }}
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: {{ include .fullnameHelper $root }}
  minReplicas: {{ $autoscaling.minReplicas }}
  maxReplicas: {{ $autoscaling.maxReplicas }}
  metrics:
    - type: Resource
      resource:
        name: cpu
        target:
          type: Utilization
          averageUtilization: {{ $autoscaling.targetCPUUtilizationPercentage }}
    {{- with $autoscaling.targetMemoryUtilizationPercentage }}
    - type: Resource
      resource:
        name: memory
        target:
          type: Utilization
          averageUtilization: {{ . }}
    {{- end }}
  {{- with $autoscaling.behavior }}
  behavior:
    {{- toYaml . | nindent 4 }}
  {{- end }}
{{- end }}

{{/*
Shared deployment template for the BaSyx Go backend services with common database/ABAC wiring.
It also renders the service HPA when autoscaling is enabled.
*/}}
{{- define "basyx.service.deployment" -}}
{{- $root := .root -}}
{{- $values := index $root.Values .component -}}
{{- $autoscaling := $values.autoscaling | default dict -}}
{{- $abac := dict "root" $root "component" .component "nameSuffix" .nameSuffix -}}
{{- include "basyx.rebac.validate" (dict "root" $root "component" .component) -}}
apiVersion: apps/v1
kind: Deployment
metadata:
  name: {{ include .fullnameHelper $root }}
  {{- if $root.Values.argocd.enabled }}
  annotations:
    argocd.argoproj.io/sync-wave: {{ $root.Values.argocd.runtimeSyncWave | quote }}
  {{- end }}
  labels:
    {{- include .labelsHelper $root | nindent 4 }}
spec:
  {{- if not $autoscaling.enabled }}
  replicas: {{ $values.replicaCount }}
  {{- end }}
  selector:
    matchLabels:
      {{- include .selectorLabelsHelper $root | nindent 6 }}
  template:
    metadata:
      annotations:
        {{- with $values.podAnnotations }}
        {{- toYaml . | nindent 8 }}
        {{- end }}
        checksum/common-config: {{ include "common.config.checksum" $root }}
        checksum/database-config: {{ include "database.serviceChecksum" (dict "root" $root "component" .component "nameSuffix" .nameSuffix) }}
        {{- if eq (include "basyx.abac.enabled" $abac) "true" }}
        checksum/abac-config: {{ include "basyx.abac.checksum" $abac }}
        {{- end }}
      labels:
        {{- include .labelsHelper $root | nindent 8 }}
        {{- with $values.podLabels }}
        {{- toYaml . | nindent 8 }}
        {{- end }}
    spec:
      {{- with $values.imagePullSecrets }}
      imagePullSecrets:
        {{- toYaml . | nindent 8 }}
      {{- end }}
      serviceAccountName: {{ include .serviceAccountHelper $root }}
      securityContext:
        {{- toYaml $values.podSecurityContext | nindent 8 }}

      containers:
        - name: {{ .containerName }}
          securityContext:
            {{- toYaml $values.securityContext | nindent 12 }}
          image: "{{ include "basyx.image" (dict "root" $root "image" $values.image) }}"
          {{- if $values.command }}
          command:
            {{- toYaml $values.command | nindent 12 }}
          {{- end }}
          {{- if $values.args }}
          args:
            {{- toYaml $values.args | nindent 12 }}
          {{- end }}
          {{- if eq $values.image.tag "SNAPSHOT" }}
          imagePullPolicy: Always
          {{- else }}
          imagePullPolicy: {{ $values.image.pullPolicy }}
          {{- end }}
          ports:
            - name: http
              containerPort: {{ $values.service.port }}
              protocol: TCP
          env:
            {{- include "common-database-config" (dict "root" $root "component" .component "nameSuffix" .nameSuffix) | nindent 12 }}
            - name: SERVER_PORT
              value: {{ $values.service.port | quote }}
            - name: SERVER_CONTEXTPATH
              value: {{ index $root.Values.paths .component | quote }}
            {{- include "basyx.serviceRuntimeEnv" (dict "root" $root "values" $values) | nindent 12 }}
            {{- range $key, $value := $values.environment | default dict }}
            - name: {{ $key }}
              value: {{ tpl (print $value) $root | quote }}
            {{- end }}
            {{- include "basyx.abac.env" $abac | nindent 12 }}
          envFrom:
            - configMapRef:
                name: {{ include .fullnameHelper $root }}-config
            - secretRef:
                name: {{ include "basyx.fullname" $root }}-common-config
            {{- with $root.Values.telemetry.existingSecret }}
            - secretRef:
                name: {{ . }}
            {{- end }}
          resources:
            {{- toYaml $values.resources | nindent 12 }}
          {{- with $values.livenessProbe }}
          livenessProbe:
            {{- tpl (toYaml .) $root | nindent 12 }}
          {{- end }}
          {{- with $values.readinessProbe }}
          readinessProbe:
            {{- tpl (toYaml .) $root | nindent 12 }}
          {{- end }}
          volumeMounts:
            {{- with $values.volumeMounts }}
            {{- toYaml . | nindent 12 }}
            {{- end }}
            {{- include "common.certs.volumeMounts" $root | nindent 12 }}
            {{- include "basyx.abac.volumeMounts" $abac | nindent 12 }}
            {{- include "basyx.delegation.volumeMounts" $values | nindent 12 }}
      volumes:
        {{- with $values.volumes }}
        {{- toYaml . | nindent 8 }}
        {{- end }}
        {{- include "common.certs.volume" $root | nindent 8 }}
        {{- include "basyx.abac.volume" $abac | nindent 8 }}
        {{- include "basyx.delegation.volume" $values | nindent 8 }}

      {{- with $values.nodeSelector }}
      nodeSelector:
        {{- toYaml . | nindent 8 }}
      {{- end }}
      {{- with $values.affinity }}
      affinity:
        {{- toYaml . | nindent 8 }}
      {{- end }}
      {{- with $values.topologySpreadConstraints }}
      topologySpreadConstraints:
        {{- toYaml . | nindent 8 }}
      {{- end }}
      {{- with $values.tolerations }}
      tolerations:
        {{- toYaml . | nindent 8 }}
      {{- end }}
{{- if $autoscaling.enabled }}
---
{{ include "basyx.service.hpa" . }}
{{- end }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "basyx.labels" -}}
helm.sh/chart: {{ include "basyx.chart" . }}
{{ include "basyx.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{- define "basyx-keycloak.labels" -}}
helm.sh/chart: {{ include "basyx.chart" . }}
{{ include "basyx-keycloak.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{- define "basyx-aasRegistry.labels" -}}
helm.sh/chart: {{ include "basyx.chart" . }}
{{ include "basyx-aasRegistry.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{- define "basyx-digitalTwinRegistry.labels" -}}
helm.sh/chart: {{ include "basyx.chart" . }}
{{ include "basyx-digitalTwinRegistry.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{- define "basyx-aasRepository.labels" -}}
helm.sh/chart: {{ include "basyx.chart" . }}
{{ include "basyx-aasRepository.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{- define "basyx-aasEnvironment.labels" -}}
helm.sh/chart: {{ include "basyx.chart" . }}
{{ include "basyx-aasEnvironment.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{- define "basyx-dppApi.labels" -}}
helm.sh/chart: {{ include "basyx.chart" . }}
{{ include "basyx-dppApi.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{- define "basyx-cdRepository.labels" -}}
helm.sh/chart: {{ include "basyx.chart" . }}
{{ include "basyx-cdRepository.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{- define "basyx-companyLookup.labels" -}}
helm.sh/chart: {{ include "basyx.chart" . }}
{{ include "basyx-companyLookup.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{- define "basyx-submodelRepository.labels" -}}
helm.sh/chart: {{ include "basyx.chart" . }}
{{ include "basyx-submodelRepository.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{- define "basyx-submodelRegistry.labels" -}}
helm.sh/chart: {{ include "basyx.chart" . }}
{{ include "basyx-submodelRegistry.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{- define "basyx-aasDiscovery.labels" -}}
helm.sh/chart: {{ include "basyx.chart" . }}
{{ include "basyx-aasDiscovery.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{- define "basyx-aasWebGui.labels" -}}
helm.sh/chart: {{ include "basyx.chart" . }}
{{ include "basyx-aasWebGui.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "basyx.selectorLabels" -}}
app.kubernetes.io/name: "{{ include "basyx.name" . }}"
app.kubernetes.io/instance: "{{ .Release.Name }}"
{{- end }}

{{- define "basyx-keycloak.selectorLabels" -}}
{{ include "basyx.selectorLabels" . }}
app.kubernetes.io/component: "keycloak"
{{- end }}

{{- define "basyx-aasRegistry.selectorLabels" -}}
{{ include "basyx.selectorLabels" . }}
app.kubernetes.io/component: "aas-registry"
{{- end }}

{{- define "basyx-digitalTwinRegistry.selectorLabels" -}}
{{ include "basyx.selectorLabels" . }}
app.kubernetes.io/component: "digital-twin-registry"
{{- end }}

{{- define "basyx-aasRepository.selectorLabels" -}}
{{ include "basyx.selectorLabels" . }}
app.kubernetes.io/component: "aas-repository"
{{- end }}

{{- define "basyx-aasEnvironment.selectorLabels" -}}
{{ include "basyx.selectorLabels" . }}
app.kubernetes.io/component: "aas-environment"
{{- end }}

{{- define "basyx-dppApi.selectorLabels" -}}
{{ include "basyx.selectorLabels" . }}
app.kubernetes.io/component: "dpp-api"
{{- end }}

{{- define "basyx-cdRepository.selectorLabels" -}}
{{ include "basyx.selectorLabels" . }}
app.kubernetes.io/component: "cd-repository"
{{- end }}

{{- define "basyx-companyLookup.selectorLabels" -}}
{{ include "basyx.selectorLabels" . }}
app.kubernetes.io/component: "company-lookup"
{{- end }}

{{- define "basyx-submodelRepository.selectorLabels" -}}
{{ include "basyx.selectorLabels" . }}
app.kubernetes.io/component: "submodel-repository"
{{- end }}

{{- define "basyx-submodelRegistry.selectorLabels" -}}
{{ include "basyx.selectorLabels" . }}
app.kubernetes.io/component: "submodel-registry"
{{- end }}

{{- define "basyx-aasDiscovery.selectorLabels" -}}
{{ include "basyx.selectorLabels" . }}
app.kubernetes.io/component: "aas-discovery"
{{- end }}

{{- define "basyx-aasWebGui.selectorLabels" -}}
{{ include "basyx.selectorLabels" . }}
app.kubernetes.io/component: "aas-web-ui"
{{- end }}

{{/*
Create the name of the service account to use
*/}}
{{- define "basyx.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "basyx.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}

{{- define "basyx-keycloak.serviceAccountName" -}}
{{- if .Values.keycloak.serviceAccount.create }}
{{- default (include "basyx-keycloak.fullname" .) .Values.keycloak.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.keycloak.serviceAccount.name }}
{{- end }}
{{- end }}

{{- define "basyx-aasRegistry.serviceAccountName" -}}
{{- if .Values.aasRegistry.serviceAccount.create }}
{{- default (include "basyx-aasRegistry.fullname" .) .Values.aasRegistry.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.aasRegistry.serviceAccount.name }}
{{- end }}
{{- end }}

{{- define "basyx-digitalTwinRegistry.serviceAccountName" -}}
{{- if .Values.digitalTwinRegistry.serviceAccount.create }}
{{- default (include "basyx-digitalTwinRegistry.fullname" .) .Values.digitalTwinRegistry.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.digitalTwinRegistry.serviceAccount.name }}
{{- end }}
{{- end }}

{{- define "basyx-aasRepository.serviceAccountName" -}}
{{- if .Values.aasRepository.serviceAccount.create }}
{{- default (include "basyx-aasRepository.fullname" .) .Values.aasRepository.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.aasRepository.serviceAccount.name }}
{{- end }}
{{- end }}

{{- define "basyx-aasEnvironment.serviceAccountName" -}}
{{- if .Values.aasEnvironment.serviceAccount.create }}
{{- default (include "basyx-aasEnvironment.fullname" .) .Values.aasEnvironment.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.aasEnvironment.serviceAccount.name }}
{{- end }}
{{- end }}

{{- define "basyx-dppApi.serviceAccountName" -}}
{{- if .Values.dppApi.serviceAccount.create }}
{{- default (include "basyx-dppApi.fullname" .) .Values.dppApi.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.dppApi.serviceAccount.name }}
{{- end }}
{{- end }}

{{- define "basyx-cdRepository.serviceAccountName" -}}
{{- if .Values.cdRepository.serviceAccount.create }}
{{- default (include "basyx-cdRepository.fullname" .) .Values.cdRepository.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.cdRepository.serviceAccount.name }}
{{- end }}
{{- end }}

{{- define "basyx-companyLookup.serviceAccountName" -}}
{{- if .Values.companyLookup.serviceAccount.create }}
{{- default (include "basyx-companyLookup.fullname" .) .Values.companyLookup.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.companyLookup.serviceAccount.name }}
{{- end }}
{{- end }}

{{- define "basyx-submodelRepository.serviceAccountName" -}}
{{- if .Values.submodelRepository.serviceAccount.create }}
{{- default (include "basyx-submodelRepository.fullname" .) .Values.submodelRepository.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.submodelRepository.serviceAccount.name }}
{{- end }}
{{- end }}

{{- define "basyx-submodelRegistry.serviceAccountName" -}}
{{- if .Values.submodelRegistry.serviceAccount.create }}
{{- default (include "basyx-submodelRegistry.fullname" .) .Values.submodelRegistry.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.submodelRegistry.serviceAccount.name }}
{{- end }}
{{- end }}

{{- define "basyx-aasDiscovery.serviceAccountName" -}}
{{- if .Values.aasDiscovery.serviceAccount.create }}
{{- default (include "basyx-aasDiscovery.fullname" .) .Values.aasDiscovery.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.aasDiscovery.serviceAccount.name }}
{{- end }}
{{- end }}

{{- define "basyx-aasWebGui.serviceAccountName" -}}
{{- if .Values.aasWebGui.serviceAccount.create }}
{{- default (include "basyx-aasWebGui.fullname" .) .Values.aasWebGui.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.aasWebGui.serviceAccount.name }}
{{- end }}
{{- end }}

{{/*
Render the Web UI infrastructure configuration. A component is removed when its
chart service is disabled and its baseUrl still points at that service's
chart-managed route, so the UI is not handed URLs this release does not serve.
Components pointing anywhere else, such as an external service or the AAS
Environment, are kept.
*/}}
{{- define "basyx-aasWebGui.infrastructureConfig" -}}
{{- $root := . }}
{{- $config := fromYaml (tpl (toYaml .Values.aasWebGui.infrastructureConfig) .) }}
{{- if hasKey $config "Error" }}
{{- fail (printf "aasWebGui.infrastructureConfig must render to valid YAML: %s" $config.Error) }}
{{- end }}
{{- $services := dict "aasDiscovery" "aasDiscovery" "aasRegistry" "aasRegistry" "submodelRegistry" "submodelRegistry" "aasRepository" "aasRepository" "submodelRepository" "submodelRepository" "submodelService" "submodelRepository" "conceptDescriptionRepository" "cdRepository" "digitalTwinRegistry" "digitalTwinRegistry" "companyLookup" "companyLookup" }}
{{- range $infrastructure := (get $config "infrastructures" | default dict) }}
{{- if kindIs "map" $infrastructure }}
{{- $components := get $infrastructure "components" }}
{{- if kindIs "map" $components }}
{{- range $component, $service := $services }}
{{- $settings := get $components $component }}
{{- if and (kindIs "map" $settings) (not (get (index $root.Values $service) "enabled")) }}
{{- $baseUrl := get $settings "baseUrl" | toString | trimSuffix "/" }}
{{- $chartUrl := printf "https://%s%s" $root.Values.host (index $root.Values.paths $service) | trimSuffix "/" }}
{{- if eq $baseUrl $chartUrl }}
{{- $_ := unset $components $component }}
{{- end }}
{{- end }}
{{- end }}
{{- end }}
{{- end }}
{{- end }}
{{- toYaml $config }}
{{- end }}

{{- define "database-secret" -}}
{{- if eq (include "database.managed" .) "false" -}}
{{- if .Values.database.existingSecret -}}
{{- .Values.database.existingSecret | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- include "database.generatedSecretName" . -}}
{{- end -}}
{{- else -}}
{{- printf "%s-app" .Values.database.clusterName  | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end}}

{{- define "database.generatedSecretName" -}}
{{- printf "%s-external-database" (include "basyx.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end}}

{{- define "database.serviceGeneratedSecretName" -}}
{{- $root := .root -}}
{{- $name := .nameSuffix | default .component | toString | kebabcase -}}
{{- printf "%s-%s-database" (include "basyx.fullname" $root) $name | trunc 63 | trimSuffix "-" -}}
{{- end}}

{{- define "database.serviceSecret" -}}
{{- $root := .root | default . -}}
{{- $component := .component | default "" -}}
{{- $componentValues := dict -}}
{{- if $component -}}
{{- $componentValues = get $root.Values $component | default dict -}}
{{- end -}}
{{- $serviceDatabase := get $componentValues "database" | default dict -}}
{{- $serviceWriterDatabase := omit $serviceDatabase "reader" -}}
{{- if and $component $serviceWriterDatabase -}}
{{- if $serviceDatabase.existingSecret -}}
{{- $serviceDatabase.existingSecret | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- include "database.serviceGeneratedSecretName" . -}}
{{- end -}}
{{- else -}}
{{- include "database-secret" $root -}}
{{- end -}}
{{- end}}

{{- define "database.serviceChecksum" -}}
{{- $root := .root -}}
{{- $component := .component | default "" -}}
{{- $componentValues := dict -}}
{{- if $component -}}
{{- $componentValues = get $root.Values $component | default dict -}}
{{- end -}}
{{- $serviceDatabase := get $componentValues "database" | default dict -}}
{{- printf "%s\n%s\n%s\n" (include "database.serviceSecret" .) (toYaml $root.Values.database) (toYaml $serviceDatabase) | sha256sum -}}
{{- end}}

{{- define "database.serviceWriterOverride" -}}
{{- $componentValues := get .root.Values (.component | default "") | default dict -}}
{{- $serviceDatabase := get $componentValues "database" | default dict -}}
{{- if gt (len (omit $serviceDatabase "reader")) 0 -}}true{{- else -}}false{{- end -}}
{{- end}}

{{- define "database.readerConfig" -}}
{{- $root := .root -}}
{{- $componentValues := get $root.Values (.component | default "") | default dict -}}
{{- $serviceDatabase := get $componentValues "database" | default dict -}}
{{- if hasKey $serviceDatabase "reader" -}}
{{- toYaml (get $serviceDatabase "reader") -}}
{{- else if eq (include "database.serviceWriterOverride" .) "true" -}}
enabled: false
{{- else -}}
{{- toYaml $root.Values.database.reader -}}
{{- end -}}
{{- end}}

{{- define "database.readerEnabled" -}}
{{- $reader := include "database.readerConfig" . | fromYaml | default dict -}}
{{- if $reader.enabled -}}true{{- else -}}false{{- end -}}
{{- end}}

{{- define "database.readerManaged" -}}
{{- $reader := include "database.readerConfig" . | fromYaml | default dict -}}
{{- if and
  (eq (include "database.managed" .root) "true")
  (eq (include "database.serviceWriterOverride" .) "false")
  (not ($reader.existingSecret | default ""))
  (not ($reader.host | default ""))
-}}true{{- else -}}false{{- end -}}
{{- end}}

{{- define "database.readerGeneratedSecretName" -}}
{{- printf "%s-reader-database" (include "basyx.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end}}

{{- define "database.serviceReaderGeneratedSecretName" -}}
{{- $root := .root -}}
{{- $name := .nameSuffix | default .component | toString | kebabcase -}}
{{- printf "%s-%s-reader-database" (include "basyx.fullname" $root) $name | trunc 63 | trimSuffix "-" -}}
{{- end}}

{{- define "database.readerSecret" -}}
{{- $reader := include "database.readerConfig" . | fromYaml | default dict -}}
{{- if $reader.existingSecret -}}
{{- $reader.existingSecret | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- $componentValues := get .root.Values (.component | default "") | default dict -}}
{{- $serviceDatabase := get $componentValues "database" | default dict -}}
{{- if hasKey $serviceDatabase "reader" -}}
{{- include "database.serviceReaderGeneratedSecretName" . -}}
{{- else -}}
{{- include "database.readerGeneratedSecretName" .root -}}
{{- end -}}
{{- end -}}
{{- end}}

{{- define "database.readerHasInlineValues" -}}
{{- $hasInlineValues := false -}}
{{- range $key := list "host" "port" "dbname" "user" "password" "sslmode" "sslcert" "sslkey" "sslrootcert" "connectTimeoutSeconds" "applicationName" "fallbackApplicationName" "searchPath" "options" "timezone" -}}
{{- if get $.reader $key -}}
{{- $hasInlineValues = true -}}
{{- end -}}
{{- end -}}
{{- if $hasInlineValues -}}true{{- else -}}false{{- end -}}
{{- end}}

{{- define "database.readerSecretResource" -}}
apiVersion: v1
kind: Secret
metadata:
  name: {{ .name }}
  labels:
    {{- include "basyx.labels" .root | nindent 4 }}
    {{- with .component }}
    app.kubernetes.io/component: {{ . | quote }}
    {{- end }}
type: Opaque
stringData:
  {{- range $key := list "host" "port" "dbname" "user" "password" "sslmode" "sslcert" "sslkey" "sslrootcert" "connectTimeoutSeconds" "applicationName" "fallbackApplicationName" "searchPath" "options" "timezone" }}
  {{- with get $.reader $key }}
  {{ $key }}: {{ . | toString | quote }}
  {{- end }}
  {{- end }}
{{- end}}

{{- define "database.optionalEnv" -}}
- name: {{ .name }}
  valueFrom:
    secretKeyRef:
      name: {{ .secret }}
      key: {{ .key }}
      optional: true
{{- end }}

{{- define "database.readerSecretEnv" -}}
- name: {{ .name }}
  valueFrom:
    secretKeyRef:
      name: {{- if or .complete (get .reader .key) }} {{ .readerSecret }}{{- else }} {{ .writerSecret }}{{- end }}
      key: {{ .key }}
      {{- if .optional }}
      optional: true
      {{- end }}
{{- end }}

{{- define "database.managed" -}}
{{- $type := .Values.database.type | default "postgres" | toString -}}
{{- if or (eq $type "postgres") (eq $type "managed") (eq $type "cnpg") -}}true{{- else -}}false{{- end -}}
{{- end}}

{{- define "database.poolerEnabled" -}}
{{- if and (eq (include "database.managed" .) "true") .Values.database.pooler.enabled -}}true{{- else -}}false{{- end -}}
{{- end}}

{{- define "database.readOnlyPoolerEnabled" -}}
{{- if and (eq (include "database.managed" .) "true") .Values.database.reader.enabled .Values.database.reader.pooler.enabled -}}true{{- else -}}false{{- end -}}
{{- end}}

{{- define "database.poolerName" -}}
{{- $clusterName := .Values.database.clusterName -}}
{{- $poolerName := printf "%s-rw-pooler" ($clusterName | trunc 53 | trimSuffix "-") -}}
{{- if eq $poolerName $clusterName -}}
{{- $poolerName = printf "%s-rw-pooler" ($clusterName | trunc 52 | trimSuffix "-") -}}
{{- end -}}
{{- $poolerName -}}
{{- end}}

{{- define "database.readOnlyPoolerName" -}}
{{- $clusterName := .Values.database.clusterName -}}
{{- $poolerName := printf "%s-ro-pooler" ($clusterName | trunc 53 | trimSuffix "-") -}}
{{- if eq $poolerName $clusterName -}}
{{- $poolerName = printf "%s-ro-pooler" ($clusterName | trunc 52 | trimSuffix "-") -}}
{{- end -}}
{{- $poolerName -}}
{{- end}}

{{- define "database.readOnlyServiceName" -}}
{{- printf "%s-ro" .Values.database.clusterName -}}
{{- end}}

{{- define "database.poolerResource" -}}
{{- $root := .root -}}
{{- $pooler := .pooler -}}
{{- $parameters := deepCopy ($pooler.parameters | default dict) -}}
{{- $_ := set $parameters "max_client_conn" ($pooler.maxClientConn | toString) -}}
{{- $_ := set $parameters "default_pool_size" ($pooler.defaultPoolSize | toString) -}}
{{- $maxPreparedStatements := "0" -}}
{{- if $pooler.preparedStatements.enabled -}}
{{- $maxPreparedStatements = $pooler.preparedStatements.maxPreparedStatements | toString -}}
{{- end -}}
{{- $_ := set $parameters "max_prepared_statements" $maxPreparedStatements -}}
apiVersion: postgresql.cnpg.io/v1
kind: Pooler
metadata:
  name: {{ .name }}
  labels:
    {{- include "basyx.labels" $root | nindent 4 }}
spec:
  cluster:
    name: {{ $root.Values.database.clusterName }}
  instances: {{ $pooler.instances }}
  type: {{ .type }}
  pgbouncer:
    poolMode: {{ $pooler.poolMode }}
    parameters:
      {{- toYaml $parameters | nindent 6 }}
  {{- if or $pooler.resources $pooler.nodeSelector $pooler.affinity $pooler.tolerations $pooler.topologySpreadConstraints }}
  template:
    spec:
      {{- if $pooler.resources }}
      containers:
        - name: pgbouncer
          resources:
            {{- toYaml $pooler.resources | nindent 12 }}
      {{- else }}
      containers: []
      {{- end }}
      {{- with $pooler.nodeSelector }}
      nodeSelector:
        {{- toYaml . | nindent 8 }}
      {{- end }}
      {{- with $pooler.affinity }}
      affinity:
        {{- toYaml . | nindent 8 }}
      {{- end }}
      {{- with $pooler.tolerations }}
      tolerations:
        {{- toYaml . | nindent 8 }}
      {{- end }}
      {{- with $pooler.topologySpreadConstraints }}
      topologySpreadConstraints:
        {{- toYaml . | nindent 8 }}
      {{- end }}
  {{- end }}
{{- end}}

{{- define "database.podMonitor" -}}
{{- $root := .root -}}
{{- $monitor := .monitor -}}
{{- $labels := mergeOverwrite (include "basyx.labels" $root | fromYaml) ($monitor.labels | default dict) -}}
apiVersion: monitoring.coreos.com/v1
kind: PodMonitor
metadata:
  name: {{ .name }}
  labels:
    {{- toYaml $labels | nindent 4 }}
  {{- with $monitor.annotations }}
  annotations:
    {{- toYaml . | nindent 4 }}
  {{- end }}
spec:
  {{- with $monitor.namespaceSelector }}
  namespaceSelector:
    {{- toYaml . | nindent 4 }}
  {{- end }}
  selector:
    matchLabels:
      {{ .selectorKey | quote }}: {{ .selectorValue | quote }}
  podMetricsEndpoints:
    - port: metrics
      path: /metrics
      interval: {{ $monitor.interval | quote }}
      scrapeTimeout: {{ $monitor.scrapeTimeout | quote }}
      {{- with $monitor.relabelings }}
      relabelings:
        {{- toYaml . | nindent 8 }}
      {{- end }}
      {{- with $monitor.metricRelabelings }}
      metricRelabelings:
        {{- toYaml . | nindent 8 }}
      {{- end }}
{{- end}}

{{/*
Helper to render TLS block if enabled
*/}}
{{- define "common.ingressTLS" -}}
{{- if .Values.tls.enabled }}
tls:
  - hosts:
      {{- range .Values.tls.hosts }}
      - {{ tpl (print .) $ | quote }}
      {{- end }}
    secretName: {{ .Values.tls.secretName | default (printf "%s-tls-secret" .Release.Name) | quote }}
{{- end }}
{{- end }}

{{- define "common.ingress.className" -}}
{{- $root := .root -}}
{{- $ingress := .ingress | default dict -}}
{{- $className := $root.Values.ingress.className | default "" -}}
{{- with $ingress.className -}}
{{- $className = . -}}
{{- end -}}
{{- if $className }}
ingressClassName: {{ tpl (print $className) $root | quote }}
{{- end }}
{{- end }}

{{- define "common.ingress.annotations" -}}
{{- $root := .root -}}
{{- $ingress := .ingress | default dict -}}
{{- $annotations := dict -}}
{{- if $root.Values.tls.enabled -}}
{{- if $root.Values.ingress.certificateIssuer.enabled -}}
{{- $_ := set $annotations "cert-manager.io/issuer" ($root.Values.ingress.certificateIssuer.name | toString) -}}
{{- else if $root.Values.ingress.issuer -}}
{{- $_ := set $annotations "cert-manager.io/issuer" ($root.Values.ingress.issuer | toString) -}}
{{- else if $root.Values.ingress.clusterIssuer -}}
{{- $_ := set $annotations "cert-manager.io/cluster-issuer" ($root.Values.ingress.clusterIssuer | toString) -}}
{{- end -}}
{{- end -}}
{{- range $key, $value := ($root.Values.ingress.annotations | default dict) -}}
{{- if kindIs "invalid" $value -}}
{{- $_ := unset $annotations $key -}}
{{- else -}}
{{- $_ := set $annotations $key (tpl (print $value) $root) -}}
{{- end -}}
{{- end -}}
{{- range $key, $value := ($ingress.annotations | default dict) -}}
{{- if kindIs "invalid" $value -}}
{{- $_ := unset $annotations $key -}}
{{- else -}}
{{- $_ := set $annotations $key (tpl (print $value) $root) -}}
{{- end -}}
{{- end -}}
{{- if $annotations -}}
{{- toYaml $annotations -}}
{{- end -}}
{{- end }}

{{- define "common.ingress.metadataAnnotations" -}}
{{- $annotations := include "common.ingress.annotations" . -}}
{{- if $annotations }}
annotations:
{{ $annotations | nindent 2 }}
{{- end }}
{{- end }}

{{/*
Name of the Gateway this chart creates when gatewayApi.gateway.enabled is
true. Shared between templates/gateway.yaml and the parentRefs fallback
below so both agree on the same name.
*/}}
{{- define "common.gatewayApi.gatewayName" -}}
{{- .Values.gatewayApi.gateway.name | default (printf "%s-gateway" .Release.Name) -}}
{{- end }}

{{/*
Cert-manager annotations for the chart-created Gateway's https listener,
derived from gatewayApi.gateway.issuer/clusterIssuer - deliberately its own,
independent config rather than reusing ingress.issuer/clusterIssuer, so
Gateway API usage never implicitly depends on the Ingress-shaped values.
Explicit gatewayApi.gateway.annotations always take precedence over the
derived cert-manager annotation.
*/}}
{{- define "common.gatewayApi.gateway.annotations" -}}
{{- $root := . -}}
{{- $gateway := $root.Values.gatewayApi.gateway -}}
{{- $annotations := dict -}}
{{- if and $root.Values.tls.enabled $gateway.tls.enabled -}}
{{- if $gateway.issuer -}}
{{- $_ := set $annotations "cert-manager.io/issuer" ($gateway.issuer | toString) -}}
{{- else if $gateway.clusterIssuer -}}
{{- $_ := set $annotations "cert-manager.io/cluster-issuer" ($gateway.clusterIssuer | toString) -}}
{{- end -}}
{{- end -}}
{{- range $key, $value := ($gateway.annotations | default dict) -}}
{{- if kindIs "invalid" $value -}}
{{- $_ := unset $annotations $key -}}
{{- else -}}
{{- $_ := set $annotations $key (tpl (print $value) $root) -}}
{{- end -}}
{{- end -}}
{{- if $annotations -}}
{{- toYaml $annotations -}}
{{- end -}}
{{- end }}

{{/*
Render parentRefs for a Gateway API HTTPRoute. Falls back, in order, to: the
chart-wide default parentRefs (.Values.gatewayApi.parentRefs), then - if the
chart is creating its own Gateway (.Values.gatewayApi.gateway.enabled) - a
parentRefs entry pointing at that Gateway, so enabling gatewayApi.gateway
alone is enough without also duplicating parentRefs.
*/}}
{{- define "common.httpRoute.parentRefs" -}}
{{- $parentRefs := .parentRefs -}}
{{- if not $parentRefs }}
{{- $parentRefs = .root.Values.gatewayApi.parentRefs }}
{{- end }}
{{- if and (not $parentRefs) .root.Values.gatewayApi.gateway.enabled }}
{{- $sectionName := "http" -}}
{{- if .root.Values.gatewayApi.gateway.tls.enabled }}
{{- $sectionName = "https" -}}
{{- end }}
{{- $parentRefs = list (dict "name" (include "common.gatewayApi.gatewayName" .root) "namespace" .root.Release.Namespace "sectionName" $sectionName) }}
{{- end }}
{{- if not $parentRefs }}
{{- fail "httpRoute is enabled but no parentRefs are configured — set <component>.httpRoute.parentRefs, the chart-wide gatewayApi.parentRefs, or gatewayApi.gateway.enabled" }}
{{- end }}
{{- range $parentRefs }}
- name: {{ .name | quote }}
  {{- if .namespace }}
  namespace: {{ .namespace | quote }}
  {{- end }}
  {{- if .sectionName }}
  sectionName: {{ .sectionName | quote }}
  {{- end }}
  {{- if .port }}
  port: {{ .port }}
  {{- end }}
{{- end }}
{{- end }}

{{- define "common.ingressTLS.annotations" -}}
  {{- if .Values.tls.enabled }}
  {{- if .Values.ingress.certificateIssuer.enabled }}
  cert-manager.io/issuer: {{ .Values.ingress.certificateIssuer.name | quote }}
  {{- else if .Values.ingress.issuer }}
  cert-manager.io/issuer: {{ .Values.ingress.issuer | quote}}
  {{- else if .Values.ingress.clusterIssuer }}
  cert-manager.io/cluster-issuer: {{ .Values.ingress.clusterIssuer | quote}}
  {{- end }}
  {{- end }}
{{- end }}

{{- define "common.certs.volume" -}}
{{- if $.Values.tls.enabled }}
- name: certs
  secret: 
    secretName: {{ .Values.internal.certificateIssuer.autocreateCaSecretName }}
{{- end }}
{{- if eq (include "common.certs.customEnabled" .) "true" }}
- name: custom-certs
  projected:
    sources:
      {{- if eq (include "common.certs.generatedConfigMapEnabled" .) "true" }}
      - configMap:
          name: {{ include "common.certs.generatedConfigMapName" . }}
      {{- end }}
      {{- range .Values.internal.CACertificates.trustStore.extraSecrets }}
      - secret:
          name: {{ . | quote }}
      {{- end }}
      {{- range .Values.internal.CACertificates.trustStore.extraConfigMaps }}
      - configMap:
          name: {{ . | quote }}
      {{- end }}
{{- end }}
{{- end }}

{{- define "common.certs.volumeMounts" -}} 
{{- if $.Values.tls.enabled }}
- name: certs
  mountPath: /etc/ssl/certs/ca.crt
  subPath: ca.crt
  readOnly: true
{{- end }}
{{- if eq (include "common.certs.customEnabled" .) "true" }}
- name: custom-certs
  mountPath: {{ include "common.certs.customMountPath" . | quote }}
  readOnly: true
{{- end }}
{{- end }}

{{- define "common.certs.customMountPath" -}}
{{- .Values.internal.CACertificates.trustStore.mountPath | default "/etc/ssl/certs/custom" -}}
{{- end }}

{{- define "common.certs.generatedConfigMapName" -}}
{{- printf "%s-custom-ca-certs" (include "basyx.fullname" .) | trunc 63 | trimSuffix "-" -}}
{{- end }}

{{- define "common.certs.chartFilesPattern" -}}
{{- $directory := .Values.internal.CACertificates.trustStore.chartFileDirectory | default "" -}}
{{- if $directory -}}
{{- $directory = tpl ($directory | toString) . | trim | trimPrefix "./" | trimPrefix "/" -}}
{{- end -}}
{{- if $directory -}}
{{- printf "%s/*" ($directory | trimSuffix "/") -}}
{{- end -}}
{{- end }}

{{- define "common.certs.generatedConfigMapEnabled" -}}
{{- $inline := .Values.internal.CACertificates.trustStore.additionalCACertificates | default "" -}}
{{- $pattern := include "common.certs.chartFilesPattern" . -}}
{{- $hasFiles := false -}}
{{- if $pattern -}}
{{- $hasFiles = gt (len (.Files.Glob $pattern)) 0 -}}
{{- end -}}
{{- if or $inline $hasFiles -}}true{{- end -}}
{{- end }}

{{- define "common.certs.customEnabled" -}}
{{- $extraSecrets := .Values.internal.CACertificates.trustStore.extraSecrets | default list -}}
{{- $extraConfigMaps := .Values.internal.CACertificates.trustStore.extraConfigMaps | default list -}}
{{- if or (eq (include "common.certs.generatedConfigMapEnabled" .) "true") (gt (len $extraSecrets) 0) (gt (len $extraConfigMaps) 0) -}}true{{- end -}}
{{- end }}

{{- define "common.certs.sslCertDir" -}}
{{- $dirs := list -}}
{{- if .Values.internal.CACertificates.trustStore.useDefaultCAs | default true -}}
{{- $dirs = append $dirs "/etc/ssl/certs" -}}
{{- end -}}
{{- if eq (include "common.certs.customEnabled" .) "true" -}}
{{- $dirs = append $dirs (include "common.certs.customMountPath" .) -}}
{{- end -}}
{{- if eq (len $dirs) 0 -}}
{{- $dirs = append $dirs "/etc/ssl/certs" -}}
{{- end -}}
{{- join ":" $dirs -}}
{{- end }}

{{- define "common.config.checksum" -}}
{{- printf "%s\n%s\n%s\n%s\n%s\n%s\n%s\n%s\n%s\n%s\n%s\n" (include "basyx.oidcIssuer" . | trim) (include "common.certs.sslCertDir" .) (toYaml .Values.environment.common) (toYaml .Values.logging) (toYaml .Values.telemetry) (toYaml .Values.general) (toYaml .Values.server) (toYaml .Values.history) (toYaml .Values.eventing) (toYaml .Values.abac) (toYaml .Values.rebac) | sha256sum -}}
{{- end }}

{{- define "common-database-config" -}}
{{- $root := . -}}
{{- $component := "" -}}
{{- $nameSuffix := "" -}}
{{- if and (kindIs "map" .) (hasKey . "root") -}}
{{- $root = .root -}}
{{- $component = .component | default "" -}}
{{- $nameSuffix = .nameSuffix | default "" -}}
{{- end -}}
{{- $secretContext := dict "root" $root "component" $component "nameSuffix" $nameSuffix -}}
{{- $databaseSecret := include "database.serviceSecret" $secretContext -}}
{{- $componentValues := get $root.Values $component | default dict -}}
{{- $serviceDatabase := get $componentValues "database" | default dict -}}
{{- $serviceWriterDatabase := omit $serviceDatabase "reader" -}}
{{- $usePooler := and $component (not $serviceWriterDatabase) (eq (include "database.poolerEnabled" $root) "true") -}}
- name: POSTGRES_PORT
  valueFrom:
    secretKeyRef:
      name: {{ $databaseSecret }}
      key: port
- name: POSTGRES_HOST
  {{- if $usePooler }}
  value: {{ include "database.poolerName" $root | quote }}
  {{- else }}
  valueFrom:
    secretKeyRef:
      name: {{ $databaseSecret }}
      key: host
  {{- end }}
- name: POSTGRES_PASSWORD
  valueFrom:
    secretKeyRef:
      name: {{ $databaseSecret }}
      key: password
- name: POSTGRES_DBNAME
  valueFrom:
    secretKeyRef:
      name: {{ $databaseSecret }}
      key: dbname
- name: POSTGRES_USER
  valueFrom:
    secretKeyRef:
      name: {{ $databaseSecret }}
      key: user
{{ include "database.optionalEnv" (dict "secret" $databaseSecret "name" "POSTGRES_SSLMODE" "key" "sslmode") }}
{{ include "database.optionalEnv" (dict "secret" $databaseSecret "name" "POSTGRES_SSLCERT" "key" "sslcert") }}
{{ include "database.optionalEnv" (dict "secret" $databaseSecret "name" "POSTGRES_SSLKEY" "key" "sslkey") }}
{{ include "database.optionalEnv" (dict "secret" $databaseSecret "name" "POSTGRES_SSLROOTCERT" "key" "sslrootcert") }}
{{ include "database.optionalEnv" (dict "secret" $databaseSecret "name" "POSTGRES_CONNECTTIMEOUTSECONDS" "key" "connectTimeoutSeconds") }}
{{ include "database.optionalEnv" (dict "secret" $databaseSecret "name" "POSTGRES_APPLICATIONNAME" "key" "applicationName") }}
{{ include "database.optionalEnv" (dict "secret" $databaseSecret "name" "POSTGRES_FALLBACKAPPLICATIONNAME" "key" "fallbackApplicationName") }}
{{ include "database.optionalEnv" (dict "secret" $databaseSecret "name" "POSTGRES_SEARCHPATH" "key" "searchPath") }}
{{ include "database.optionalEnv" (dict "secret" $databaseSecret "name" "POSTGRES_OPTIONS" "key" "options") }}
{{ include "database.optionalEnv" (dict "secret" $databaseSecret "name" "POSTGRES_TIMEZONE" "key" "timezone") }}
{{ if $component }}
{{- $readerContext := dict "root" $root "component" $component "nameSuffix" $nameSuffix -}}
{{- if eq (include "database.readerEnabled" $readerContext) "true" }}
{{- $reader := include "database.readerConfig" $readerContext | fromYaml | default dict -}}
{{- $readerSecret := include "database.readerSecret" $readerContext -}}
{{- $completeReaderSecret := ne ($reader.existingSecret | default "") "" -}}
{{- $readerManaged := eq (include "database.readerManaged" $readerContext) "true" -}}
- name: POSTGRES_READER_HOST
  {{- if $readerManaged }}
  value: {{- if eq (include "database.readOnlyPoolerEnabled" $root) "true" }} {{ include "database.readOnlyPoolerName" $root | quote }}{{- else }} {{ include "database.readOnlyServiceName" $root | quote }}{{- end }}
  {{- else }}
  valueFrom:
    secretKeyRef:
      name: {{- if or $completeReaderSecret ($reader.host | default "") }} {{ $readerSecret }}{{- else }} {{ $databaseSecret }}{{- end }}
      key: host
  {{- end }}
{{ include "database.readerSecretEnv" (dict "reader" $reader "readerSecret" $readerSecret "writerSecret" $databaseSecret "complete" $completeReaderSecret "name" "POSTGRES_READER_PORT" "key" "port" "optional" false) }}
{{ include "database.readerSecretEnv" (dict "reader" $reader "readerSecret" $readerSecret "writerSecret" $databaseSecret "complete" $completeReaderSecret "name" "POSTGRES_READER_PASSWORD" "key" "password" "optional" false) }}
{{ include "database.readerSecretEnv" (dict "reader" $reader "readerSecret" $readerSecret "writerSecret" $databaseSecret "complete" $completeReaderSecret "name" "POSTGRES_READER_DBNAME" "key" "dbname" "optional" false) }}
{{ include "database.readerSecretEnv" (dict "reader" $reader "readerSecret" $readerSecret "writerSecret" $databaseSecret "complete" $completeReaderSecret "name" "POSTGRES_READER_USER" "key" "user" "optional" false) }}
{{ include "database.readerSecretEnv" (dict "reader" $reader "readerSecret" $readerSecret "writerSecret" $databaseSecret "complete" $completeReaderSecret "name" "POSTGRES_READER_SSLMODE" "key" "sslmode" "optional" true) }}
{{ include "database.readerSecretEnv" (dict "reader" $reader "readerSecret" $readerSecret "writerSecret" $databaseSecret "complete" $completeReaderSecret "name" "POSTGRES_READER_SSLCERT" "key" "sslcert" "optional" true) }}
{{ include "database.readerSecretEnv" (dict "reader" $reader "readerSecret" $readerSecret "writerSecret" $databaseSecret "complete" $completeReaderSecret "name" "POSTGRES_READER_SSLKEY" "key" "sslkey" "optional" true) }}
{{ include "database.readerSecretEnv" (dict "reader" $reader "readerSecret" $readerSecret "writerSecret" $databaseSecret "complete" $completeReaderSecret "name" "POSTGRES_READER_SSLROOTCERT" "key" "sslrootcert" "optional" true) }}
{{ include "database.readerSecretEnv" (dict "reader" $reader "readerSecret" $readerSecret "writerSecret" $databaseSecret "complete" $completeReaderSecret "name" "POSTGRES_READER_CONNECTTIMEOUTSECONDS" "key" "connectTimeoutSeconds" "optional" true) }}
{{ if or $completeReaderSecret ($reader.applicationName | default "") }}
{{ include "database.readerSecretEnv" (dict "reader" $reader "readerSecret" $readerSecret "writerSecret" $databaseSecret "complete" $completeReaderSecret "name" "POSTGRES_READER_APPLICATIONNAME" "key" "applicationName" "optional" true) }}
{{ end }}
{{ if or $completeReaderSecret ($reader.fallbackApplicationName | default "") }}
{{ include "database.readerSecretEnv" (dict "reader" $reader "readerSecret" $readerSecret "writerSecret" $databaseSecret "complete" $completeReaderSecret "name" "POSTGRES_READER_FALLBACKAPPLICATIONNAME" "key" "fallbackApplicationName" "optional" true) }}
{{ end }}
{{ include "database.readerSecretEnv" (dict "reader" $reader "readerSecret" $readerSecret "writerSecret" $databaseSecret "complete" $completeReaderSecret "name" "POSTGRES_READER_SEARCHPATH" "key" "searchPath" "optional" true) }}
{{ include "database.readerSecretEnv" (dict "reader" $reader "readerSecret" $readerSecret "writerSecret" $databaseSecret "complete" $completeReaderSecret "name" "POSTGRES_READER_OPTIONS" "key" "options" "optional" true) }}
{{ include "database.readerSecretEnv" (dict "reader" $reader "readerSecret" $readerSecret "writerSecret" $databaseSecret "complete" $completeReaderSecret "name" "POSTGRES_READER_TIMEZONE" "key" "timezone" "optional" true) }}
{{ $maxOpenConnections := 50 -}}
{{- if hasKey $reader "maxOpenConnections" }}{{- $maxOpenConnections = $reader.maxOpenConnections -}}{{- end }}
{{- $maxIdleConnections := 25 -}}
{{- if hasKey $reader "maxIdleConnections" }}{{- $maxIdleConnections = $reader.maxIdleConnections -}}{{- end }}
{{- $connMaxLifetimeMinutes := 5 -}}
{{- if hasKey $reader "connMaxLifetimeMinutes" }}{{- $connMaxLifetimeMinutes = $reader.connMaxLifetimeMinutes -}}{{- end }}
{{- $connMaxIdleTimeMinutes := 0 -}}
{{- if hasKey $reader "connMaxIdleTimeMinutes" }}{{- $connMaxIdleTimeMinutes = $reader.connMaxIdleTimeMinutes -}}{{- end }}
- name: POSTGRES_READER_MAXOPENCONNECTIONS
  value: {{ $maxOpenConnections | quote }}
- name: POSTGRES_READER_MAXIDLECONNECTIONS
  value: {{ $maxIdleConnections | quote }}
- name: POSTGRES_READER_CONNMAXLIFETIMEMINUTES
  value: {{ $connMaxLifetimeMinutes | quote }}
- name: POSTGRES_READER_CONNMAXIDLETIMEMINUTES
  value: {{ $connMaxIdleTimeMinutes | quote }}
{{- end }}
{{- end }}
{{- end }}

{{- define "basyx.abac.enabled" -}}
{{- $root := .root -}}
{{- $componentValues := get $root.Values .component | default dict -}}
{{- $serviceConfig := get $componentValues "abac" | default dict -}}
{{- $legacyOverrides := $root.Values.abac.services | default dict -}}
{{- $legacyConfig := get $legacyOverrides .component | default dict -}}
{{- if hasKey $serviceConfig "enabled" -}}
{{- $serviceConfig.enabled -}}
{{- else if hasKey $legacyConfig "enabled" -}}
{{- $legacyConfig.enabled -}}
{{- else -}}
{{- $root.Values.abac.enabled | default false -}}
{{- end -}}
{{- end }}

{{- define "basyx.abac.mountPath" -}}
{{- $root := .root -}}
{{- $componentValues := get $root.Values .component | default dict -}}
{{- $serviceConfig := get $componentValues "abac" | default dict -}}
{{- $legacyOverrides := $root.Values.abac.services | default dict -}}
{{- $legacyConfig := get $legacyOverrides .component | default dict -}}
{{- if hasKey $serviceConfig "mountPath" -}}
{{- $serviceConfig.mountPath -}}
{{- else if hasKey $legacyConfig "mountPath" -}}
{{- $legacyConfig.mountPath -}}
{{- else -}}
{{- $root.Values.abac.mountPath | default "/security_env" -}}
{{- end -}}
{{- end }}

{{- define "basyx.abac.accessRulesFileName" -}}
{{- $root := .root -}}
{{- $componentValues := get $root.Values .component | default dict -}}
{{- $serviceConfig := get $componentValues "abac" | default dict -}}
{{- $legacyOverrides := $root.Values.abac.services | default dict -}}
{{- $legacyConfig := get $legacyOverrides .component | default dict -}}
{{- if hasKey $serviceConfig "accessRulesFileName" -}}
{{- $serviceConfig.accessRulesFileName -}}
{{- else if hasKey $legacyConfig "accessRulesFileName" -}}
{{- $legacyConfig.accessRulesFileName -}}
{{- else -}}
{{- $root.Values.abac.accessRulesFileName | default "access-rules.json" -}}
{{- end -}}
{{- end }}

{{- define "basyx.abac.trustListFileName" -}}
{{- $root := .root -}}
{{- $componentValues := get $root.Values .component | default dict -}}
{{- $serviceConfig := get $componentValues "abac" | default dict -}}
{{- $legacyOverrides := $root.Values.abac.services | default dict -}}
{{- $legacyConfig := get $legacyOverrides .component | default dict -}}
{{- if hasKey $serviceConfig "trustListFileName" -}}
{{- $serviceConfig.trustListFileName -}}
{{- else if hasKey $legacyConfig "trustListFileName" -}}
{{- $legacyConfig.trustListFileName -}}
{{- else -}}
{{- $root.Values.abac.trustListFileName | default "trustlist.json" -}}
{{- end -}}
{{- end }}

{{- define "basyx.abac.accessRules" -}}
{{- $root := .root -}}
{{- $componentValues := get $root.Values .component | default dict -}}
{{- $serviceConfig := get $componentValues "abac" | default dict -}}
{{- $legacyOverrides := $root.Values.abac.services | default dict -}}
{{- $legacyConfig := get $legacyOverrides .component | default dict -}}
{{- if hasKey $serviceConfig "accessRules" -}}
{{- tpl ($serviceConfig.accessRules | toString) $root -}}
{{- else if hasKey $legacyConfig "accessRules" -}}
{{- tpl ($legacyConfig.accessRules | toString) $root -}}
{{- else -}}
{{- tpl (($root.Values.abac.accessRules | default "{}") | toString) $root -}}
{{- end -}}
{{- end }}

{{- define "basyx.abac.trustList" -}}
{{- $root := .root -}}
{{- $componentValues := get $root.Values .component | default dict -}}
{{- $serviceConfig := get $componentValues "abac" | default dict -}}
{{- $serviceOIDC := get $componentValues "oidc" | default dict -}}
{{- $globalOIDC := $root.Values.oidc | default dict -}}
{{- $globalProviders := get $globalOIDC "providers" | default list -}}
{{- $legacyOverrides := $root.Values.abac.services | default dict -}}
{{- $legacyConfig := get $legacyOverrides .component | default dict -}}
{{- if hasKey $serviceConfig "trustList" -}}
{{- tpl ($serviceConfig.trustList | toString) $root -}}
{{- else if hasKey $legacyConfig "trustList" -}}
{{- tpl ($legacyConfig.trustList | toString) $root -}}
{{- else if hasKey $serviceOIDC "providers" -}}
{{- tpl (toPrettyJson ($serviceOIDC.providers | default list)) $root -}}
{{- else if gt (len $globalProviders) 0 -}}
{{- tpl (toPrettyJson $globalProviders) $root -}}
{{- else -}}
{{- tpl (($root.Values.abac.trustList | default "[]") | toString) $root -}}
{{- end -}}
{{- end }}

{{- define "basyx.abac.configMapName" -}}
{{- printf "%s-%s-abac-config" (include "basyx.fullname" .root) .nameSuffix | trunc 63 | trimSuffix "-" -}}
{{- end }}

{{- define "basyx.abac.checksum" -}}
{{- if eq (include "basyx.abac.enabled" .) "true" -}}
{{- printf "%s\n%s\n%s\n%s\n" (include "basyx.abac.mountPath" .) (include "basyx.abac.accessRulesFileName" .) (include "basyx.abac.accessRules" .) (include "basyx.abac.trustList" .) | sha256sum -}}
{{- end -}}
{{- end }}

{{- define "basyx.abac.env" -}}
{{- if eq (include "basyx.abac.enabled" .) "true" }}
- name: ABAC_ENABLED
  value: "true"
- name: ABAC_MODELPATH
  value: {{ printf "%s/%s" (include "basyx.abac.mountPath" .) (include "basyx.abac.accessRulesFileName" .) | quote }}
- name: OIDC_TRUSTLISTPATH
  value: {{ printf "%s/%s" (include "basyx.abac.mountPath" .) (include "basyx.abac.trustListFileName" .) | quote }}
{{- end }}
{{- end }}

{{- define "basyx.abac.volumeMounts" -}}
{{- if eq (include "basyx.abac.enabled" .) "true" }}
- name: abac-config
  mountPath: {{ include "basyx.abac.mountPath" . | quote }}
  readOnly: true
{{- end }}
{{- end }}

{{- define "basyx.abac.volume" -}}
{{- if eq (include "basyx.abac.enabled" .) "true" }}
- name: abac-config
  configMap:
    name: {{ include "basyx.abac.configMapName" . }}
{{- end }}
{{- end }}

{{/*
Operation delegation authentication (general.delegation). Service-local only:
exchange mode reads the client secret file at startup, so only services that
mount the Secret may receive these settings. Env vars are emitted only for
non-empty values, so unset values never trip the service's startup validation.
*/}}
{{- define "basyx.delegation.secretMountPath" -}}
/run/secrets/basyx/delegation-token-exchange
{{- end }}

{{- define "basyx.delegation.env" -}}
{{- $delegation := .general.delegation | default dict -}}
{{- $tokenExchange := $delegation.tokenExchange | default dict -}}
{{- if hasKey $tokenExchange "clientSecret" }}
{{- fail "general.delegation.tokenExchange.clientSecret is not supported: store the client secret in a Kubernetes Secret and set general.delegation.tokenExchange.existingSecret" }}
{{- end }}
{{- $clientSecretPath := $tokenExchange.clientSecretPath | default "" -}}
{{- with $tokenExchange.existingSecret }}
{{- if $clientSecretPath }}
{{- fail "general.delegation.tokenExchange.existingSecret and clientSecretPath are mutually exclusive" }}
{{- end }}
{{- $clientSecretPath = printf "%s/%s" (include "basyx.delegation.secretMountPath" .) ($tokenExchange.existingSecretKey | default "client-secret") -}}
{{- end }}
{{- $env := dict
  "GENERAL_DELEGATION_AUTHMODE" ($delegation.authMode | default "")
  "GENERAL_DELEGATION_TOKENEXCHANGE_TOKENENDPOINT" ($tokenExchange.tokenEndpoint | default "")
  "GENERAL_DELEGATION_TOKENEXCHANGE_CLIENTID" ($tokenExchange.clientId | default "")
  "GENERAL_DELEGATION_TOKENEXCHANGE_CLIENTSECRETPATH" $clientSecretPath
  "GENERAL_DELEGATION_TOKENEXCHANGE_TARGETAUDIENCE" ($tokenExchange.targetAudience | default "")
  "GENERAL_DELEGATION_TOKENEXCHANGE_SCOPES" (join "," ($tokenExchange.scopes | default (list)))
-}}
{{- range $name, $value := $env }}
{{- if and $value (not (hasKey $.environment $name)) }}
- name: {{ $name }}
  value: {{ include "basyx.configValue" (dict "root" $.root "value" $value) | quote }}
{{- end }}
{{- end }}
{{- end }}

{{- define "basyx.delegation.volumeMounts" -}}
{{- if dig "general" "delegation" "tokenExchange" "existingSecret" "" . }}
- name: delegation-token-exchange
  mountPath: {{ include "basyx.delegation.secretMountPath" . | quote }}
  readOnly: true
{{- end }}
{{- end }}

{{- define "basyx.delegation.volume" -}}
{{- $tokenExchange := dig "general" "delegation" "tokenExchange" (dict) . -}}
{{- with $tokenExchange.existingSecret }}
{{- $key := $tokenExchange.existingSecretKey | default "client-secret" }}
{{- /* No subPath, so a rotated Secret reaches the file the service re-reads per exchange. */}}
- name: delegation-token-exchange
  secret:
    secretName: {{ . | quote }}
    items:
      - key: {{ $key | quote }}
        path: {{ $key | quote }}
{{- end }}
{{- end }}
