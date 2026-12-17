# 收束正则分隔符为逗号或空格任务

## 实施

- [x] T1 `templates/base/_env.tpl`：删除 `SPLIT.SPACE_COMMA_SEMICOLON` 条目；`ENDPOINT_ADDRESS` 外层字符类与 `CONTAINER_RESTART_RULE`、`GRPC_ACTION`、`SCALING_POLICY`、`METRIC_TARGET`、`METRIC_SPEC_RESOURCE`、`METRIC_SPEC_CONTAINER_RESOURCE`、`KEY_TO_PATH_SOURCE`、`KEY_TO_PATH_ITEM`、`CSI`、`DOWNWARD_API_FIELD_ITEM`、`DOWNWARD_API_RESOURCE_ITEM`、`NODE_TERM_VALUES_FOR_APPS`、`APPS` 策略全系 4 项的 `[\s,]` / `[^\s,]` 顺序统一为 `[,\s]` / `[^,\s]`；`ENDPOINT_ADDRESS` target 括号内改为 `[apiVersion][:kind][:namespace][/name]` 紧凑段加 uid、resourceVersion、fieldPath 三段 `(?:\s*,\s*|\s+)` 逐槽位，捕获组 `$4-$10` 依次为 apiVersion、kind、namespace、name、uid、resourceVersion、fieldPath，并同步更新注释；`SCALING_RULES` 分隔类与 token 负类移除 `;` 并统一 `[,\s]` 顺序，同步更新其注释行。
- [x] T2 `templates/api-resources/Definitions/_Capabilities.tpl`：`base.slice.cleanup` 拆分常量参数由 `SPLIT.SPACE_COMMA_SEMICOLON` 改为 `SPLIT.SPACE_COMMA`，契约注释拆分行更新为「按逗号或空白拆分」。
- [x] T3 `templates/api-resources/Definitions/_EndpointSubset.tpl`：`definitions.endpointSubset.normalize` 的 target 捕获变量按 `$4-$7` 改为 apiVersion、kind、namespace、name，契约注释捕获顺序描述与示例值同步为新格式。
- [x] T4 `templates/api-resources/Definitions/_Endpoint.tpl`：`targetRef` string 解析字段映射列表改为 apiVersion、kind、namespace、name、uid、resourceVersion、fieldPath，格式失败消息与契约注释同步为新格式。
- [x] T5 `templates/api-resources/Core/_PersistentVolumeSpec.tpl`：`claimRef` string 解析字段映射列表改为 apiVersion、kind、namespace、name、uid、resourceVersion、fieldPath，格式失败消息与契约注释同步为新格式。

## 验证

- [x] V1 `kube-chart 根目录`：`helm lint` 通过。
- [x] V2 `/tmp/sd-kube-chart/` 最小 application Chart：`helm template` 执行 ENDPOINT_ADDRESS 新格式场景——`target(v1:Service:default/web)`、`target(apps/v1:Deployment:default/web)`、`target(/web)`、`target(v1:Kind:ns/name, 12, 34, metadata.name)` 与空占位 `target(v1:Kind:ns/name, , rv)` 的捕获渲染符合新格式；Endpoint `targetRef` 与 PersistentVolumeSpec `claimRef` string 新格式解析渲染正确（Requirement「ENDPOINT_ADDRESS target 紧凑引用格式」）。
- [x] V3 `/tmp/sd-kube-chart/` 最小 application Chart：`helm template` 执行 SCALING_RULES 逗号/空格分隔渲染正常；分号分隔中断并报 does not match 错误，token 内嵌分号由下游枚举或 Quantity 校验中断（Requirement「SCALING_RULES 分隔符收窄」）。
- [x] V4 `/tmp/sd-kube-chart/` 最小 application Chart：`helm template` 执行 capabilities add/drop 逗号/空格分隔渲染正常；含分号元素中断并报非法名称错误（Requirement「capabilities 列表分隔符收窄」）。
- [x] V5 `/tmp/sd-kube-chart/` 最小 application Chart：`helm template` 抽查拼写统一常量（METRIC_TARGET 经 HPA metrics、DEPLOYMENT.STRATEGY 经 Deployment strategy）逗号/空格分隔渲染行为不变（Requirement「A 族简写分隔符拼写统一」）。
