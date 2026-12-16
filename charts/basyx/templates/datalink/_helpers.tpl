{{- define "basyx-datalink.fullname" -}}
{{- printf "%s-datalink" (include "basyx.fullname" .) | trunc 63 | trimSuffix "-" }}
{{- end }}

{{- define "basyx-datalink.labels" -}}
helm.sh/chart: {{ include "basyx.chart" . }}
{{ include "basyx-datalink.selectorLabels" . }}
app.kubernetes.io/version: {{ include "basyx-datalink.version" . | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{- define "basyx-datalink.selectorLabels" -}}
{{ include "basyx.selectorLabels" . }}
app.kubernetes.io/component: "datalink"
{{- end }}

{{/* DataLink has its own version, not the chart's appVersion of BaSyx Go. */}}
{{- define "basyx-datalink.version" -}}
{{- .Values.datalink.image.tag | toString | trunc 63 | trimSuffix "-" }}
{{- end }}

{{- define "basyx-datalink.serviceAccountName" -}}
{{- if .Values.datalink.serviceAccount.create }}
{{- default (include "basyx-datalink.fullname" .) .Values.datalink.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.datalink.serviceAccount.name }}
{{- end }}
{{- end }}

{{/* Replicas share the AIMCs through Kubernetes Leases. */}}
{{- define "basyx-datalink.leases" -}}
{{- if gt (int .Values.datalink.replicaCount) 1 }}true{{ end -}}
{{- end }}

{{/*
Whether Studio's derived infrastructure may get DataLink as a connection. The
derived infrastructure adds it only where users sign in (delegated_user), so
that DataLink sees each user and checks its roles.
*/}}
{{- define "basyx-datalink.studioBinding" -}}
{{- if and .Values.datalink.enabled .Values.datalink.studio.bind .Values.basyxStudio.enabled (not (include "basyx-datalink.staticToken" .)) }}true{{ end -}}
{{- end }}

{{/* Whether DataLink's admin API takes a static token, from datalink.config or DATALINK_ADMIN_TOKEN_* variables, instead of OIDC. */}}
{{- define "basyx-datalink.staticToken" -}}
{{- $token := dig "admin" "token" "" (.Values.datalink.config | default dict) -}}
{{- range $name, $_ := .Values.datalink.environment | default dict -}}
{{- if hasPrefix "DATALINK_ADMIN_TOKEN" $name -}}
{{- $token = true -}}
{{- end -}}
{{- end -}}
{{- if $token }}true{{ end -}}
{{- end }}

{{/* Whether Studio's infrastructure file has the chart's DataLink connection. */}}
{{- define "basyx-datalink.studioBound" -}}
{{- if and (include "basyx-datalink.studioBinding" .) (not .Values.basyxStudio.infrastructures.existingConfigMap) -}}
{{- $want := include "basyx-datalink.studioConnection" . | fromYaml | toJson -}}
{{- with include "basyx-studio.derivedInfrastructure" . -}}
{{- range (fromYaml .).connections -}}
{{- if eq (toJson .) $want }}true{{ end -}}
{{- end -}}
{{- end -}}
{{- end -}}
{{- end }}

{{/* The connection Studio's derived infrastructure gets, as YAML. */}}
{{- define "basyx-datalink.studioConnection" -}}
key: datalink
type: http
url: {{ printf "http://%s:%v" (include "basyx-datalink.fullname" .) .Values.datalink.service.port }}
auth:
  scheme: delegatedUser
  audience: {{ .Values.datalink.audience }}
  forwardUserToken: true
allowPrivateNetwork: true
apps:
  - app: org.eclipse.basyx.studio.asset-interfaces
    connection: datalink
{{- end }}

{{/* The audience mapper the chart-managed Studio client gets for the connection. */}}
{{- define "basyx-datalink.studioAudienceMapper" -}}
{{- toJson (dict
  "name" "DataLink Audience"
  "protocol" "openid-connect"
  "protocolMapper" "oidc-audience-mapper"
  "consentRequired" false
  "config" (dict
    "included.custom.audience" .Values.datalink.audience
    "id.token.claim" "false"
    "access.token.claim" "true"
    "introspection.token.claim" "true"
    "lightweight.claim" "false")) -}}
{{- end }}

{{/* The realm roles of DataLink's admin API. */}}
{{- define "basyx-datalink.realmRoles" -}}
{{- if and .Values.datalink.enabled .Values.keycloak.enabled -}}
{{- toJson (list "datalink-viewer" "datalink-operator" "datalink-device") -}}
{{- else -}}
[]
{{- end -}}
{{- end }}

{{/*
DataLink's configuration file: what the chart derives from the release, with
datalink.config merged over it.
*/}}
{{- define "basyx-datalink.config" -}}
{{- $config := dict "admin" (dict "listen" (printf ":%v" .Values.datalink.service.port)) -}}
{{- $base := "" -}}
{{- $service := dict -}}
{{- if .Values.aasEnvironment.enabled -}}
{{- $base = printf "http://%s:%v%s" (include "basyx-aasEnvironment.fullname" .) .Values.aasEnvironment.service.port .Values.paths.aasEnvironment -}}
{{- $service = .Values.aasEnvironment -}}
{{- else if .Values.submodelRepository.enabled -}}
{{- $base = printf "http://%s:%v%s" (include "basyx-submodelRepository.fullname" .) .Values.submodelRepository.service.port .Values.paths.submodelRepository -}}
{{- $service = .Values.submodelRepository -}}
{{- end -}}
{{- if $base -}}
{{- $_ := set $config "aas" (dict "submodelRepository" $base) -}}
{{- $feed := include "basyx.runtimeEnv.effectiveValue" (dict "root" . "values" $service "path" (list "eventing" "feed") "key" "enabled" "name" "BASYX_EVENTING_FEED_ENABLED") -}}
{{- if include "basyx.runtimeEnv.isTrue" $feed -}}
{{- $_ := set $config "events" (dict "source" "feed" "feed" (dict "url" $base)) -}}
{{- end -}}
{{- end -}}
{{- if include "basyx-studio.identityProvider" . -}}
{{- $_ := set $config.admin "oidc" (dict "issuer" (include "basyx.oidcIssuer" .) "audience" .Values.datalink.audience) -}}
{{- end -}}
{{- if include "basyx-datalink.leases" . -}}
{{- $_ := set $config "replicas" (dict "lease" "kubernetes" "group" (include "basyx-datalink.fullname" . | trunc 40 | trimSuffix "-")) -}}
{{- end -}}
{{- $user := fromYaml (tpl (toYaml (.Values.datalink.config | default dict)) .) -}}
{{- $config = mustMergeOverwrite $config $user -}}
{{- /* DataLink refuses registries next to a repository, and a token next to OIDC: the user's choice wins. */ -}}
{{- $registries := or (dig "aas" "aasRegistry" "" $user) (dig "aas" "submodelRegistry" "" $user) -}}
{{- if and $registries (not (dig "aas" "submodelRepository" "" $user)) -}}
{{- $_ := unset $config.aas "submodelRepository" -}}
{{- end -}}
{{- /* The derived feed belongs to the derived repository. */ -}}
{{- if and (or $registries (dig "aas" "submodelRepository" "" $user)) (not (hasKey $user "events")) -}}
{{- $_ := unset $config "events" -}}
{{- end -}}
{{- if and (include "basyx-datalink.staticToken" .) (not (dig "admin" "oidc" "" $user)) -}}
{{- $_ := unset $config.admin "oidc" -}}
{{- end -}}
{{- $aasEnv := false -}}
{{- range $name, $_ := .Values.datalink.environment | default dict -}}
{{- if has $name (list "DATALINK_AAS_SUBMODELREPOSITORY" "DATALINK_AAS_AASREGISTRY" "DATALINK_AAS_SUBMODELREGISTRY") -}}
{{- $aasEnv = true -}}
{{- end -}}
{{- end -}}
{{- if not (or (dig "aas" "submodelRepository" "" $config) $registries $aasEnv) -}}
{{- fail "datalink needs an AAS service: enable aasEnvironment or submodelRepository, or set datalink.config.aas" -}}
{{- end -}}
{{- /* The Service, probes, Studio connection and Keycloak mapper follow datalink.service.port and datalink.audience. */ -}}
{{- if not (hasSuffix (printf ":%v" .Values.datalink.service.port) (toString $config.admin.listen)) -}}
{{- fail "datalink.config.admin.listen must use the port datalink.service.port; set that instead" -}}
{{- end -}}
{{- with $config.admin.oidc -}}
{{- if ne (toString .audience) (toString $.Values.datalink.audience) -}}
{{- fail "datalink.config.admin.oidc.audience must equal datalink.audience; set that instead" -}}
{{- end -}}
{{- if not (hasPrefix "https://" (toString (.jwksUrl | default .issuer))) -}}
{{- fail "DataLink fetches the issuer's keys only over https: use an https keycloak.issuer, or set datalink.config.admin.oidc.jwksUrl to an https URL" -}}
{{- end -}}
{{- end -}}
{{- toYaml $config -}}
{{- end }}
