# `/opsx:sync`

## 职责

根据代码事实、测试事实和必要文件上下文，同步 `draft.md`、`spec.md`、`design.md`、`tasks.md` 四个制品；不修改正式代码和用户文档。

```text
/opsx:sync <change-id> [简短同步说明]
```

## 门禁

- `openspec/changes/<change-id>/draft.md` 必须存在。
- 代码和测试事实是回写依据；没有可证明的代码或测试事实时，只核对现有制品闭包并报告无可回写项。
- `spec.md`、`design.md`、`tasks.md` 缺失时，可以由本轮代码与测试事实创建或补全；无法由事实唯一确定的部分保持缺失并报告。

## 上下文

读取当前命令输入中的简短同步说明、当前 draft、存在的 spec、design、tasks、代码边界、相关版本控制差异、测试文件与实际测试结果、当前 change 明确引用的变更说明，以及 [`../rules/change-documents.md`](../rules/change-documents.md)、[`../rules/specifications.md`](../rules/specifications.md)、[`../rules/designs.md`](../rules/designs.md)、[`../rules/tasks.md`](../rules/tasks.md)。

只读取核对代码和测试事实、计算制品差异及闭包直接需要的文件；不得从聊天历史、旧会话摘要或未重新取得的工具结果补充同步内容。

## 回写

回写保护遵循 [`../rules/change-documents.md`](../rules/change-documents.md) 的同步保护；本动作另遵循：

- 执行本命令即授权本轮回写，无需二次确认，也不得只输出预览；事实核对、差异计算、回写和四向闭包在同一动作内完成。
- 只回写具有当前代码或测试证据、且能由当前文件和同步说明唯一确定的差异；疑似冲突、证据不足和无关整理保持不变。创建缺失制品时同样适用，不因文件缺失而放宽证据要求。
- 内部重构、语法、类型、DRY 或等价实现只在确有必要时更新 design/tasks，不写入 spec。
- 可观察行为变化写入 spec 时，必须同一动作在 `draft.md` 中补充或更新直接对应条目；无法确定条目归属时不写该条 spec，并列入报告缺口。
- 同步 task checkbox 时必须有当前代码或测试证据；证据失效的 checkbox 取消勾选。
- 回写后执行四向闭包。差异不足以闭包时不写冲突项，并报告仍需补齐的精确缺口。
- 正文实际变化且四向闭包成立时，更新 spec 的 `updated_at`。

## 报告

- 会话报告本轮代码事实、实际回写位置（含 `draft.md`）、未回写项、疑似冲突、不建议写入规格项和四向闭包结论。
- 回写完成（或确认无可回写项）且四向闭包成立时，报告当前闭包即可交付。
- 存在未回写项、疑似冲突、未关闭的阻塞性开放问题或其他闭包缺口时，只报告缺口和事实，不宣称完成。
