# 保留的未调用公共能力

本页记录当前没有资源模板调用、但按决策保留的 `base.*` 公共模板：位置、说明、与现有能力的关系以及后续评估方式。它们的调用方式与其他 `base.*` 一致，契约以对应模板文件顶部的注释为准。

## 决策

- 保留：这些能力属于基础公共模板，供后续能力开发复用；基础能力开发完成之前不删除。
- 非弃用：除 `base.slice.quote` 外，清单内能力均可正常调用，不标记弃用。
- 后续：待 `base` 层能力开发收口后，再统一评估保留、合并或删除；调整按 change 流程处理，不直接删除。

## 保留清单

以下 12 项仅存在于契约注释与示例中，当前没有资源模板调用；合计 429 行（含契约注释，`define` 体 240 行）。

| 能力 | 位置 | 行数（含注释） | 说明 | 与现有能力的关系 |
|---|---|---|---|---|
| `base.failed` | [`_utils.tpl`](../templates/base/_utils.tpl) | 64（整个文件） | 统一错误上报，`fail` 并输出 `[模板名] invalid value ...`（可带行号）。 | 各模板当前内联拼装同格式错误消息，未委托本模板。 |
| `base.process.containers.env` | [`_field.tpl`](../templates/base/_field.tpl) | 63 | 容器 `env` 的 `value` 引号处理；由 `base.field` 的 `containers.env` 路由调用。 | 容器环境变量渲染已由 [`definitions.envVar`](../templates/api-resources/Definitions/_EnvVar.tpl) 承接；`base.field` 保留该路由但无调用方使用。 |
| `base.map.merge` | [`_collection.tpl`](../templates/base/_collection.tpl) | 42 | 按指定字段从多个 map 构建索引 map（非 map 合并）。 | 无等价模板；名称与「数据合并规则」中的 `mustMerge*` 概念不同。 |
| `base.map.verify` | [`_collection.tpl`](../templates/base/_collection.tpl) | 39 | 按正则逐项校验 map 的直接值，保留原键。 | 可由 `base.string.verify` + `base.map` 组合实现，无单一等价模板。 |
| `base.slice.allows` | [`_collection.tpl`](../templates/base/_collection.tpl) | 38 | 按允许列表过滤并去重输出。 | 与 `base.slice.excludes`（命中中断）、`base.slice.cleanup`（正则校验）语义不同，不等价。 |
| `base.slice.ips` | [`_collection.tpl`](../templates/base/_collection.tpl) | 32 | 校验 IP 列表并去重输出（元素委托 `base.net` 的 `ip` 模式）。 | 可由 `base.net` + `mustUniq` 组合实现；资源模板中另有内联 `NET.IPV4`/`NET.IPV6` 校验。 |
| `base.fieldsV1` | [`_k8s.tpl`](../templates/base/_k8s.tpl) | 30 | 校验 Kubernetes FieldsV1 格式（`.`、`f:`、`i:`、`v:`、`k:`）。 | 唯一 FieldsV1 校验能力，正则在 `base.env` 的 `K8S.FIELDS_V1`。 |
| `base.kubeVersionCompare` | [`_helm.tpl`](../templates/base/_helm.tpl) | 28 | `list [Capabilities, semver 约束]`，返回 `"true"`/`"false"`。 | 与 `base.apiVersion` 的版本比较语义重合；后者内部直接使用 `semverCompare`。 |
| `base.slice.quote`（已弃用） | [`_collection.tpl`](../templates/base/_collection.tpl) | 28 | 序列化 slice 后全局替换单引号为双引号。 | 已弃用，替代方案为 `base.field` 的 `quote` 与 `base.slice`；源码保留，不再新增调用方。 |
| `base.btoa` | [`_convert.tpl`](../templates/base/_convert.tpl) | 22 | 仅接受 bool，输出 `"true"`/`"false"` 字符串。 | 是 `base.bool` 的真子集：`base.bool` 额外接受 `true`/`false` 字符串。 |
| `base.ftoi` | [`_convert.tpl`](../templates/base/_convert.tpl) | 22 | 仅接受 float64，截断小数转为 int。 | 与 `base.int` 语义不同（后者拒绝小数）；资源模板使用 Sprig `int` 做数值转换。 |
| `base.isMultiLine` | [`_convert.tpl`](../templates/base/_convert.tpl) | 21 | 判断字符串是否包含换行，返回 `"true"`/`"false"`。 | `base.field` 内联了更宽松的判断（同时识别 `\r\n`）。 |

## 重合情况汇总

- 能力重合、可优先评估归并：`base.btoa`、`base.isMultiLine`、`base.slice.quote`、`base.slice.ips`、`base.kubeVersionCompare`、`base.process.containers.env`。
- 语义相近但不等价：`base.ftoi`、`base.slice.allows`、`base.map.verify`、`base.failed`。
- 无重合：`base.fieldsV1`；`base.map.merge` 仅名称易与合并规则混淆。

## 已知移出项

以下能力因已有真实调用方，不在本清单内：

- `base.time`：由 `definitions.taint`、`metallb.bgp.bgpPeerSpec` 调用。
- `base.map.b64enc`：由 `core.configMap`、`core.secret` 调用。
- `base.string.empty`：由 GKE `SecurityPolicy`、Tencent `Domain` 的 definitions 模板调用。
