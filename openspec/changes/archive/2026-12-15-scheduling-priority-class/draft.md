---
change-id: scheduling-priority-class
updated_at: "2026-12-15T05:36:42Z"
---

# PriorityClass 顶层模板

## 目标

- 新增 `scheduling.priorityClass` 顶层模板，用于渲染 PriorityClass 资源。

## 需求

- 顶层模板，模板上下文为 `.`。
- `apiVersion` 固定为 `scheduling.k8s.io/v1`，`kind` 固定为 `PriorityClass`。
- `metadata` 从 `.` 透传，委托 `definitions.objectMeta` 渲染；名称沿用默认 `name` 模式，不新增 DNS subdomain 模式与 `system-` 前缀校验。
- 字段按官方文档顺序渲染，字段类型、枚举值与校验以官方文档分析结果为准。
- `value` 必填，缺失、`null` 或为空时中断；取值范围为 `-2147483648` 到 `1000000000` 的整数；使用 `base.signedInt` 归一化，接受带正负号的纯数字字符串。
- `globalDefault` 为可选布尔值，显式 `false` 也输出。
- `description` 为可选字符串，`preemptionPolicy` 为可选枚举，取值以官方文档为准。
- `definitions.objectMeta` 的集群级 namespace 排除列表新增 `PriorityClass`，并同步更新模板头部行为说明，不输出 `namespace`。
- 新增 `base.signedInt` 供有符号整数字段按需引用：接受 `int`/`int64`、无小数 `float64` 与去除首尾空白后形如 `[+-]?[0-9]+` 的十进制整数字符串（允许前导零并折叠），范围限定 int64 闭区间；小数、空串、非数字与越界中断，返回十进制整数文本。
- 修正 `openspec/rules/values-schema.md` 中 integer 字符串规则，使其与 `base.int` 现状（仅接受无符号纯数字字符串）对齐。

## 约束

- 顶层模板，上下文 `.`。
- 模板名 `scheduling.priorityClass`，文件存放 `templates/api-resources/Scheduling`。
- 解析规则遵循 `openspec/` 既有约束。

## 非目标

- 暂不处理 Schema 内容。
- 不补齐 API 默认值，不输出 `status`。
- 不修改 `base.int`、`base.int.positive` 与既有 integer 字段的行为。
- 不修改 `PriorityClass` 以外的资源模板。

## 验收

- 顶层模板在上下文 `.` 下渲染 PriorityClass，`metadata` 透传且 `apiVersion`、`kind` 为固定值。
- 渲染字段顺序与官方文档一致。
- `PriorityClass` 不输出 `namespace`，其他资源身份行为不受影响。
- `value` 接受范围内原生整数与带符号纯数字字符串，越界、小数或非法类型中断。
- `globalDefault` 显式 `false` 输出。

## 开放问题

- 无。
