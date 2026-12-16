# kube-chart OpenSpec

这里保存活动变更、归档历史、工程规则、实现参考与外部事实。命令入口见 [`AGENTS.md`](../AGENTS.md)；制品职责、文件状态、四向闭包与共享门禁见 [`workflow.md`](workflow.md)；用户入口、制品归属、frontmatter 和归档格式见 [`rules/change-documents.md`](rules/change-documents.md)；命令职责见 [`commands/`](commands/)，规范约束见 [`rules/`](rules/)，实现细节与参考资料见 [`references/`](references/)。本文件只提供导航，不定义第二套规则。

工作流采用 OPSX 多制品动作模型，命令可独立执行、按需重复，不使用阶段或状态机；最小 Helm 渲染由 `/opsx:verify` 承担，完整发布检查由 `/opsx:ck:publish` 承担。

## 目录职责

```text
openspec/
  commands/                 每个命令的职责、输入、门禁与输出
  rules/                    规范约束
  references/               实现细节、代码片段与外部事实入口
  specs/                    既有稳定能力规格，不参与活动 change 的制品判断
  changes/                  活动变更与 archive/ 历史
```

归档目录中的旧 change 可以保留历史工作流产生的 frontmatter、`plan/` 或 `records/`，不得用其结构推断当前活动 change 的制品要求。

`.copilotignore` 将 `openspec/changes/archive/` 和本地 API 快照排除在 Copilot 默认索引之外；它们仍是有效文件，只在对应命令明确需要时按精确范围读取。
