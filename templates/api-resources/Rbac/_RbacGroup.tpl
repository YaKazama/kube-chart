{{- /*
  渲染命名空间级 RBAC 资源组。

  行为 (按固定资源顺序):
    - ServiceAccount (core/v1): 委托 core.serviceAccount 渲染。
    - Role (rbac.authorization.k8s.io/v1): 委托 rbac.role 渲染。
    - RoleBinding (rbac.authorization.k8s.io/v1): 委托 rbac.roleBinding 渲染。
    - 3 个 YAML 文档按固定顺序输出，文档间以 `---` 分隔，首尾不输出 `---`。

  边界:
    - 顶层输入包含 serviceAccount、role、roleBinding 子 map；缺失、null 或空对象按空 map 处理，非 map、字段非法或关联冲突时中断。
    - 跨资源关联字段在组合入口一次计算：统一 namespace、带 `-ns` 后缀的默认 ServiceAccount 名称、角色与 Binding 名称、roleRef 与 subjects 默认值；显式配置优先。
    - 顶层通用元数据作为三个子 map 的继承默认值，子 map 显式字段优先，不修改调用方上下文。
    - 底层模板失败原样传播；各资源 apiVersion 与 kind 由底层模板固定，不接受输入覆盖。

  入参: map 上下文，包含 serviceAccount、role、roleBinding 与可选顶层通用元数据。

  返回值: 3 个 YAML 文档组成的字符串；非法输入中断渲染。

  示例:
    {{- include "rbac.rbacNsd" (dict "name" "demo") }}
*/ -}}
{{- define "rbac.rbacNsd" -}}
  {{- $_normalized := include "rbac.rbacGroup.compose" (dict "context" . "scope" "ns") | fromYaml -}}
  {{- if eq (include "base.isFromYamlError" $_normalized) "true" -}}
    {{- fail "[rbac.rbacNsd] normalized data: invalid YAML output from rbac.rbacGroup.compose" -}}
  {{- end -}}
  {{- $serviceAccountCtx := get $_normalized "serviceAccount" -}}
  {{- $roleCtx := get $_normalized "role" -}}
  {{- $roleBindingCtx := get $_normalized "roleBinding" -}}
  {{- $_helmEnv := pick . "Chart" "Release" -}}
  {{- range $_key, $_value := $_helmEnv -}}
    {{- $_ := set $serviceAccountCtx $_key $_value -}}
    {{- $_ := set $roleCtx $_key $_value -}}
    {{- $_ := set $roleBindingCtx $_key $_value -}}
  {{- end -}}
  {{- $serviceAccount := include "core.serviceAccount" $serviceAccountCtx | trim -}}
  {{- $role := include "rbac.role" $roleCtx | trim -}}
  {{- $roleBinding := include "rbac.roleBinding" $roleBindingCtx | trim -}}
  {{- join "\n---\n" (list $serviceAccount $role $roleBinding) -}}
{{- end }}


{{- /*
  渲染集群级 RBAC 资源组。

  行为 (按固定资源顺序):
    - ServiceAccount (core/v1): 委托 core.serviceAccount 渲染；仅该资源输出 metadata.namespace。
    - ClusterRole (rbac.authorization.k8s.io/v1): 委托 rbac.clusterRole 渲染；不输出 namespace。
    - ClusterRoleBinding (rbac.authorization.k8s.io/v1): 委托 rbac.clusterRoleBinding 渲染；不输出 namespace。
    - 3 个 YAML 文档按固定顺序输出，文档间以 `---` 分隔，首尾不输出 `---`。

  边界:
    - 顶层输入包含 serviceAccount、role、roleBinding 子 map；缺失、null 或空对象按空 map 处理，非 map、字段非法或关联冲突时中断。
    - 跨资源关联字段在组合入口一次计算：统一 namespace、带 `-cluster` 后缀的默认 ServiceAccount 名称、角色与 Binding 名称、roleRef 与 subjects 默认值；显式配置优先。
    - 集群级禁止将 roleBinding.roleRef.kind 设为 Role，命中时中断报错。
    - 顶层通用元数据作为三个子 map 的继承默认值，子 map 显式字段优先，不修改调用方上下文。
    - 底层模板失败原样传播；各资源 apiVersion 与 kind 由底层模板固定，不接受输入覆盖。

  入参: map 上下文，包含 serviceAccount、role、roleBinding 与可选顶层通用元数据。

  返回值: 3 个 YAML 文档组成的字符串；非法输入中断渲染。

  示例:
    {{- include "rbac.rbacCluster" (dict "name" "demo") }}
*/ -}}
{{- define "rbac.rbacCluster" -}}
  {{- $_normalized := include "rbac.rbacGroup.compose" (dict "context" . "scope" "cluster") | fromYaml -}}
  {{- if eq (include "base.isFromYamlError" $_normalized) "true" -}}
    {{- fail "[rbac.rbacCluster] normalized data: invalid YAML output from rbac.rbacGroup.compose" -}}
  {{- end -}}
  {{- $serviceAccountCtx := get $_normalized "serviceAccount" -}}
  {{- $clusterRoleCtx := get $_normalized "role" -}}
  {{- $clusterRoleBindingCtx := get $_normalized "roleBinding" -}}
  {{- $_helmEnv := pick . "Chart" "Release" -}}
  {{- range $_key, $_value := $_helmEnv -}}
    {{- $_ := set $serviceAccountCtx $_key $_value -}}
    {{- $_ := set $clusterRoleCtx $_key $_value -}}
    {{- $_ := set $clusterRoleBindingCtx $_key $_value -}}
  {{- end -}}
  {{- $serviceAccount := include "core.serviceAccount" $serviceAccountCtx | trim -}}
  {{- $clusterRole := include "rbac.clusterRole" $clusterRoleCtx | trim -}}
  {{- $clusterRoleBinding := include "rbac.clusterRoleBinding" $clusterRoleBindingCtx | trim -}}
  {{- join "\n---\n" (list $serviceAccount $clusterRole $clusterRoleBinding) -}}
{{- end }}


{{- /*
  归一化 RBAC 资源组三个资源的渲染上下文。

  行为:
    - 读取 serviceAccount、role、roleBinding 子 map，合入顶层通用元数据默认值与子 map 显式覆盖，构造隔离上下文。
    - 按作用域计算 ServiceAccount 名称与隔离后缀、统一 namespace、角色与 Binding 名称、roleRef 与 subjects 默认值。
    - 返回包含 serviceAccount、role、roleBinding 三个归一化上下文的 YAML map 字符串；不渲染资源。

  边界:
    - 子 map 缺失、null 或空对象按空 map 处理；非 map 或字段非法时中断，不修改调用方上下文。
    - 作用域为 `ns` 或 `cluster`；namespace 冲突、集群级 roleRef.kind=Role 与后缀后名称不合规时中断。
    - 底层资源字段校验与渲染委托单资源模板；本模板只负责组合关联与元数据归一化。

  入参: dict，包含 context（顶层 map）与 scope（`ns` 或 `cluster`）。

  返回值: 包含 serviceAccount、role、roleBinding 的 YAML 字符串；非法输入中断渲染。

  示例:
    {{- include "rbac.rbacGroup.compose" (dict "context" . "scope" "ns") | fromYaml }}
*/ -}}
{{- define "rbac.rbacGroup.compose" -}}
  {{- $topCtx := get . "context" -}}
  {{- $scope := get . "scope" -}}

  {{- $_serviceAccountParsed := include "base.get" (list $topCtx "serviceAccount") | fromYaml -}}
  {{- if eq (include "base.isFromYamlError" $_serviceAccountParsed) "true" -}}
    {{- fail "[rbac.rbacGroup.compose] serviceAccount: must be map type" -}}
  {{- end -}}
  {{- $serviceAccountCtx := mustDeepCopy $_serviceAccountParsed -}}

  {{- $_roleParsed := include "base.get" (list $topCtx "role") | fromYaml -}}
  {{- if eq (include "base.isFromYamlError" $_roleParsed) "true" -}}
    {{- fail "[rbac.rbacGroup.compose] role: must be map type" -}}
  {{- end -}}
  {{- $roleCtx := mustDeepCopy $_roleParsed -}}

  {{- $_roleBindingParsed := include "base.get" (list $topCtx "roleBinding") | fromYaml -}}
  {{- if eq (include "base.isFromYamlError" $_roleBindingParsed) "true" -}}
    {{- fail "[rbac.rbacGroup.compose] roleBinding: must be map type" -}}
  {{- end -}}
  {{- $roleBindingCtx := mustDeepCopy $_roleBindingParsed -}}

  {{- /* 顶层通用元数据经 base.get 解析后作为最低优先级默认值注入子上下文 .Values.global，由单资源模板按 base.get 来源优先级与子 map 显式字段合并。 */ -}}
  {{- $topMeta := dict -}}

  {{- $_topLabelsParsed := include "base.get" (list $topCtx "labels") | fromYaml -}}
  {{- if eq (include "base.isFromYamlError" $_topLabelsParsed) "true" -}}
    {{- fail "[rbac.rbacGroup.compose] labels: must be map type" -}}
  {{- end -}}
  {{- if $_topLabelsParsed -}}
    {{- $_ := set $topMeta "labels" (mustDeepCopy $_topLabelsParsed) -}}
  {{- end -}}

  {{- $_topAnnotationsParsed := include "base.get" (list $topCtx "annotations") | fromYaml -}}
  {{- if eq (include "base.isFromYamlError" $_topAnnotationsParsed) "true" -}}
    {{- fail "[rbac.rbacGroup.compose] annotations: must be map type" -}}
  {{- end -}}
  {{- if $_topAnnotationsParsed -}}
    {{- $_ := set $topMeta "annotations" (mustDeepCopy $_topAnnotationsParsed) -}}
  {{- end -}}

  {{- $_topGenerateName := include "base.string.normalize" (include "base.get" (list $topCtx "generateName" (dict "type" "toString"))) | trim -}}
  {{- if $_topGenerateName -}}
    {{- $_ := set $topMeta "generateName" $_topGenerateName -}}
  {{- end -}}

  {{- $_topHelmLabels := include "base.string.normalize" (include "base.get" (list $topCtx "helmLabels" (dict "type" "toString"))) | trim -}}
  {{- if $_topHelmLabels -}}
    {{- $_ := set $topMeta "helmLabels" $_topHelmLabels -}}
  {{- end -}}

  {{- $_topJustNameLabel := include "base.string.normalize" (include "base.get" (list $topCtx "justNameLabel" (dict "type" "toString"))) | trim -}}
  {{- if $_topJustNameLabel -}}
    {{- $_ := set $topMeta "justNameLabel" $_topJustNameLabel -}}
  {{- end -}}

  {{- if $topMeta -}}
    {{- range $_childCtx := list $serviceAccountCtx $roleCtx $roleBindingCtx -}}
      {{- $values := dict -}}
      {{- if hasKey $_childCtx "Values" -}}
        {{- $_valuesParsed := get $_childCtx "Values" -}}
        {{- if kindIs "map" $_valuesParsed -}}
          {{- $values = mustDeepCopy $_valuesParsed -}}
        {{- end -}}
      {{- end -}}
      {{- $global := dict -}}
      {{- if hasKey $values "global" -}}
        {{- $_globalParsed := get $values "global" -}}
        {{- if kindIs "map" $_globalParsed -}}
          {{- $global = mustDeepCopy $_globalParsed -}}
        {{- end -}}
      {{- end -}}
      {{- $global = mustMergeOverwrite (mustDeepCopy $topMeta) $global -}}
      {{- $_ := set $values "global" $global -}}
      {{- $_ := set $_childCtx "Values" $values -}}
    {{- end -}}
  {{- end -}}

  {{- $_scopeSuffix := ternary "ns" "cluster" (eq $scope "ns") -}}

  {{- $_serviceAccountFullname := include "base.string.normalize" (include "base.get" (list $serviceAccountCtx "fullname" (dict "type" "toString"))) | trim -}}
  {{- $_serviceAccountName := include "base.string.normalize" (include "base.get" (list $serviceAccountCtx "name" (dict "type" "toString"))) | trim -}}
  {{- $serviceAccountName := "" -}}
  {{- if or $_serviceAccountFullname $_serviceAccountName -}}
    {{- $serviceAccountName = include "base.name" $serviceAccountCtx -}}
  {{- else -}}
    {{- $_baseName := include "base.name" $topCtx -}}
    {{- $_suffixedName := printf "%s-%s" $_baseName $_scopeSuffix -}}
    {{- $serviceAccountName = include "base.name" (list (dict "name" $_suffixedName) "name") -}}
  {{- end -}}
  {{- $_ := set $serviceAccountCtx "name" $serviceAccountName -}}
  {{- $_ := unset $serviceAccountCtx "fullname" -}}
  {{- $_ := unset $serviceAccountCtx "fullnameAlias" -}}
  {{- $_ := unset $serviceAccountCtx "nameAlias" -}}

  {{- $_roleFullname := include "base.string.normalize" (include "base.get" (list $roleCtx "fullname" (dict "type" "toString"))) | trim -}}
  {{- $_roleName := include "base.string.normalize" (include "base.get" (list $roleCtx "name" (dict "type" "toString"))) | trim -}}
  {{- $roleName := "" -}}
  {{- if or $_roleFullname $_roleName -}}
    {{- $roleName = include "base.name" (list $roleCtx "rbac") -}}
  {{- else -}}
    {{- $roleName = include "base.name" (list $topCtx "rbac") -}}
  {{- end -}}
  {{- $_ := set $roleCtx "name" $roleName -}}
  {{- $_ := unset $roleCtx "fullname" -}}
  {{- $_ := unset $roleCtx "fullnameAlias" -}}
  {{- $_ := unset $roleCtx "nameAlias" -}}

  {{- $_roleBindingFullname := include "base.string.normalize" (include "base.get" (list $roleBindingCtx "fullname" (dict "type" "toString"))) | trim -}}
  {{- $_roleBindingName := include "base.string.normalize" (include "base.get" (list $roleBindingCtx "name" (dict "type" "toString"))) | trim -}}
  {{- $bindingName := $roleName -}}
  {{- if or $_roleBindingFullname $_roleBindingName -}}
    {{- $bindingName = include "base.name" (list $roleBindingCtx "rbac") -}}
  {{- end -}}
  {{- $_ := set $roleBindingCtx "name" $bindingName -}}
  {{- $_ := unset $roleBindingCtx "fullname" -}}
  {{- $_ := unset $roleBindingCtx "fullnameAlias" -}}
  {{- $_ := unset $roleBindingCtx "nameAlias" -}}

  {{- $serviceAccountNamespace := "" -}}
  {{- $_serviceAccountNamespaceRaw := include "base.get" (list $serviceAccountCtx "namespace") | trim -}}
  {{- if $_serviceAccountNamespaceRaw -}}
    {{- $serviceAccountNamespace = include "base.namespace" $serviceAccountCtx -}}
  {{- else -}}
    {{- $_topNamespaceRaw := include "base.get" (list $topCtx "namespace") | trim -}}
    {{- if $_topNamespaceRaw -}}
      {{- $serviceAccountNamespace = include "base.namespace" $topCtx -}}
    {{- else -}}
      {{- $serviceAccountNamespace = include "base.namespace" (dict) -}}
    {{- end -}}
  {{- end -}}

  {{- if eq $scope "ns" -}}
    {{- $_roleNamespaceRaw := include "base.get" (list $roleCtx "namespace") | trim -}}
    {{- if $_roleNamespaceRaw -}}
      {{- $_roleNamespace := include "base.namespace" $roleCtx -}}
      {{- if ne $_roleNamespace $serviceAccountNamespace -}}
        {{- fail (printf "[rbac.rbacGroup.compose] role.namespace: '%s' conflicts with unified namespace '%s'" $_roleNamespace $serviceAccountNamespace) -}}
      {{- end -}}
    {{- end -}}

    {{- $_roleBindingNamespaceRaw := include "base.get" (list $roleBindingCtx "namespace") | trim -}}
    {{- if $_roleBindingNamespaceRaw -}}
      {{- $_roleBindingNamespace := include "base.namespace" $roleBindingCtx -}}
      {{- if ne $_roleBindingNamespace $serviceAccountNamespace -}}
        {{- fail (printf "[rbac.rbacGroup.compose] roleBinding.namespace: '%s' conflicts with unified namespace '%s'" $_roleBindingNamespace $serviceAccountNamespace) -}}
      {{- end -}}
    {{- end -}}
  {{- end -}}

  {{- $_ := set $serviceAccountCtx "namespace" $serviceAccountNamespace -}}
  {{- $_ := unset $serviceAccountCtx "namespaceAlias" -}}
  {{- if eq $scope "ns" -}}
    {{- $_ := set $roleCtx "namespace" $serviceAccountNamespace -}}
    {{- $_ := unset $roleCtx "namespaceAlias" -}}
    {{- $_ := set $roleBindingCtx "namespace" $serviceAccountNamespace -}}
    {{- $_ := unset $roleBindingCtx "namespaceAlias" -}}
  {{- else -}}
    {{- $_ := unset $roleCtx "namespace" -}}
    {{- $_ := unset $roleCtx "namespaceAlias" -}}
    {{- $_ := unset $roleBindingCtx "namespace" -}}
    {{- $_ := unset $roleBindingCtx "namespaceAlias" -}}
  {{- end -}}

  {{- $_roleRefParsed := include "base.get" (list $roleBindingCtx "roleRef") | fromYaml -}}
  {{- if eq (include "base.isFromYamlError" $_roleRefParsed) "true" -}}
    {{- fail "[rbac.rbacGroup.compose] roleBinding.roleRef: must be map type" -}}
  {{- end -}}
  {{- $roleRef := mustDeepCopy $_roleRefParsed -}}

  {{- $roleRefKind := ternary "Role" "ClusterRole" (eq $scope "ns") -}}
  {{- $_roleRefKindRaw := include "base.get" (list $roleRef "kind") | trim -}}
  {{- if $_roleRefKindRaw -}}
    {{- $_roleRefKind := include "base.string.normalize" $_roleRefKindRaw | trim -}}
    {{- $roleRefKind = include "base.string.enum" (list $_roleRefKind (list "Role" "ClusterRole")) -}}
  {{- end -}}
  {{- if and (eq $scope "cluster") (eq $roleRefKind "Role") -}}
    {{- fail "[rbac.rbacGroup.compose] roleBinding.roleRef.kind: 'Role' is not allowed when scope is cluster" -}}
  {{- end -}}
  {{- $_ := set $roleRef "kind" $roleRefKind -}}
  {{- $_ := unset $roleRef "kindAlias" -}}

  {{- $_roleRefApiGroupRaw := include "base.get" (list $roleRef "apiGroup") | trim -}}
  {{- if not $_roleRefApiGroupRaw -}}
    {{- $_ := set $roleRef "apiGroup" "rbac.authorization.k8s.io" -}}
    {{- $_ := unset $roleRef "apiGroupAlias" -}}
  {{- end -}}

  {{- $_roleRefNameRaw := include "base.get" (list $roleRef "name") | trim -}}
  {{- if not $_roleRefNameRaw -}}
    {{- $_ := set $roleRef "name" $roleName -}}
    {{- $_ := unset $roleRef "nameAlias" -}}
  {{- end -}}

  {{- $_ := set $roleBindingCtx "roleRef" $roleRef -}}
  {{- $_ := unset $roleBindingCtx "roleRefAlias" -}}

  {{- $_subjectsParsed := include "base.get" (list $roleBindingCtx "subjects") | fromYamlArray -}}
  {{- if eq (include "base.isFromYamlArrayError" $_subjectsParsed) "true" -}}
    {{- fail "[rbac.rbacGroup.compose] roleBinding.subjects: must be array type" -}}
  {{- end -}}
  {{- $subjects := list -}}
  {{- if not $_subjectsParsed -}}
    {{- $subjects = list (dict "kind" "ServiceAccount" "name" $serviceAccountName "namespace" $serviceAccountNamespace) -}}
  {{- else -}}
    {{- range $_item := $_subjectsParsed -}}
      {{- if not (kindIs "map" $_item) -}}
        {{- $subjects = mustAppend $subjects $_item -}}
      {{- else -}}
        {{- $_subject := mustDeepCopy $_item -}}
        {{- $_subjectKindRaw := include "base.get" (list $_subject "kind") | trim -}}
        {{- if $_subjectKindRaw -}}
          {{- $_subjectKind := include "base.string.normalize" $_subjectKindRaw | trim | lower -}}
          {{- if eq $_subjectKind "serviceaccount" -}}
            {{- if not (include "base.get" (list $_subject "name") | trim) -}}
              {{- $_ := set $_subject "name" $serviceAccountName -}}
              {{- $_ := unset $_subject "nameAlias" -}}
            {{- end -}}
            {{- if not (include "base.get" (list $_subject "namespace") | trim) -}}
              {{- $_ := set $_subject "namespace" $serviceAccountNamespace -}}
              {{- $_ := unset $_subject "namespaceAlias" -}}
            {{- end -}}
          {{- end -}}
        {{- end -}}
        {{- $subjects = mustAppend $subjects $_subject -}}
      {{- end -}}
    {{- end -}}
  {{- end -}}
  {{- $_ := set $roleBindingCtx "subjects" $subjects -}}
  {{- $_ := unset $roleBindingCtx "subjectsAlias" -}}

  {{- toYamlPretty (dict "serviceAccount" $serviceAccountCtx "role" $roleCtx "roleBinding" $roleBindingCtx) -}}
{{- end }}
