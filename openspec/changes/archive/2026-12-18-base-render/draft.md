---
change-id: base-render
updated_at: "2026-12-18T06:01:31Z"
---

# base.render 特殊入口模板

## 目标

- 提供特殊入口模板 `base.render`，以调用方直传的值作为 `.Context`，再调用目标顶层模板。
- 模板放在 `templates/base/_render.tpl`。

## 需求

- `base.render` 核心处理逻辑：
  ```
  {{- $_ := set . "Context" .Values.Deployment }}
  {{- include "workloads.Deployment" . }}
  ```
- 调用方式：`{{- include "base.render" (list "顶层模板名称" . .Values.Deployment) }}`。
- 入参为 list：目标模板名称（非空 string）、上下文（map）、可选值；允许 2 或 3 项。
- 值存在且非 nil 时原样注入 `.Context`，包括 `false`、`0`、空字符串和空集合；省略或为 nil 时跳过 `set`，保留上下文原有状态。
- 不拷贝上下文；同一模板内重复使用时由调用方避免依赖残留状态。
- 参数非法（非 slice、项数不是 2 或 3、模板名非 string 或为空、上下文非 map）时中断并输出 `[base.render]` 前缀失败信息。
- 值支持任意类型，直传使用，不做路径解析或二次取值。

## 期望输入格式

- 调用入参为 list：`(list "顶层模板名称" . .Values.Deployment)`。

## 约束

- 仅使用 Helm 内置函数、Go Template、Sprig 与 Helm 特有函数。

## 非目标

- 无

## 验收

- `templates/base/_render.tpl` 中存在 `base.render` 模板。
- 通过 `include "base.render" (list "顶层模板名称" . .Values.Deployment)` 可调用，将值注入 `.Context` 后执行目标顶层模板。
- 省略第 3 项或值为 nil 时，不写入 `.Context`；`false`、`0`、空字符串等假值正常注入。
- 参数非法时中断并输出 `[base.render]` 前缀失败信息。

## 开放问题

- 无
