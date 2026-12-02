---
change-id: apiregistration-api-service
updated_at: "2026-12-02T09:06:53Z"
---

# APIService 模板

## 目标

- 新增 `apiregistration.apiService` 模板，渲染 `apiregistration.k8s.io/v1` 的 `APIService` 资源。

## 需求

- 字段按 Kubernetes 官方 API 定义顺序处理。
- `metadata` 复用已有模板（`definitions.objectMeta`）。
- `spec` 必填，由本 change 新建的子模板 `apiregistration.apiServiceSpec` 处理。
- `apiregistration.apiServiceSpec` 的 `group`、`groupPriorityMinimum`、`version`、`versionPriority` 必填；`service`、`caBundle`、`insecureSkipTLSVerify` 可选。
- `apiregistration.apiServiceSpec` 以 `.` 上下文透传方式调用孙模板 `old.serviceReference`，该模板同样在本 change 新建。
- `service` 支持两种输入形态：
  - 原生 map：直接向下传递。
  - 抽象 string：先归一化为 map，再向下传递。
- `old.serviceReference` 的 `name` 按 RFC1035 标签校验，非法时中断；`namespace` 委托 `base.namespace` 归一化并按 RFC1123 标签校验，非法时中断。
- `service` 为空字符串时按未提供处理；`service` 为 map 或 string 之外的类型时中断。
- `versionPriority` 必须大于 0，否则中断报错。
- 必填字段缺失或为空、字段非法时，中断报错；可选字段缺失时不渲染。

## 期望输入格式

- `service` 为 string 时，格式为 `<name>[ namespace][ port]`。
- 分隔符为逗号和空格，正则捕获组按位置取值：第 1 组为 `name`，第 2 组为 `namespace`，第 3 组为 `port`。
- `namespace`、`port` 省略时不渲染，默认值由底层保障。

## 约束

- 孙模板 `old.serviceReference` 在本 change 内创建，位于 `templates/api-resources/Old/`，使用 `old.*` 命名前缀。
- `service` 为 string 时必须先归一化为 map，再传递给下游。

## 非目标

- 不包含 `status` 子资源。
- 不包含其他 Apiregistration 资源。

## 验收

- `apiregistration.apiService` 按官方字段顺序渲染 APIService。
- `spec` 或其官方必填字段缺失、`versionPriority` 不大于 0、`service` 非法或为空 map 时渲染中断并报错。
- `service` 缺失或为空字符串时不渲染该字段。
- `service` 为 map 或 string 之外的类型时中断。
- `service` 的 `name` 不符合 RFC1035、`namespace` 不符合 RFC1123 时中断；`namespace` 归一化为小写后渲染。
- `service` 以 map 与 string 两种形态输入时得到一致的渲染结果。
