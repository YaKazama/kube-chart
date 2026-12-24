{{- /*
  渲染 GCP GKE FrontendConfigSpec 字段片段。

  行为 (按字段顺序):
    - redirectToHttps (RedirectToHttps, 可选): 委托 redirectToHttps 渲染。
    - sslPolicy (string, 可选): 非空时去除首尾空白输出。

  边界: 只输出当前层字段；全部字段不生效时返回空内容；类型非法或子模板输出非法时中断；未定义键忽略。

  入参: 与 ObjectMeta 字段同层的 FrontendConfigSpec 原生 map。

  返回值: FrontendConfigSpec 的 YAML 字段片段。

  示例:
    {{- include "gcp.gke.frontendConfig.frontendConfigSpec" (dict "sslPolicy" "gke-ingress-ssl-policy") }}
*/ -}}
{{- define "gcp.gke.frontendConfig.frontendConfigSpec" -}}
  {{- /* redirectToHttps (RedirectToHttps, 可选): HTTP 到 HTTPS 重定向配置。 */ -}}
  {{- $_redirectToHttpsRaw := include "base.get" (list . "redirectToHttps") }}
  {{- $_redirectToHttpsParsed := $_redirectToHttpsRaw | fromYaml }}
  {{- if or (eq (include "base.isFromYamlError" $_redirectToHttpsParsed) "true") (not (kindIs "map" $_redirectToHttpsParsed)) }}
    {{- $_redirectToHttpsScalar := include "base.scalar" $_redirectToHttpsRaw | fromYaml }}
    {{- if not (and (eq $_redirectToHttpsScalar.kind "string") (eq (trim $_redirectToHttpsScalar.value) "")) }}
      {{- fail "[gcp.gke.frontendConfig.frontendConfigSpec] redirectToHttps: must be object type" }}
    {{- end }}
  {{- else if $_redirectToHttpsParsed }}
    {{- $_redirectToHttpsChild := include "gcp.gke.definitions.redirectToHttps" $_redirectToHttpsParsed | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_redirectToHttpsChild) "true" }}
      {{- fail "[gcp.gke.frontendConfig.frontendConfigSpec] redirectToHttps: invalid YAML output from gcp.gke.definitions.redirectToHttps" }}
    {{- end }}
    {{- if not (kindIs "map" $_redirectToHttpsChild) }}
      {{- fail "[gcp.gke.frontendConfig.frontendConfigSpec] redirectToHttps: must be object type" }}
    {{- end }}
    {{- if $_redirectToHttpsChild }}
      {{- include "base.field" (list "redirectToHttps" $_redirectToHttpsChild "base.map") }}
    {{- end }}
  {{- end }}

  {{- /* sslPolicy (string, 可选): 引用的 SSL 策略名称。 */ -}}
  {{- $sslPolicy := include "base.string.normalize" (include "base.get" (list . "sslPolicy")) | trim }}
  {{- if $sslPolicy }}
    {{- include "base.field" (list "sslPolicy" $sslPolicy "base.rawString") }}
  {{- end }}
{{- end }}
