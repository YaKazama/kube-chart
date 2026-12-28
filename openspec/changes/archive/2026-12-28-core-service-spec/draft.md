---
change-id: core-service-spec
updated_at: "2026-12-28T06:35:29Z"
---

# core.serviceSpec

## 目标

- 新增 `core.serviceSpec` 模板，用于渲染 Service 的 `spec`。
- 同步提供子模板 `definitions.servicePort`、`definitions.sessionAffinityConfig`、`definitions.clientIPConfig`。

## 需求

- `core.serviceSpec` 按 Kubernetes API Reference 页面的字段列出顺序渲染字段（本质按首字母排序，与 Helm `toYamlPretty` 顺序一致）。
- 子模板 `definitions.servicePort`、`definitions.sessionAffinityConfig`、`definitions.clientIPConfig` 一并创建并处理各自输入。
- `ports` 支持原生 array 和 string array。
- `sessionAffinityConfig` 支持原生 map 和整数简写；整数简写也支持纯数字 string，值为 `ClientIPConfig` 下的 `timeoutSeconds`。
- 枚举值、int/port 范围以官方文档描述为准。
- `trafficDistribution` 设置时仅接受 `PreferClose`、`PreferSameZone`、`PreferSameNode`。
- IP、RFC-1123、IANA_SVC_NAME、appProtocol 标签语法等格式校验复用既有基础能力。

## 期望输入格式

- `ports` 的 string 形态：`<port>[:nodePort][=targetPort][/protocol][@appProtocol][#name]`。
- `ports` 的 string 正则中，部分关键字需替换为对应的枚举值或范围值；`targetPort` 支持端口数字或 IANA_SVC_NAME 端口名。
- `nodePort`、`healthCheckNodePort` 等端口统一按 1-65535 校验；不考虑 30000-32767 默认范围以兼容自定义范围。
- 正则校验不区分大小写，归一化时大小写敏感。

## 约束

- 本 change 入口模板接收上下文为 `.`；子模板和孙模板的上下文为归一化后的 map，或 string/integer 等标量。
- 官方文档未提供的可选字段不渲染。
- 模板遵循仓库现有 library chart 的 `define` 命名与调用约定。

## 非目标

- 不涉及 Service 以外的 core 资源模板。

## 验收

- `core.serviceSpec` 及三个子模板可按官方文档字段顺序渲染合法的 Service `spec`。
- `ports` 同时支持原生 array 与 string 简写。
- `sessionAffinityConfig` 同时支持原生 map 与整数 / 纯数字 string 简写。

## 开放问题

- 无。
