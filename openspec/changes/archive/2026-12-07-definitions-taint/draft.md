---
change-id: definitions-taint
updated_at: "2026-12-07T13:18:33Z"
---

# 新增 `definitions.taint` 定义模板

## 目标

- 新增 `definitions.taint`，渲染单个 Kubernetes Taint 字段片段。
- 补齐 `templates/api-resources/Core/_NodeSpec.tpl` 已声明但尚不存在的 `definitions.taint` 名称依赖。

## 需求

- 入参上下文为单个 Taint 的原生 map。
- `core.nodeSpec` 的 `taints` 数组整体可选；仅当存在 taint 项时，每项 `effect` 与 `key` 必填，`value` 与 `timeAdded` 可选。
- `effect` 枚举值以官方文档为准；本地 v1.36 API 镜像列出的合法值为 `NoExecute`、`NoSchedule`、`PreferNoSchedule`。
- 字段按官方文档顺序渲染；本地 v1.36 API 镜像的字段顺序为 `effect`、`key`、`timeAdded`、`value`。
- `timeAdded` 委托 `base.time` 处理；`base.time` 在本次变更前尚无调用方，直接扩展 `K8S.TIME` 正则以接受 RFC3339 与 `µs`/`μs` 两种微秒符号，并修正整数转换（`int` → `int64`）使整数秒输出 Go duration；非整数数字中断；缺失或为空时省略输出。
- `effect` 或 `key` 缺失、为空或非法时中断渲染，空 map 亦中断。
- 输出只含上述字段的 YAML 片段，不含 `taints` 父键、`apiVersion` 或 `kind`；其他可选字段缺失或为空时省略。

## 期望输入格式

- 单个 Taint 的原生 map，键为 `key`、`value`、`effect`、`timeAdded`。

## 约束

- `base.time` 在本次变更前无调用方，`K8S.TIME` 仅由其使用；扩展该正则、补充微秒符号并修正整数/浮点门禁不影响现有字段。
- `TYPES.INT` 另有 5 处模板使用，保持不变。

## 验收

- 合法入参渲染出按官方文档顺序排列的 `effect`、`key`、`timeAdded`、`value` 字段片段。
- `core.nodeSpec` 的 `taints` 缺省时正常渲染；存在合法项时经由 `definitions.taint` 正常渲染，不再因模板缺失中断。
- `timeAdded` 的 RFC3339 输入可由扩展后的 `base.time` 接受并原样输出。
- `base.time` 对整数秒 `300` 输出 `5m0s`，对 Go duration 与 RFC3339 输入原样输出。
- 非整数数字 `1.5` 中断渲染；`1µs` 与 `1μs` 均原样输出。
