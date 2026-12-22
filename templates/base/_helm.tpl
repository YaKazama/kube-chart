{{- /*
  归一化 Helm 提供的 Kubernetes 版本。

  入参: Capabilities 上下文。

  返回值: 去除 v 前缀与供应商后缀的 Kubernetes 版本字符串；参数或版本非法时中断渲染。
*/ -}}
{{- define "base.kubeVersion" -}}
  {{- if not . }}
    {{- fail "[base.kubeVersion] capabilities: is required" }}
  {{- end }}
  {{- if not .KubeVersion }}
    {{- fail "[base.kubeVersion] capabilities.KubeVersion: is required" }}
  {{- end }}
  {{- $version := .KubeVersion.Version }}
  {{- if not (kindIs "string" $version) }}
    {{- fail "[base.kubeVersion] capabilities.KubeVersion.Version: must be a string" }}
  {{- end }}
  {{- $version = mustRegexReplaceAll "-.*$" (trim $version) "" | trim }}
  {{- $const := include "base.env" "" | fromYaml }}
  {{- if not (mustRegexMatch $const.K8S.VERSION $version) }}
    {{- fail (printf "[base.kubeVersion] capabilities.KubeVersion.Version: invalid version '%s'" $version) }}
  {{- end }}
  {{- trimPrefix "v" $version }}
{{- end }}

{{- /*
  比较 Kubernetes 版本。

  入参: list [Capabilities, constraint]，constraint 为 semverCompare 约束字符串。

  返回值: "true" 或 "false" 字符串；参数或版本非法时中断渲染。

  示例:
    {{- if eq (include "base.kubeVersionCompare" (list .Capabilities ">= 1.38.0")) "true" }}
      字段内容
    {{- end }}
*/ -}}
{{- define "base.kubeVersionCompare" -}}
  {{- if or (not (kindIs "slice" .)) (ne (len .) 2) }}
    {{- fail "[base.kubeVersionCompare] parameter: expected list [capabilities, constraint]" }}
  {{- end }}
  {{- $capabilities := index . 0 }}
  {{- $constraint := index . 1 }}
  {{- if not (and (kindIs "string" $constraint) (trim $constraint)) }}
    {{- fail "[base.kubeVersionCompare] constraint: must be a non-empty string" }}
  {{- end }}
  {{- $version := include "base.kubeVersion" $capabilities | trim }}
  {{- if semverCompare (trim $constraint) $version }}
    {{- printf "true" }}
  {{- else }}
    {{- printf "false" }}
  {{- end }}
{{- end }}
