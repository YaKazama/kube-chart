---
name: opsx-sync
description: "[6/9] OPSX /opsx:sync — 按代码事实回写 draft 与 spec/design/tasks"
disable-model-invocation: true
argument-hint: "<change-id> [简短同步说明]"
---
执行 kube-chart 的 OPSX 动作 `/opsx:sync`。

参数：${input:args:输入 <change-id>，可选追加简短同步说明}

## 读取顺序

必须按序读完以下三项，再读第 4 项：

1. [AGENTS.md](../../../AGENTS.md)：项目基线、角色、上下文访问与规则路由。
2. [openspec/workflow.md](../../../openspec/workflow.md)：动作模型、文件即状态、四向闭包、命令上下文类别。
3. [openspec/commands/sync.md](../../../openspec/commands/sync.md)：本动作唯一职责、上下文与回写定义。
4. 仅第 3 项「上下文」段明确列出的文件。

## 执行边界

- 本文件只是路由入口，不复述、不扩充、不弱化规则；与上述文件冲突时一律以 `openspec/` 内文件为准。
- 按第 2 项的命令上下文类别取用业务上下文；本动作属于「同步专用」类，不依赖聊天历史，必须以代码事实、测试事实和既有文档为准。
- 路径只取自上述文档的明确链接或文件清单；不得由命令名猜测文件名，不得模糊匹配、自动纠错或按唯一活动 change 推断 change-id。
- 执行本命令即代表本轮已授权回写，不要求二次确认区块，也不得因缺少确认而只输出预览。
- 回写范围限定为 `draft.md`、`spec.md`、`design.md` 和 `tasks.md`；不修改正式代码和用户文档。
- 职责、门禁、回写范围与输出格式全部以第 3 项为准，不在本文件重复。
