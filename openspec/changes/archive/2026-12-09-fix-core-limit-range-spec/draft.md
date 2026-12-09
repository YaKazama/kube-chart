---
change-id: fix-core-limit-range-spec
updated_at: "2026-12-09T10:11:33Z"
---

# 修复 core.limitRange 的 spec 处理

## 目标

- 以仓库既有顶层模板为参考实现，修正 `templates/api-resources/Core/_LimitRange.tpl` 对 `spec` 的取值、传值与判断。

## 参考实现

以下 12 个顶层模板的 spec 段完全同构，是本次修复的唯一依据：

`core.node`、`core.persistentVolume`、`apiregistration.apiService`、`apps.deployment`、`apps.replicaSet`、`apps.daemonSet`、`apps.statefulSet`、`batch.job`、`batch.cronJob`、`certificates.certificateSigningRequest`、`certificates.clusterTrustBundle`、`certificates.podCertificateRequest`

统一模式：

1. `include "<域>.<名称>Spec" . | fromYaml` —— 传 `.`，不传子 map。
2. `base.isFromYamlError` 判错 → `[<模板名>] spec: <子模板> returned invalid YAML`。
3. `empty` 判空 → `[<模板名>] spec: <子模板> returned empty output`。
4. `base.field` + `base.map` 输出。

`core.limitRange` 是唯一不符合该模式的模板。

## 需求

- 取值：删除父模板的 `base.get (list . "spec" (dict "required" true))`，不再从上下文读取名为 `spec` 的键。
- 传值：`include "core.limitRangeSpec" .`，恢复 `.Context`、`.Values`、`.Values.global` 与 `_kind`/`_rkind` 的取值链。
- 判断：父模板只保留参考实现的两道门禁——子模板输出 YAML 恢复错误与空输出；删除针对 `spec` 键的 `must be map type` 与 `required field is missing or empty` 两条消息。
- 输入形态随之为扁平：metadata 字段与 `limits` 同处根上下文或 `.Context`，与 `core.node`、`core.persistentVolume`、`core.configMap`、`core.secret`、`core.endpoints`、`core.service` 一致。
- 同步更新 `_LimitRange.tpl` 的整体契约注释、`spec` 字段注释与示例。
- 不保留嵌套 `spec` 输入兼容。

## 分析证据

- 12 个参考实现全部传 `.`；`core.limitRange` 传 `$spec`，为唯一例外。
- `_LimitRangeSpec.tpl` 的契约示例是 `dict "limits" ...`，实现是 `base.get (list . "limits" (dict "required" true))`，本就按扁平上下文读取；父模板传子 map 属于单方面违背该契约。
- 扁平输入实测失败：`[base.get] 'spec': required field is missing or empty`，前缀不是 `[core.limitRange]`。
- 嵌套输入实测成功，说明当前只接受非约定形态。
- `spec: {}` 与 `spec` 缺失同样输出 `[base.get] 'spec': ...`，证明 `if not $spec` 分支与其消息不可达。
- `limits` 经 `.Values` 提供时失败，证明传 `$spec` 丢失取值链。
- 全仓搜索：`core.limitRange` 无 `.yaml` 样例、无其他模板调用，唯一示例是自身注释中的错误写法，无调用方需要兼容。

## 期望输入格式

- `{{- include "core.limitRange" (dict "name" "demo" "limits" (list (dict "type" "Container"))) }}`

## 约束

- 只修改 `templates/api-resources/Core/_LimitRange.tpl`。
- 不修改 `definitions.*`、`base.*` 与 `core.limitRangeSpec`。
- 输出契约不变：仍为 `apiVersion`、`kind`、`metadata`、`spec` 四项，字段顺序不变。

## 非目标

- 不调整 `LimitRangeItem` 的字段渲染规则与 `core.limitRangeSpec` 的正文。
- 不新增 LimitRange 字段或默认值。
- 不修复 `limits` 缺失时由 `base.get` 产生的消息前缀；`core.persistentVolumeSpec` 等参考实现在同场景同样由 `base.get` 报错，属既有约定。
- 不调整 metadata 段的空输出消息文本；本次仅处理 `spec`。

## 验收

- 扁平输入渲染出 `apiVersion: "v1"`、`kind: "LimitRange"`、`metadata` 与 `spec.limits`。
- `limits` 经 `.Context` 或 `.Values` 提供时同样生效。
- 子模板输出非法 YAML 与空输出分别命中上述两条 `[core.limitRange]` 消息。
- 除输入形态与失败消息外，渲染结果与修复前嵌套输入一致。

## 开放问题

- 无。
