{{- /*
  渲染 Kustomize Kustomization 资源。

  行为 (按 Kustomization API 字段顺序):
    - apiVersion/kustomize.config.k8s.io/v1beta1 与 kind/Kustomization: 固定头部。
    - metadata (ObjectMeta, 可选): 委托 metadata。
    - openapi (object, 可选): 委托 openAPI。
    - namePrefix/nameSuffix/namespace (string, 可选): 名称前后缀与命名空间。
    - commonLabels (object, 可选): 全局标签映射，委托 stringMap。
    - labels (Label array, 可选): 标签与选择器列表，逐项委托 label。
    - commonAnnotations (object, 可选): 全局注解映射，委托 stringMap。
    - patchesStrategicMerge (string array, 可选): 旧版战略合并补丁路径/内联列表。
    - patchesJson6902 (Patch array, 可选): 旧版 JSON6902 补丁列表，逐项委托 patch 并校验 target.name。
    - patches (Patch array, 可选): 补丁列表，逐项委托 patch。
    - images (Image array, 可选): 镜像覆盖列表，逐项委托 image。
    - replacements (ReplacementField array, 可选): 字段替换列表，逐项委托 replacement。
    - replicas (Replica array, 可选): 副本数列表，逐项委托 replica。
    - vars (Var array, 可选): 变量列表，逐项委托 var。
    - sortOptions (SortOptions, 可选): 资源排序选项，委托 sortOptions。
    - resources (string array, 可选): 资源文件/目录/URL 列表。
    - components (string array, 可选): Component 路径列表。
    - crds (string array, 可选): CRD/OpenAPI 定义路径列表。
    - bases (string array, 可选): 旧版 base 路径列表。
    - configMapGenerator (ConfigMapArgs array, 可选): ConfigMap 生成器列表，逐项委托 configMapGenerator。
    - secretGenerator (SecretArgs array, 可选): Secret 生成器列表，逐项委托 secretGenerator。
    - helmGlobals (HelmGlobals, 可选): Helm 全局配置，委托 helmGlobals。
    - helmCharts (HelmChart array, 可选): Helm Chart 列表，逐项委托 helmChart。
    - generatorOptions (GeneratorOptions, 可选): 全局生成器选项，委托 generatorOptions。
    - configurations (string array, 可选): 转换器配置路径列表。
    - generators (string array, 可选): 自定义生成器路径/内联配置列表。
    - transformers (string array, 可选): 自定义转换器路径/内联配置列表。
    - validators (string array, 可选): 自定义校验器路径/内联配置列表。
    - buildMetadata (string array, 可选): 构建元数据选项列表，枚举归一化。

  边界: 只输出单个 Kustomization YAML 文档，不输出 status、文档分隔符或弃用警告；未知字段静默忽略；不解析文件内容与运行期语义。
  入参: 可写 map 上下文，字段位于上下文自身。
  返回值: 单个 kustomize.config.k8s.io/v1beta1 Kustomization YAML 字符串。
  示例: {{- include "kustomize.kustomization" (dict "namePrefix" "demo-" "resources" (list "deployment.yaml")) }}
*/ -}}
{{- define "kustomize.kustomization" -}}
  {{- $root := . -}}
  {{- $_ := set . "_rkind" "Kustomization" -}}
  {{- $_ := set . "_kind" "Kustomization" -}}
  {{- $_ := unset . "_pkind" -}}

  {{- nindent 0 "" -}}apiVersion: "kustomize.config.k8s.io/v1beta1"
  {{- nindent 0 "" -}}kind: "Kustomization"

  {{- /* metadata（ObjectMeta, 可选）: Kustomization 元数据。 */ -}}
  {{- $_metadataRaw := include "base.get" (list $root "metadata") -}}
  {{- if ne (trim $_metadataRaw) "" -}}
    {{- $_metadataParsed := $_metadataRaw | fromYaml -}}
    {{- if eq (include "base.isFromYamlError" $_metadataParsed) "true" -}}
      {{- fail "[kustomize.kustomization] metadata: must be object type" -}}
    {{- end -}}
    {{- if $_metadataParsed -}}
      {{- $_metadata := include "kustomize.definitions.metadata" $_metadataParsed | fromYaml -}}
      {{- if eq (include "base.isFromYamlError" $_metadata) "true" -}}
        {{- fail "[kustomize.kustomization] metadata: kustomize.definitions.metadata returned invalid YAML" -}}
      {{- end -}}
      {{- if $_metadata -}}
        {{- include "base.field" (list "metadata" $_metadata "base.map") -}}
      {{- end -}}
    {{- end -}}
  {{- end -}}

  {{- /* openapi（object, 可选）: OpenAPI schema 配置。 */ -}}
  {{- $_openapiRaw := include "base.get" (list $root "openapi") -}}
  {{- if ne (trim $_openapiRaw) "" -}}
    {{- $_openapiParsed := $_openapiRaw | fromYaml -}}
    {{- if eq (include "base.isFromYamlError" $_openapiParsed) "true" -}}
      {{- fail "[kustomize.kustomization] openapi: must be object type" -}}
    {{- end -}}
    {{- if $_openapiParsed -}}
      {{- $_openapi := include "kustomize.definitions.openAPI" $_openapiParsed | fromYaml -}}
      {{- if eq (include "base.isFromYamlError" $_openapi) "true" -}}
        {{- fail "[kustomize.kustomization] openapi: kustomize.definitions.openAPI returned invalid YAML" -}}
      {{- end -}}
      {{- if $_openapi -}}
        {{- include "base.field" (list "openapi" $_openapi "base.map") -}}
      {{- end -}}
    {{- end -}}
  {{- end -}}

  {{- /* namePrefix（string, 可选）: 资源名称前缀。 */ -}}
  {{- $_namePrefixRaw := include "base.get" (list $root "namePrefix") -}}
  {{- $namePrefix := include "base.string.normalize" $_namePrefixRaw | trim -}}
  {{- if $namePrefix -}}
    {{- include "base.field" (list "namePrefix" $namePrefix) -}}
  {{- end -}}

  {{- /* nameSuffix（string, 可选）: 资源名称后缀。 */ -}}
  {{- $_nameSuffixRaw := include "base.get" (list $root "nameSuffix") -}}
  {{- $nameSuffix := include "base.string.normalize" $_nameSuffixRaw | trim -}}
  {{- if $nameSuffix -}}
    {{- include "base.field" (list "nameSuffix" $nameSuffix) -}}
  {{- end -}}

  {{- /* namespace（string, 可选）: 资源命名空间。 */ -}}
  {{- $_namespaceRaw := include "base.get" (list $root "namespace") -}}
  {{- $namespace := include "base.string.normalize" $_namespaceRaw | trim -}}
  {{- if $namespace -}}
    {{- include "base.field" (list "namespace" $namespace) -}}
  {{- end -}}

  {{- /* commonLabels（object, 可选）: 全局标签映射。 */ -}}
  {{- $_commonLabelsRaw := include "base.get" (list $root "commonLabels") -}}
  {{- if ne (trim $_commonLabelsRaw) "" -}}
    {{- $_commonLabelsParsed := $_commonLabelsRaw | fromYaml -}}
    {{- if eq (include "base.isFromYamlError" $_commonLabelsParsed) "true" -}}
      {{- fail "[kustomize.kustomization] commonLabels: must be object type" -}}
    {{- end -}}
    {{- if $_commonLabelsParsed -}}
      {{- $_commonLabels := include "kustomize.definitions.stringMap" $_commonLabelsParsed | fromYaml -}}
      {{- if eq (include "base.isFromYamlError" $_commonLabels) "true" -}}
        {{- fail "[kustomize.kustomization] commonLabels: kustomize.definitions.stringMap returned invalid YAML" -}}
      {{- end -}}
      {{- if $_commonLabels -}}
        {{- include "base.field" (list "commonLabels" $_commonLabels "base.map") -}}
      {{- end -}}
    {{- end -}}
  {{- end -}}

  {{- /* labels（Label array, 可选）: 标签与可选选择器列表。 */ -}}
  {{- $_labelsParsed := include "base.get" (list $root "labels") | fromYamlArray -}}
  {{- if eq (include "base.isFromYamlArrayError" $_labelsParsed) "true" -}}
    {{- fail "[kustomize.kustomization] labels: must be array type" -}}
  {{- end -}}
  {{- $labels := list -}}
  {{- range $index, $_item := $_labelsParsed -}}
    {{- if not (kindIs "map" $_item) -}}
      {{- fail (printf "[kustomize.kustomization] labels[%d]: must be object type, got '%s'" $index (kindOf $_item)) -}}
    {{- end -}}
    {{- if not $_item -}}
      {{- fail (printf "[kustomize.kustomization] labels[%d]: must not be empty" $index) -}}
    {{- end -}}
    {{- $_rendered := include "kustomize.definitions.label" $_item | fromYaml -}}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" -}}
      {{- fail (printf "[kustomize.kustomization] labels[%d]: kustomize.definitions.label returned invalid YAML" $index) -}}
    {{- end -}}
    {{- if not $_rendered -}}
      {{- fail (printf "[kustomize.kustomization] labels[%d]: kustomize.definitions.label returned empty output" $index) -}}
    {{- end -}}
    {{- $labels = mustAppend $labels $_rendered -}}
  {{- end -}}
  {{- if $labels -}}
    {{- include "base.field" (list "labels" $labels "base.slice") -}}
  {{- end -}}

  {{- /* commonAnnotations（object, 可选）: 全局注解映射。 */ -}}
  {{- $_commonAnnotationsRaw := include "base.get" (list $root "commonAnnotations") -}}
  {{- if ne (trim $_commonAnnotationsRaw) "" -}}
    {{- $_commonAnnotationsParsed := $_commonAnnotationsRaw | fromYaml -}}
    {{- if eq (include "base.isFromYamlError" $_commonAnnotationsParsed) "true" -}}
      {{- fail "[kustomize.kustomization] commonAnnotations: must be object type" -}}
    {{- end -}}
    {{- if $_commonAnnotationsParsed -}}
      {{- $_commonAnnotations := include "kustomize.definitions.stringMap" $_commonAnnotationsParsed | fromYaml -}}
      {{- if eq (include "base.isFromYamlError" $_commonAnnotations) "true" -}}
        {{- fail "[kustomize.kustomization] commonAnnotations: kustomize.definitions.stringMap returned invalid YAML" -}}
      {{- end -}}
      {{- if $_commonAnnotations -}}
        {{- include "base.field" (list "commonAnnotations" $_commonAnnotations "base.map") -}}
      {{- end -}}
    {{- end -}}
  {{- end -}}

  {{- /* patchesStrategicMerge（string array, 可选）: 旧版战略合并补丁列表。 */ -}}
  {{- $_patchesStrategicMergeParsed := include "base.get" (list $root "patchesStrategicMerge") | fromYamlArray -}}
  {{- if eq (include "base.isFromYamlArrayError" $_patchesStrategicMergeParsed) "true" -}}
    {{- fail "[kustomize.kustomization] patchesStrategicMerge: must be array type" -}}
  {{- end -}}
  {{- $patchesStrategicMerge := list -}}
  {{- range $index, $_item := $_patchesStrategicMergeParsed -}}
    {{- if not (kindIs "string" $_item) -}}
      {{- fail (printf "[kustomize.kustomization] patchesStrategicMerge[%d]: must be string type, got '%s'" $index (kindOf $_item)) -}}
    {{- end -}}
    {{- $item := trim $_item -}}
    {{- if eq $item "" -}}
      {{- fail (printf "[kustomize.kustomization] patchesStrategicMerge[%d]: must not be empty" $index) -}}
    {{- end -}}
    {{- $patchesStrategicMerge = mustAppend $patchesStrategicMerge $item -}}
  {{- end -}}
  {{- if $patchesStrategicMerge -}}
    {{- include "base.field" (list "patchesStrategicMerge" $patchesStrategicMerge "base.slice") -}}
  {{- end -}}

  {{- /* patchesJson6902（Patch array, 可选）: 旧版 JSON6902 补丁列表。 */ -}}
  {{- $_patchesJson6902Parsed := include "base.get" (list $root "patchesJson6902") | fromYamlArray -}}
  {{- if eq (include "base.isFromYamlArrayError" $_patchesJson6902Parsed) "true" -}}
    {{- fail "[kustomize.kustomization] patchesJson6902: must be array type" -}}
  {{- end -}}
  {{- $patchesJson6902 := list -}}
  {{- range $index, $_item := $_patchesJson6902Parsed -}}
    {{- if not (kindIs "map" $_item) -}}
      {{- fail (printf "[kustomize.kustomization] patchesJson6902[%d]: must be object type, got '%s'" $index (kindOf $_item)) -}}
    {{- end -}}
    {{- if not $_item -}}
      {{- fail (printf "[kustomize.kustomization] patchesJson6902[%d]: must not be empty" $index) -}}
    {{- end -}}
    {{- $_targetProbe := include "base.get" (list $_item "target") -}}
    {{- if eq (trim $_targetProbe) "" -}}
      {{- fail (printf "[kustomize.kustomization] patchesJson6902[%d].target: required field is missing or empty" $index) -}}
    {{- end -}}
    {{- $_targetProbeParsed := $_targetProbe | fromYaml -}}
    {{- if eq (include "base.isFromYamlError" $_targetProbeParsed) "true" -}}
      {{- fail (printf "[kustomize.kustomization] patchesJson6902[%d].target: must be object type" $index) -}}
    {{- end -}}
    {{- if not $_targetProbeParsed -}}
      {{- fail (printf "[kustomize.kustomization] patchesJson6902[%d].target: required field is missing or empty" $index) -}}
    {{- end -}}
    {{- $_targetRaw := include "base.get" (list $_item "target" (dict "required" true)) -}}
    {{- $_targetParsed := $_targetRaw | fromYaml -}}
    {{- if eq (include "base.isFromYamlError" $_targetParsed) "true" -}}
      {{- fail (printf "[kustomize.kustomization] patchesJson6902[%d].target: must be object type" $index) -}}
    {{- end -}}
    {{- if not $_targetParsed -}}
      {{- fail (printf "[kustomize.kustomization] patchesJson6902[%d].target: required field is missing or empty" $index) -}}
    {{- end -}}
    {{- $_targetNameProbe := include "base.get" (list $_targetParsed "name") -}}
    {{- if eq (trim $_targetNameProbe) "" -}}
      {{- fail (printf "[kustomize.kustomization] patchesJson6902[%d].target.name: required field is missing or empty" $index) -}}
    {{- end -}}
    {{- $_targetName := include "base.string.normalize" $_targetNameProbe | trim -}}
    {{- if eq $_targetName "" -}}
      {{- fail (printf "[kustomize.kustomization] patchesJson6902[%d].target.name: required field is missing or empty" $index) -}}
    {{- end -}}
    {{- $_targetNameRaw := include "base.get" (list $_targetParsed "name" (dict "required" true)) -}}
    {{- $_targetNameRequired := include "base.string.normalize" $_targetNameRaw | trim -}}
    {{- if eq $_targetNameRequired "" -}}
      {{- fail (printf "[kustomize.kustomization] patchesJson6902[%d].target.name: required field is missing or empty" $index) -}}
    {{- end -}}
    {{- $_rendered := include "kustomize.definitions.patch" $_item | fromYaml -}}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" -}}
      {{- fail (printf "[kustomize.kustomization] patchesJson6902[%d]: kustomize.definitions.patch returned invalid YAML" $index) -}}
    {{- end -}}
    {{- if not $_rendered -}}
      {{- fail (printf "[kustomize.kustomization] patchesJson6902[%d]: kustomize.definitions.patch returned empty output" $index) -}}
    {{- end -}}
    {{- $patchesJson6902 = mustAppend $patchesJson6902 $_rendered -}}
  {{- end -}}
  {{- if $patchesJson6902 -}}
    {{- include "base.field" (list "patchesJson6902" $patchesJson6902 "base.slice") -}}
  {{- end -}}

  {{- /* patches（Patch array, 可选）: 补丁列表。 */ -}}
  {{- $_patchesParsed := include "base.get" (list $root "patches") | fromYamlArray -}}
  {{- if eq (include "base.isFromYamlArrayError" $_patchesParsed) "true" -}}
    {{- fail "[kustomize.kustomization] patches: must be array type" -}}
  {{- end -}}
  {{- $patches := list -}}
  {{- range $index, $_item := $_patchesParsed -}}
    {{- if not (kindIs "map" $_item) -}}
      {{- fail (printf "[kustomize.kustomization] patches[%d]: must be object type, got '%s'" $index (kindOf $_item)) -}}
    {{- end -}}
    {{- if not $_item -}}
      {{- fail (printf "[kustomize.kustomization] patches[%d]: must not be empty" $index) -}}
    {{- end -}}
    {{- $_rendered := include "kustomize.definitions.patch" $_item | fromYaml -}}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" -}}
      {{- fail (printf "[kustomize.kustomization] patches[%d]: kustomize.definitions.patch returned invalid YAML" $index) -}}
    {{- end -}}
    {{- if not $_rendered -}}
      {{- fail (printf "[kustomize.kustomization] patches[%d]: kustomize.definitions.patch returned empty output" $index) -}}
    {{- end -}}
    {{- $patches = mustAppend $patches $_rendered -}}
  {{- end -}}
  {{- if $patches -}}
    {{- include "base.field" (list "patches" $patches "base.slice") -}}
  {{- end -}}

  {{- /* images（Image array, 可选）: 镜像覆盖列表。 */ -}}
  {{- $_imagesParsed := include "base.get" (list $root "images") | fromYamlArray -}}
  {{- if eq (include "base.isFromYamlArrayError" $_imagesParsed) "true" -}}
    {{- fail "[kustomize.kustomization] images: must be array type" -}}
  {{- end -}}
  {{- $images := list -}}
  {{- range $index, $_item := $_imagesParsed -}}
    {{- if not (kindIs "map" $_item) -}}
      {{- fail (printf "[kustomize.kustomization] images[%d]: must be object type, got '%s'" $index (kindOf $_item)) -}}
    {{- end -}}
    {{- if not $_item -}}
      {{- fail (printf "[kustomize.kustomization] images[%d]: must not be empty" $index) -}}
    {{- end -}}
    {{- $_rendered := include "kustomize.definitions.image" $_item | fromYaml -}}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" -}}
      {{- fail (printf "[kustomize.kustomization] images[%d]: kustomize.definitions.image returned invalid YAML" $index) -}}
    {{- end -}}
    {{- if not $_rendered -}}
      {{- fail (printf "[kustomize.kustomization] images[%d]: kustomize.definitions.image returned empty output" $index) -}}
    {{- end -}}
    {{- $images = mustAppend $images $_rendered -}}
  {{- end -}}
  {{- if $images -}}
    {{- include "base.field" (list "images" $images "base.slice") -}}
  {{- end -}}

  {{- /* replacements（ReplacementField array, 可选）: 字段替换列表。 */ -}}
  {{- $_replacementsParsed := include "base.get" (list $root "replacements") | fromYamlArray -}}
  {{- if eq (include "base.isFromYamlArrayError" $_replacementsParsed) "true" -}}
    {{- fail "[kustomize.kustomization] replacements: must be array type" -}}
  {{- end -}}
  {{- $replacements := list -}}
  {{- range $index, $_item := $_replacementsParsed -}}
    {{- if not (kindIs "map" $_item) -}}
      {{- fail (printf "[kustomize.kustomization] replacements[%d]: must be object type, got '%s'" $index (kindOf $_item)) -}}
    {{- end -}}
    {{- if not $_item -}}
      {{- fail (printf "[kustomize.kustomization] replacements[%d]: must not be empty" $index) -}}
    {{- end -}}
    {{- $_rendered := include "kustomize.definitions.replacement" $_item | fromYaml -}}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" -}}
      {{- fail (printf "[kustomize.kustomization] replacements[%d]: kustomize.definitions.replacement returned invalid YAML" $index) -}}
    {{- end -}}
    {{- if not $_rendered -}}
      {{- fail (printf "[kustomize.kustomization] replacements[%d]: kustomize.definitions.replacement returned empty output" $index) -}}
    {{- end -}}
    {{- $replacements = mustAppend $replacements $_rendered -}}
  {{- end -}}
  {{- if $replacements -}}
    {{- include "base.field" (list "replacements" $replacements "base.slice") -}}
  {{- end -}}

  {{- /* replicas（Replica array, 可选）: 副本数列表。 */ -}}
  {{- $_replicasParsed := include "base.get" (list $root "replicas") | fromYamlArray -}}
  {{- if eq (include "base.isFromYamlArrayError" $_replicasParsed) "true" -}}
    {{- fail "[kustomize.kustomization] replicas: must be array type" -}}
  {{- end -}}
  {{- $replicas := list -}}
  {{- range $index, $_item := $_replicasParsed -}}
    {{- if not (kindIs "map" $_item) -}}
      {{- fail (printf "[kustomize.kustomization] replicas[%d]: must be object type, got '%s'" $index (kindOf $_item)) -}}
    {{- end -}}
    {{- if not $_item -}}
      {{- fail (printf "[kustomize.kustomization] replicas[%d]: must not be empty" $index) -}}
    {{- end -}}
    {{- $_rendered := include "kustomize.definitions.replica" $_item | fromYaml -}}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" -}}
      {{- fail (printf "[kustomize.kustomization] replicas[%d]: kustomize.definitions.replica returned invalid YAML" $index) -}}
    {{- end -}}
    {{- if not $_rendered -}}
      {{- fail (printf "[kustomize.kustomization] replicas[%d]: kustomize.definitions.replica returned empty output" $index) -}}
    {{- end -}}
    {{- $replicas = mustAppend $replicas $_rendered -}}
  {{- end -}}
  {{- if $replicas -}}
    {{- include "base.field" (list "replicas" $replicas "base.slice") -}}
  {{- end -}}

  {{- /* vars（Var array, 可选）: 变量列表。 */ -}}
  {{- $_varsParsed := include "base.get" (list $root "vars") | fromYamlArray -}}
  {{- if eq (include "base.isFromYamlArrayError" $_varsParsed) "true" -}}
    {{- fail "[kustomize.kustomization] vars: must be array type" -}}
  {{- end -}}
  {{- $vars := list -}}
  {{- range $index, $_item := $_varsParsed -}}
    {{- if not (kindIs "map" $_item) -}}
      {{- fail (printf "[kustomize.kustomization] vars[%d]: must be object type, got '%s'" $index (kindOf $_item)) -}}
    {{- end -}}
    {{- if not $_item -}}
      {{- fail (printf "[kustomize.kustomization] vars[%d]: must not be empty" $index) -}}
    {{- end -}}
    {{- $_rendered := include "kustomize.definitions.var" $_item | fromYaml -}}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" -}}
      {{- fail (printf "[kustomize.kustomization] vars[%d]: kustomize.definitions.var returned invalid YAML" $index) -}}
    {{- end -}}
    {{- if not $_rendered -}}
      {{- fail (printf "[kustomize.kustomization] vars[%d]: kustomize.definitions.var returned empty output" $index) -}}
    {{- end -}}
    {{- $vars = mustAppend $vars $_rendered -}}
  {{- end -}}
  {{- if $vars -}}
    {{- include "base.field" (list "vars" $vars "base.slice") -}}
  {{- end -}}

  {{- /* sortOptions（SortOptions, 可选）: 资源排序选项。 */ -}}
  {{- $_sortOptionsRaw := include "base.get" (list $root "sortOptions") -}}
  {{- if ne (trim $_sortOptionsRaw) "" -}}
    {{- $_sortOptionsParsed := $_sortOptionsRaw | fromYaml -}}
    {{- if eq (include "base.isFromYamlError" $_sortOptionsParsed) "true" -}}
      {{- fail "[kustomize.kustomization] sortOptions: must be object type" -}}
    {{- end -}}
    {{- if $_sortOptionsParsed -}}
      {{- $_sortOptions := include "kustomize.definitions.sortOptions" $_sortOptionsParsed | fromYaml -}}
      {{- if eq (include "base.isFromYamlError" $_sortOptions) "true" -}}
        {{- fail "[kustomize.kustomization] sortOptions: kustomize.definitions.sortOptions returned invalid YAML" -}}
      {{- end -}}
      {{- if $_sortOptions -}}
        {{- include "base.field" (list "sortOptions" $_sortOptions "base.map") -}}
      {{- end -}}
    {{- end -}}
  {{- end -}}

  {{- /* resources/components/crds/bases（string array, 可选）: 资源输入路径列表。 */ -}}
  {{- range $field := list "resources" "components" "crds" "bases" -}}
    {{- $_parsed := include "base.get" (list $root $field) | fromYamlArray -}}
    {{- if eq (include "base.isFromYamlArrayError" $_parsed) "true" -}}
      {{- fail (printf "[kustomize.kustomization] %s: must be array type" $field) -}}
    {{- end -}}
    {{- $items := list -}}
    {{- range $index, $_item := $_parsed -}}
      {{- if not (kindIs "string" $_item) -}}
        {{- fail (printf "[kustomize.kustomization] %s[%d]: must be string type, got '%s'" $field $index (kindOf $_item)) -}}
      {{- end -}}
      {{- $item := trim $_item -}}
      {{- if eq $item "" -}}
        {{- fail (printf "[kustomize.kustomization] %s[%d]: must not be empty" $field $index) -}}
      {{- end -}}
      {{- $items = mustAppend $items $item -}}
    {{- end -}}
    {{- if $items -}}
      {{- include "base.field" (list $field $items "base.slice") -}}
    {{- end -}}
  {{- end -}}

  {{- /* configMapGenerator（ConfigMapArgs array, 可选）: ConfigMap 生成器列表。 */ -}}
  {{- $_configMapGeneratorParsed := include "base.get" (list $root "configMapGenerator") | fromYamlArray -}}
  {{- if eq (include "base.isFromYamlArrayError" $_configMapGeneratorParsed) "true" -}}
    {{- fail "[kustomize.kustomization] configMapGenerator: must be array type" -}}
  {{- end -}}
  {{- $configMapGenerator := list -}}
  {{- range $index, $_item := $_configMapGeneratorParsed -}}
    {{- if not (kindIs "map" $_item) -}}
      {{- fail (printf "[kustomize.kustomization] configMapGenerator[%d]: must be object type, got '%s'" $index (kindOf $_item)) -}}
    {{- end -}}
    {{- if not $_item -}}
      {{- fail (printf "[kustomize.kustomization] configMapGenerator[%d]: must not be empty" $index) -}}
    {{- end -}}
    {{- $_rendered := include "kustomize.definitions.configMapGenerator" $_item | fromYaml -}}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" -}}
      {{- fail (printf "[kustomize.kustomization] configMapGenerator[%d]: kustomize.definitions.configMapGenerator returned invalid YAML" $index) -}}
    {{- end -}}
    {{- if not $_rendered -}}
      {{- fail (printf "[kustomize.kustomization] configMapGenerator[%d]: kustomize.definitions.configMapGenerator returned empty output" $index) -}}
    {{- end -}}
    {{- $configMapGenerator = mustAppend $configMapGenerator $_rendered -}}
  {{- end -}}
  {{- if $configMapGenerator -}}
    {{- include "base.field" (list "configMapGenerator" $configMapGenerator "base.slice") -}}
  {{- end -}}

  {{- /* secretGenerator（SecretArgs array, 可选）: Secret 生成器列表。 */ -}}
  {{- $_secretGeneratorParsed := include "base.get" (list $root "secretGenerator") | fromYamlArray -}}
  {{- if eq (include "base.isFromYamlArrayError" $_secretGeneratorParsed) "true" -}}
    {{- fail "[kustomize.kustomization] secretGenerator: must be array type" -}}
  {{- end -}}
  {{- $secretGenerator := list -}}
  {{- range $index, $_item := $_secretGeneratorParsed -}}
    {{- if not (kindIs "map" $_item) -}}
      {{- fail (printf "[kustomize.kustomization] secretGenerator[%d]: must be object type, got '%s'" $index (kindOf $_item)) -}}
    {{- end -}}
    {{- if not $_item -}}
      {{- fail (printf "[kustomize.kustomization] secretGenerator[%d]: must not be empty" $index) -}}
    {{- end -}}
    {{- $_rendered := include "kustomize.definitions.secretGenerator" $_item | fromYaml -}}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" -}}
      {{- fail (printf "[kustomize.kustomization] secretGenerator[%d]: kustomize.definitions.secretGenerator returned invalid YAML" $index) -}}
    {{- end -}}
    {{- if not $_rendered -}}
      {{- fail (printf "[kustomize.kustomization] secretGenerator[%d]: kustomize.definitions.secretGenerator returned empty output" $index) -}}
    {{- end -}}
    {{- $secretGenerator = mustAppend $secretGenerator $_rendered -}}
  {{- end -}}
  {{- if $secretGenerator -}}
    {{- include "base.field" (list "secretGenerator" $secretGenerator "base.slice") -}}
  {{- end -}}

  {{- /* helmGlobals（HelmGlobals, 可选）: Helm 全局配置。 */ -}}
  {{- $_helmGlobalsRaw := include "base.get" (list $root "helmGlobals") -}}
  {{- if ne (trim $_helmGlobalsRaw) "" -}}
    {{- $_helmGlobalsParsed := $_helmGlobalsRaw | fromYaml -}}
    {{- if eq (include "base.isFromYamlError" $_helmGlobalsParsed) "true" -}}
      {{- fail "[kustomize.kustomization] helmGlobals: must be object type" -}}
    {{- end -}}
    {{- if $_helmGlobalsParsed -}}
      {{- $_helmGlobals := include "kustomize.definitions.helmGlobals" $_helmGlobalsParsed | fromYaml -}}
      {{- if eq (include "base.isFromYamlError" $_helmGlobals) "true" -}}
        {{- fail "[kustomize.kustomization] helmGlobals: kustomize.definitions.helmGlobals returned invalid YAML" -}}
      {{- end -}}
      {{- if $_helmGlobals -}}
        {{- include "base.field" (list "helmGlobals" $_helmGlobals "base.map") -}}
      {{- end -}}
    {{- end -}}
  {{- end -}}

  {{- /* helmCharts（HelmChart array, 可选）: Helm Chart 列表。 */ -}}
  {{- $_helmChartsParsed := include "base.get" (list $root "helmCharts") | fromYamlArray -}}
  {{- if eq (include "base.isFromYamlArrayError" $_helmChartsParsed) "true" -}}
    {{- fail "[kustomize.kustomization] helmCharts: must be array type" -}}
  {{- end -}}
  {{- $helmCharts := list -}}
  {{- range $index, $_item := $_helmChartsParsed -}}
    {{- if not (kindIs "map" $_item) -}}
      {{- fail (printf "[kustomize.kustomization] helmCharts[%d]: must be object type, got '%s'" $index (kindOf $_item)) -}}
    {{- end -}}
    {{- if not $_item -}}
      {{- fail (printf "[kustomize.kustomization] helmCharts[%d]: must not be empty" $index) -}}
    {{- end -}}
    {{- $_rendered := include "kustomize.definitions.helmChart" $_item | fromYaml -}}
    {{- if eq (include "base.isFromYamlError" $_rendered) "true" -}}
      {{- fail (printf "[kustomize.kustomization] helmCharts[%d]: kustomize.definitions.helmChart returned invalid YAML" $index) -}}
    {{- end -}}
    {{- if not $_rendered -}}
      {{- fail (printf "[kustomize.kustomization] helmCharts[%d]: kustomize.definitions.helmChart returned empty output" $index) -}}
    {{- end -}}
    {{- $helmCharts = mustAppend $helmCharts $_rendered -}}
  {{- end -}}
  {{- if $helmCharts -}}
    {{- include "base.field" (list "helmCharts" $helmCharts "base.slice") -}}
  {{- end -}}

  {{- /* generatorOptions（GeneratorOptions, 可选）: 全局生成器选项。 */ -}}
  {{- $_generatorOptionsRaw := include "base.get" (list $root "generatorOptions") -}}
  {{- if ne (trim $_generatorOptionsRaw) "" -}}
    {{- $_generatorOptionsParsed := $_generatorOptionsRaw | fromYaml -}}
    {{- if eq (include "base.isFromYamlError" $_generatorOptionsParsed) "true" -}}
      {{- fail "[kustomize.kustomization] generatorOptions: must be object type" -}}
    {{- end -}}
    {{- if $_generatorOptionsParsed -}}
      {{- $_generatorOptions := include "kustomize.definitions.generatorOptions" $_generatorOptionsParsed | fromYaml -}}
      {{- if eq (include "base.isFromYamlError" $_generatorOptions) "true" -}}
        {{- fail "[kustomize.kustomization] generatorOptions: kustomize.definitions.generatorOptions returned invalid YAML" -}}
      {{- end -}}
      {{- if $_generatorOptions -}}
        {{- include "base.field" (list "generatorOptions" $_generatorOptions "base.map") -}}
      {{- end -}}
    {{- end -}}
  {{- end -}}

  {{- /* configurations/generators/transformers/validators（string array, 可选）: 转换器配置与自定义扩展列表。 */ -}}
  {{- range $field := list "configurations" "generators" "transformers" "validators" -}}
    {{- $_parsed := include "base.get" (list $root $field) | fromYamlArray -}}
    {{- if eq (include "base.isFromYamlArrayError" $_parsed) "true" -}}
      {{- fail (printf "[kustomize.kustomization] %s: must be array type" $field) -}}
    {{- end -}}
    {{- $items := list -}}
    {{- range $index, $_item := $_parsed -}}
      {{- if not (kindIs "string" $_item) -}}
        {{- fail (printf "[kustomize.kustomization] %s[%d]: must be string type, got '%s'" $field $index (kindOf $_item)) -}}
      {{- end -}}
      {{- $item := trim $_item -}}
      {{- if eq $item "" -}}
        {{- fail (printf "[kustomize.kustomization] %s[%d]: must not be empty" $field $index) -}}
      {{- end -}}
      {{- $items = mustAppend $items $item -}}
    {{- end -}}
    {{- if $items -}}
      {{- include "base.field" (list $field $items "base.slice") -}}
    {{- end -}}
  {{- end -}}

  {{- /* buildMetadata（string array, 可选）: 构建元数据选项列表。 */ -}}
  {{- $_buildMetadataParsed := include "base.get" (list $root "buildMetadata") | fromYamlArray -}}
  {{- if eq (include "base.isFromYamlArrayError" $_buildMetadataParsed) "true" -}}
    {{- fail "[kustomize.kustomization] buildMetadata: must be array type" -}}
  {{- end -}}
  {{- $buildMetadata := list -}}
  {{- range $index, $_item := $_buildMetadataParsed -}}
    {{- if not (kindIs "string" $_item) -}}
      {{- fail (printf "[kustomize.kustomization] buildMetadata[%d]: must be string type, got '%s'" $index (kindOf $_item)) -}}
    {{- end -}}
    {{- $item := trim $_item -}}
    {{- if eq $item "" -}}
      {{- fail (printf "[kustomize.kustomization] buildMetadata[%d]: must not be empty" $index) -}}
    {{- end -}}
    {{- $allows := list "managedByLabel" "originAnnotations" "transformerAnnotations" -}}
    {{- $item = include "base.string.enum" (list $item $allows) -}}
    {{- $buildMetadata = mustAppend $buildMetadata $item -}}
  {{- end -}}
  {{- if $buildMetadata -}}
    {{- include "base.field" (list "buildMetadata" $buildMetadata "base.slice") -}}
  {{- end -}}
{{- end }}
