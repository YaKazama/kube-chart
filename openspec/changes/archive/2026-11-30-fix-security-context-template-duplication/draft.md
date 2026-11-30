---
change-id: fix-security-context-template-duplication
updated_at: "2026-11-30T09:55:25Z"
---

# 收束 container 与 securityContext struct 的逻辑同构

## 目标

- 消除 `definitions.container.struct`、`definitions.securityContext.struct` 与 `definitions.podSecurityContext.struct` 之间重复的 struct 处理逻辑。
- 保留 `container.struct` 的 `extra` 合并、三个 helper 各自的 owner 消息前缀，以及现有输出与失败触发条件。

## 需求

- 三个 helper 的 raw→map 解析、空 map 跳过、委托 `define`、YAML 错误保护与非空字段输出逻辑只保留一份实现。
- `container.struct` 的 `extra` 合并与 `mustDeepCopy` 边界保持不变；`securityContext.struct` / `podSecurityContext.struct` 不引入 `extra`。
- 失败消息继续使用 `[definitions.container]` / `[definitions.securityContext]` / `[definitions.podSecurityContext]` 前缀并保留字段路径。
- 收束方式参照前两个 change：与 API 结构无关的数据处理放 `base` 并只返回数据；`owner` 前缀、`extra` 的使用与最终字段渲染留在 `definitions.*` struct helper。

## 约束

- 抽出的公共 helper 只处理数据，不直接渲染字段；最终字段由 `definitions.*` 消费方调用 `base.field` 渲染。

## 非目标

- 不处理前两个 change 已收束的 affinity、items、probe/lifecycle 项。
- 不处理死代码、命名与风格等其他问题。
- 不改变 `definitions.container`、`definitions.securityContext`、`definitions.podSecurityContext` 的字段集合或默认值。

## 验收

- 三个 helper 的现有成功/失败场景输出与收束前一致，`extra` 合并与 owner 消息前缀不变。
- 重复的 struct 处理逻辑各只剩一份实现。
- 在最小 application Chart 中通过 `helm template`。

## 开放问题

- 无。
