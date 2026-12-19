---
change-id: gateway-reference-grant-spec
updated_at: "2026-12-19T16:52:35Z"
---

# Gateway API ReferenceGrantSpec 模板

## 目标

- 新增 `gateway-api.policySecurity.referenceGrantSpec`，按 Gateway API v1.7 ReferenceGrant 规范渲染 `ReferenceGrantSpec` 的 `from` 与 `to` 字段。
- 一并创建处理 `from` 与 `to` 的子模板。

## 需求

- 模板名称为 `gateway-api.policySecurity.referenceGrantSpec`，上下文为 `.`，从当前上下文读取 `from` 与 `to`。
- `from` 与 `to` 必填；缺失时中断渲染。
- `from` 与 `to` 只接受原生 array 或 string array；数组元素可为 object 或 string，可混写；单个 object 或 string 等非 array 输入中断渲染。
- `from` 字符串格式：`<group>/<kind>/<namespace>`。
- `to` 字符串格式：`<group>/<kind>[/<name>]`，其中 `group` 与 `kind` 必填，`name` 可选。
- 字符串简写的分隔符无空格，正则捕获组取值不包含分隔符。
- `from` 与 `to` 的 `group` 允许显式空字符串；字符串简写中显式空 `group` 以空首段表示，如 `from: "/HTTPRoute/ns"`、`to: "/Service"`、`to: "/Service/name"`，对象形式写作 `group: ""`。
- 父级在向下传递上下文前完成归一化：把字符串项归一化为对象 map，对归一化结果去重、去空（使用 Helm 函数），并校验元素数量。
- `from` 与 `to` 归一化去重、去空后的元素数量必须为 1～16 个；超过 16 个或为空时中断渲染。
- `from` 与 `to` 分别委托对应子模板处理；子模板的目录划分根据 Gateway API 分组决定。
- `from` 子模板中 `group`、`kind`、`namespace` 三个字段均为必填。
- `to` 子模板中 `group` 与 `kind` 必填，`name` 可选。
- 字段校验、枚举等由各自子模板处理。
- 参考：
  - <https://gateway-api.sigs.k8s.io/reference/api-spec/1.7/spec/#referencegrantspec>
  - <https://gateway-api.sigs.k8s.io/reference/api-spec/1.7/spec/#referencegrantfrom>
  - <https://gateway-api.sigs.k8s.io/reference/api-spec/1.7/spec/#referencegrantto>

## 期望输入格式

- `from` 与 `to` 只接受原生 array 或 string array，数组元素可为 object 或 string 且可混写；单个 object 或 string 等非 array 输入中断渲染：
  ```yaml
  from:
    - <object|string>
  to:
    - <object|string>
  ```

## 约束

- `from` / `to` 子模板的目录与模板名按 Gateway API 分组规则确定。
- 字段校验与枚举由 `from` / `to` 子模板负责；父级只负责向下传递前的归一化、去空、去重与数量校验。

## 非目标

- 无。

## 验收

- `gateway-api.policySecurity.referenceGrantSpec` 输出包含 `from` 与 `to` 的 `ReferenceGrantSpec` 字段片段。
- 缺失 `from` 或 `to` 时中断渲染。
- 单个 object 或 string 等非 array 输入中断渲染。
- 等价的 object 与 string 简写输入渲染结果一致。
- 归一化结果去重、去空后元素为 1～16 个；为空或超过 16 个时中断渲染。
- 显式空 `group` 按核心 API 组处理；字符串简写使用空首段表示空 `group`。
- `from`、`to` 子模板分别执行各自字段的必填、可选与合法性校验，非法输入中断渲染。

## 开放问题

- 无。
