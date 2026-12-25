{{- /*
  渲染 Kubernetes ObjectMeta 字段片段。

  行为 (按 K8s API 规范字段顺序):
    - annotations (object, 可选): 按资源身份选择 annotations、podAnnotations、jobAnnotations 或 pvcAnnotations，并校验值为 string 类型；PersistentVolumeClaimTemplate 与非受限 PersistentVolumeClaim 使用 annotations，PVC 受限模式使用 pvcAnnotations。
    - generateName (string, 可选): 仅在非 PersistentVolumeClaimTemplate、name 为空且 generateName 非空时，按 YAML 标量语义解码后委托 base.rfc 按 RFC1035 校验，并以带引号标量渲染。
    - labels (object, 可选): 按资源身份选择标签来源，并校验值为 string 类型；PodTemplateSpec 与 JobTemplateSpec 委托 base.labels 后覆盖合并 podLabels / jobLabels，PVC 受限模式以 pvcLabels 为唯一来源，PersistentVolumeClaimTemplate 只渲染显式 labels，其余资源原样委托 base.labels。
    - name (string, 可选): generateName 未生效且资源不是嵌套模板或 PersistentVolumeClaimTemplate 时，Namespace 委托 base.rfc 按 RFC1123 校验，IPAddress 委托 base.name 的 ip 模式校验，其余资源按资源身份委托 base.name 渲染，并以带引号标量输出；name 与 fullname 均缺失或为空时中断渲染。
    - namespace (string, 可选): 除嵌套模板、PersistentVolumeClaimTemplate、Namespace、CertificateSigningRequest、ClusterTrustBundle、IPAddress、GatewayClass、IngressClass、ServiceCIDR、PriorityClass、StorageClass、VolumeAttributesClass、StorageVersionMigration、CiliumLoadBalancerIPPool、CiliumL2AnnouncementPolicy、CiliumBGPClusterConfig、CiliumBGPPeerConfig、CiliumBGPAdvertisement、PVC 受限模式与其他集群级资源外，委托 base.namespace 渲染，并以带引号标量输出。

  PVC 模式:
    - 受限模式 (_kind=PersistentVolumeClaim 且 _rkind=StatefulSet 或旧键 _pkind=StatefulSetSpec): 只输出 pvcAnnotations 映射的 annotations、pvcLabels 映射的 labels 与必填 name；generateName、namespace 与其他字段一律忽略。
    - 非受限模式 (_kind=PersistentVolumeClaim 且无有效 _pkind): 与通用资源一致，只输出 annotations、generateName、labels、name 与 namespace 白名单字段；annotations 唯一来源为 annotations，pvcAnnotations 与 pvcLabels 不参与输出且不中断。

  边界:
    - 只输出 annotations、generateName、labels、name 和 namespace，不包含 metadata 外层键。
    - PersistentVolumeClaimTemplate 仅渲染 annotations 与 labels，name、generateName、namespace 一律省略。
    - _pkind 优先于 _kind 决定资源身份，_rkind 描述顶层资源 kind 且只参与 PVC 模式判定；三者均为内部私有字段，固定按字面键读取且不参与别名识别，只读且不进入输出。
    - 专用注解来源、专用标签来源、名称模式和 namespace 排除范围由资源身份决定；除 Namespace 的 RFC1123 名称与 namespace 排除外，其他资源身份行为保持不变。
    - podLabels / jobLabels 在 base.labels 结果上覆盖同名键，缺失时不改变 base.labels 输出；pvcLabels 为 PVC 受限模式唯一标签来源。

  入参: 上下文 map，可包含以下字段:
    - _pkind / _kind / _rkind         (string, 可选)             内部私有资源身份控制字段，_pkind 优先，不参与别名识别
    - annotations                     (object, 可选)  通用资源注解，值必须为 string 类型
    - podAnnotations                  (object, 可选)  PodTemplateSpec 专用注解，值必须为 string 类型
    - jobAnnotations                  (object, 可选)  JobTemplateSpec 专用注解，值必须为 string 类型
    - pvcAnnotations                  (object, 可选)  PersistentVolumeClaim 受限模式专用注解，值必须为 string 类型
    - podLabels                       (object, 可选)  PodTemplateSpec 专用标签，覆盖 base.labels 同名键，值必须为 string 类型
    - jobLabels                       (object, 可选)  JobTemplateSpec 专用标签，覆盖 base.labels 同名键，值必须为 string 类型
    - pvcLabels                       (object, 可选)  PersistentVolumeClaim 受限模式专用标签，值必须为 string 类型
    - generateName / name / fullname / namespace (string, 可选)    标准 ObjectMeta 名称字段
    - labels                          (object, 可选)  用户标签；默认由 base.labels 补齐，PVC 模板仅使用显式标签

  返回值: 可嵌入 metadata 下的 ObjectMeta YAML 字段片段；非法入参中断渲染。

  示例:
    {{- include "definitions.objectMeta" (dict "_kind" "Deployment" "name" "demo") }}
*/ -}}
{{- define "definitions.objectMeta" -}}
  {{- $_rkind := include "base.get" (list . "_rkind" (dict "alias" false)) }}
  {{- $_pkind := include "base.get" (list . "_pkind" (dict "alias" false)) }}
  {{- $_kind := include "base.get" (list . "_kind" (dict "alias" false)) }}
  {{- $effectiveKind := coalesce $_pkind $_kind }}
  {{- $isPvcTemplate := eq $effectiveKind "PersistentVolumeClaimTemplate" }}
  {{- $isPvcRestricted := and (eq $_kind "PersistentVolumeClaim") (or (eq $_pkind "StatefulSetSpec") (eq $_rkind "StatefulSet")) }}

  {{- /* annotations（object）: 按有效资源身份选择专用或通用注解来源。 */ -}}
  {{- $annotationsPath := "annotations" }}
  {{- if $isPvcRestricted }}
    {{- $annotationsPath = "pvcAnnotations" }}

  {{- else if eq $effectiveKind "PodTemplateSpec" }}
    {{- $annotationsPath = "podAnnotations" }}

  {{- else if eq $effectiveKind "JobTemplateSpec" }}
    {{- $annotationsPath = "jobAnnotations" }}
  {{- end }}
  {{- $annotations := include "base.get" (list . $annotationsPath) | fromYaml }}
  {{- if eq (include "base.isFromYamlError" $annotations) "true" }}
    {{- fail (printf "[definitions.objectMeta] %s: base.get returned invalid YAML" $annotationsPath) }}
  {{- end }}
  {{- range $key, $value := $annotations }}
    {{- if not (kindIs "string" $value) }}
      {{- fail (printf "[definitions.objectMeta] %s.%s: expected string type, got %s" $annotationsPath $key (kindOf $value)) }}
    {{- end }}
  {{- end }}
  {{- if $annotations }}
    {{- include "base.field" (list "annotations" $annotations "base.map") }}
  {{- end }}

  {{- $_name := "" }}
  {{- if not $isPvcTemplate }}
    {{- $_name = include "base.string.normalize" (include "base.get" (list . "name")) }}
  {{- end }}
  {{- $_generateName := "" }}
  {{- if and (not $isPvcTemplate) (not $isPvcRestricted) }}
    {{- $_generateName = include "base.string.normalize" (include "base.get" (list . "generateName")) }}
  {{- end }}
  {{- $useGenerateName := and (empty $_name) (not (empty $_generateName)) }}

  {{- /* generateName（string）: 仅在 name 解析为空时按 RFC1035 校验并以带引号标量渲染。 */ -}}
  {{- if $useGenerateName }}
    {{- $generateName := include "base.rfc" (list $_generateName "1035") }}
    {{- include "base.field" (list "generateName" (quote $generateName) "base.rawString") }}
  {{- end }}

  {{- /* labels（object）: PVC 模板只渲染显式 labels；PVC 受限模式以 pvcLabels 为唯一来源；其余资源委托 base.labels 后按身份覆盖合并 podLabels / jobLabels。 */ -}}
  {{- $labels := dict }}
  {{- if $isPvcTemplate }}
    {{- $_labelsParsed := include "base.get" (list . "labels") | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $_labelsParsed) "true" }}
      {{- fail "[definitions.objectMeta] labels: base.get returned invalid YAML" }}
    {{- end }}
    {{- $labels = $_labelsParsed }}

  {{- else if $isPvcRestricted }}
    {{- $_pvcLabels := dict }}
    {{- $_pvcLabelsRaw := include "base.get" (list . "pvcLabels") | trim }}
    {{- if $_pvcLabelsRaw }}
      {{- $_pvcLabelsParsed := $_pvcLabelsRaw | fromYaml }}
      {{- if eq (include "base.isFromYamlError" $_pvcLabelsParsed) "true" }}
        {{- fail "[definitions.objectMeta] pvcLabels: base.get returned invalid YAML" }}
      {{- end }}
      {{- $_pvcLabels = $_pvcLabelsParsed }}
    {{- end }}
    {{- $labels = include "base.labels" (dict "labels" $_pvcLabels "name" $_name) | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $labels) "true" }}
      {{- fail "[definitions.objectMeta] labels: base.labels returned invalid YAML" }}
    {{- end }}

  {{- else }}
    {{- $labels = include "base.labels" . | fromYaml }}
    {{- if eq (include "base.isFromYamlError" $labels) "true" }}
      {{- fail "[definitions.objectMeta] labels: base.labels returned invalid YAML" }}
    {{- end }}
    {{- $_labelsPath := "" }}
    {{- if eq $effectiveKind "PodTemplateSpec" }}
      {{- $_labelsPath = "podLabels" }}

    {{- else if eq $effectiveKind "JobTemplateSpec" }}
      {{- $_labelsPath = "jobLabels" }}
    {{- end }}
    {{- if $_labelsPath }}
      {{- $_labelsRaw := include "base.get" (list . $_labelsPath) | trim }}
      {{- if $_labelsRaw }}
        {{- $_dedicatedLabels := $_labelsRaw | fromYaml }}
        {{- if eq (include "base.isFromYamlError" $_dedicatedLabels) "true" }}
          {{- fail (printf "[definitions.objectMeta] %s: base.get returned invalid YAML" $_labelsPath) }}
        {{- end }}
        {{- $labels = mustMergeOverwrite $labels $_dedicatedLabels }}
      {{- end }}
    {{- end }}
  {{- end }}
  {{- range $key, $value := $labels }}
    {{- if not (kindIs "string" $value) }}
      {{- fail (printf "[definitions.objectMeta] labels.%s: expected string type, got %s" $key (kindOf $value)) }}
    {{- end }}
  {{- end }}
  {{- if $labels }}
    {{- include "base.field" (list "labels" $labels "base.map") }}
  {{- end }}

  {{- /* name（string）: Namespace 委托 base.rfc 按 RFC1123 校验，其余资源按身份委托 base.name；嵌套模板、PVC 模板或 generateName 生效时省略。 */ -}}
  {{- if and (not $useGenerateName) (not (has $effectiveKind (list "PodTemplateSpec" "JobTemplateSpec" "PersistentVolumeClaimTemplate"))) }}
    {{- $nameMode := "name" }}
    {{- if has $effectiveKind (list "ClusterRole" "Role" "ClusterRoleBinding" "RoleBinding") }}
      {{- $nameMode = "rbac" }}

    {{- else if eq $effectiveKind "APIService" }}
      {{- $nameMode = "apiservice" }}

    {{- else if eq $effectiveKind "ClusterTrustBundle" }}
      {{- $nameMode = "clustertrustbundle" }}

    {{- else if eq $effectiveKind "IPAddress" }}
      {{- $nameMode = "ip" }}
    {{- end }}

    {{- $name := "" }}
    {{- if eq $effectiveKind "Namespace" }}
      {{- $_fullname := include "base.string.normalize" (include "base.get" (list . "fullname")) }}
      {{- $name = include "base.rfc" (list (coalesce (trim $_fullname) (trim $_name)) "1123") }}

    {{- else if $isPvcRestricted }}
      {{- $name = include "base.name" (dict "name" $_name) }}

    {{- else if eq $nameMode "name" }}
      {{- $name = include "base.name" . }}

    {{- else }}
      {{- $name = include "base.name" (list . $nameMode) }}
    {{- end }}
    {{- include "base.field" (list "name" (quote $name) "base.rawString") }}
  {{- end }}

  {{- /* namespace（string）: 除嵌套模板、PVC 模板、PVC 受限模式、Namespace、CertificateSigningRequest、ClusterTrustBundle、IPAddress、GatewayClass、IngressClass、ServiceCIDR、PriorityClass、StorageClass、VolumeAttributesClass、StorageVersionMigration、CiliumLoadBalancerIPPool、CiliumL2AnnouncementPolicy、CiliumBGPClusterConfig、CiliumBGPPeerConfig、CiliumBGPAdvertisement、BGPPeerService、BGPPolicyApplyService、BGPPolicyDefinedSetsService、BGPPolicyDefinitionService、JWTAuthProfile、LoxiURL 与其他集群级对象外原样委托 base.namespace。 */ -}}
  {{- if and (not $isPvcRestricted) (not (has $effectiveKind (list "PodTemplateSpec" "JobTemplateSpec" "PersistentVolumeClaimTemplate" "Namespace" "ClusterRole" "ClusterRoleBinding" "CertificateSigningRequest" "ClusterTrustBundle" "IPAddress" "GatewayClass" "IngressClass" "ServiceCIDR" "PriorityClass" "StorageClass" "VolumeAttributesClass" "StorageVersionMigration" "CiliumLoadBalancerIPPool" "CiliumL2AnnouncementPolicy" "CiliumBGPClusterConfig" "CiliumBGPPeerConfig" "CiliumBGPAdvertisement" "BGPPeerService" "BGPPolicyApplyService" "BGPPolicyDefinedSetsService" "BGPPolicyDefinitionService" "JWTAuthProfile" "LoxiURL"))) }}
    {{- $namespace := include "base.namespace" . }}
    {{- include "base.field" (list "namespace" (quote $namespace) "base.rawString") }}
  {{- end }}
{{- end }}
