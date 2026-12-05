{{- /*
  渲染 Kubernetes certificates.k8s.io/v1beta1 ClusterTrustBundleSpec 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - signerName (string, 可选): 非空时按 CertificateSigningRequest 的 domain-prefixed path 规则校验，并校验 metadata.name 以其 '/' 转 ':' 形式为前缀；缺失或为空时不输出。
    - trustBundle (string, 必填): 非空且不能仅为空白；按 YAML 标量解码后原样渲染，不解析 PEM、X.509 或 CA 结构。

  边界:
    - 以调用方传入的上下文为根，通过 base.get 直接解析字段，不要求嵌套 spec 键。
    - 不输出 status、spec 父键或控制字段。
    - signerName 缺失或为空时省略；signerName 非空时通过 base.name 校验 metadata.name 前缀，名称缺失或前缀不匹配时中断。
    - trustBundle 缺失、空字符串或仅空白时中断。
    - 子模板自身失败原样向上传播；本模板自身失败消息使用 [certificates.clusterTrustBundleSpec] 前缀。

  入参: 当前上下文，ClusterTrustBundleSpec 字段由 base.get 直接解析。

  返回值: 可嵌入 spec 下的 ClusterTrustBundleSpec YAML 字段片段。

  示例:
    {{- include "certificates.clusterTrustBundleSpec" (dict "trustBundle" "..." "signerName" "example.com/signer") }}
*/ -}}
{{- define "certificates.clusterTrustBundleSpec" -}}
  {{- $_const := include "base.env" "" | fromYaml }}

  {{- /* signerName（string）: 可选；非空时按 CSR domain-prefixed path 规则校验并以带引号标量渲染。 */ -}}
  {{- $signerName := include "base.string.normalize" (include "base.get" (list . "signerName")) | trim }}
  {{- if $signerName }}
    {{- if gt (len $signerName) 571 }}
      {{- fail (printf "[certificates.clusterTrustBundleSpec] signerName: exceeds 571 characters, got '%d'" (len $signerName)) }}
    {{- end }}
    {{- if not (mustRegexMatch $_const.BATCH.JOB.MANAGED_BY $signerName) }}
      {{- fail (printf "[certificates.clusterTrustBundleSpec] signerName: must be a domain-prefixed path, got '%s'" $signerName) }}
    {{- end }}
    {{- $signerParts := splitList "/" $signerName }}
    {{- $domain := index $signerParts 0 }}
    {{- $name := join "/" (rest $signerParts) }}
    {{- if gt (len $domain) 253 }}
      {{- fail (printf "[certificates.clusterTrustBundleSpec] signerName: domain exceeds 253 characters, got '%d'" (len $domain)) }}
    {{- end }}
    {{- if gt (len $name) 317 }}
      {{- fail (printf "[certificates.clusterTrustBundleSpec] signerName: name exceeds 317 characters, got '%d'" (len $name)) }}
    {{- end }}
    {{- $metadataName := include "base.name" (list . "clustertrustbundle") }}
    {{- $signerPrefix := replace "/" ":" $signerName }}
    {{- if not (hasPrefix $signerPrefix $metadataName) }}
      {{- fail (printf "[certificates.clusterTrustBundleSpec] signerName: metadata.name '%s' must start with '%s'" $metadataName $signerPrefix) }}
    {{- end }}
    {{- include "base.field" (list "signerName" (quote $signerName) "base.rawString") }}
  {{- end }}

  {{- /* trustBundle（string）: 必填、非空且不能仅为空白；解码后原样渲染，不解析 PEM/X.509/CA。 */ -}}
  {{- $trustBundle := include "base.string.normalize" (include "base.get" (list . "trustBundle" (dict "required" true))) }}
  {{- if not (trim $trustBundle) }}
    {{- fail "[certificates.clusterTrustBundleSpec] trustBundle: required field is missing or empty" }}
  {{- end }}
  {{- include "base.field" (list "trustBundle" (quote $trustBundle) "base.rawString") }}
{{- end }}
