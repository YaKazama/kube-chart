---
change-id: networking-ip-address
updated_at: "2026-12-10T09:09:23Z"
---

# networking.ipAddress 资源模板

## 目标

- 新增 `networking.k8s.io/v1` `IPAddress` 渲染能力：顶层模板 `networking.ipAddress` 与 spec 子模板 `networking.ipAddressSpec`。
- 新增 `definitions.parentReference`，把 `parentRef` 的 map 或 string 形态归一化为统一 map。
- 新增 `base.name` 的 `ip` 模式，供 `IPAddress` 名称校验使用。

## 需求

- 顶层模板 `networking.ipAddress` 上下文为 `.`，固定输出 `apiVersion: networking.k8s.io/v1` 与 `kind: IPAddress`。
- 输出包含 `metadata` 与 `spec`；二者均以 `.` 为上下文透传，`spec` 被抽象掉，由子模板直接消费 `.`。
- metadata 必填且至少含 name；name 缺失时中断。
- IPAddress 为 cluster-scoped，metadata 不输出 namespace。
- metadata 的 name 由 `base.name` 的 `ip` 模式处理，其余 metadata 字段由 `definitions.objectMeta` 处理。
- `networking.ipAddressSpec` 以 `.` 为上下文，用 `base.get` 读取顶层 `parentRef` 键，只输出 `parentRef` 字段；`spec:` 父键由顶层模板输出。
- `parentRef` 必填；缺失或为空时中断。
- `parentRef` 接受原生 map 或 string。
  - map 形态：委托 `definitions.parentReference` 渲染。
  - string 形态：按 `K8S.PARENT_REFERENCE` 正则解析为 map 后委托 `definitions.parentReference`。
  - 既非 map 也非 string 时中断。
- `definitions.parentReference` 上下文为归一化后的 map，字段 `group`、`name`、`namespace`、`resource` 均为 string。
  - `resource` 与 `name` 必填，缺失或为空时中断。
  - 渲染 `name` 时复用 `base.rfc` 1035 校验，渲染 `namespace` 时复用 `base.rfc` 1123 校验；仅非空时校验。
  - 未知键静默忽略；空值不输出；非 string 标量（数字、布尔、对象、数组）中断。
  - 输出字段顺序为 `group`、`name`、`namespace`、`resource`；空值不输出。
- `base.name` 的 `ip` 模式：trim 首尾空白后转小写，用 `NET.IPV4` 或 `NET.IPV6` 校验并输出；含 `%` 的名称不合法并中断。
- `definitions.objectMeta` 为 `IPAddress` 增加 name 模式分支（`ip`）与 namespace 排除项。

## 期望输出格式

```yaml
apiVersion: networking.k8s.io/v1
kind: IPAddress
metadata: {}
spec:
  parentRef: <归一化后的 map>
```

## 期望输入格式

- `parentRef` string 形态：固定 4 段 `group/resource/namespace/name`，分隔符统一为 `/`；group 与 namespace 用空段表达省略（如 `/services//web`）。
- 段内不允许空白与 `/`；解析前对整体 string 做 trim。
- `parentRef` map 形态：原生 `ParentReference` 结构（`group`、`name`、`namespace`、`resource`）。
- 归一化取值按正则捕获组 `$1`–`$4` 直接取得，不做引号剥离。

## 约束

- 解析正则在 `_env.tpl` 的 `K8S` 段新增：`PARENT_REFERENCE: "^([^/\\s]*)/([^/\\s]+)/([^/\\s]*)/([^/\\s]+)$"`；非空段禁止空白与 `/`。
- 空段对应的 `group` / `namespace` 键从归一化 map 中省略，不输出空字符串。
- 仅使用 Helm 内置函数、Go Template、Sprig 与 Helm 特有函数。

## 非目标

- 不新增或修改其他 Networking 资源模板。
- 不输出 `status`，不修改既有模板行为与用户文档。

## 验收

- 渲染结果固定包含 `apiVersion: networking.k8s.io/v1`、`kind: IPAddress`、`metadata` 与 `spec`。
- `parentRef` 为 map 时，`spec.parentRef` 按 `group`、`name`、`namespace`、`resource` 顺序输出，空值省略。
- `parentRef` 为 `/services//web` 时，归一化结果为只含 `resource: services` 与 `name: web`。
- `parentRef` 为 `apps/statefulsets/default/db` 时，归一化结果为 `group: apps`、`resource: statefulsets`、`namespace: default`、`name: db`。
- 段数不为 4、`resource` 或 `name` 为空段、段内含空白时渲染中断并报告明确错误。
- `name` 不符合 RFC1035 或 `namespace` 不符合 RFC1123 时渲染中断并报告明确错误。
- `metadata.name` 为 `192.0.2.10` 或 `2001:db8::1` 时正常渲染；含 `%` 时中断。
- `parentRef` 缺失、为空或类型非法时渲染中断并报告明确错误。

## 开放问题

- 无。
