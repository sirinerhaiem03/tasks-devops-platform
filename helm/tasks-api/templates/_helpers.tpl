{{- define "tasks-api.name" -}}{{ .Chart.Name }}{{- end -}}
{{- define "tasks-api.labels" -}}
app.kubernetes.io/name: {{ include "tasks-api.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end -}}
