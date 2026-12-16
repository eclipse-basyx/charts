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
{{- if and .Values.datalink.enabled .Values.datalink.studio.bind .Values.basyxStudio.enabled }}true{{ end -}}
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
{{- if and (or (dig "aas" "aasRegistry" "" $user) (dig "aas" "submodelRegistry" "" $user)) (not (dig "aas" "submodelRepository" "" $user)) -}}
{{- $_ := unset $config.aas "submodelRepository" -}}
{{- end -}}
{{- if and (dig "admin" "token" "" $user) (not (dig "admin" "oidc" "" $user)) -}}
{{- $_ := unset $config.admin "oidc" -}}
{{- end -}}
{{- toYaml $config -}}
{{- end }}
