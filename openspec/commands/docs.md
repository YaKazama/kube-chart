# `/opsx:docs`

## 职责

独立生成和维护 `docs/` 最终用户文档并更新根 `README.md`，把指定活动 change、稳定能力规格或按需读取的归档事实中已由正式代码支持的行为提炼为用户可见文档；不修改 change 制品或正式代码。

```text
/opsx:docs [change-id]
```

## 上下文

带 change-id 时读取 `openspec/changes/<change-id>/*.md`；不带时先读取 `openspec/specs/*/spec.md`（存在时）、已有 `docs/` 和根 `README.md`。两种情况都只读取与目标文档章节及公开接口相关的正式模板、values、Schema 与稳定样例的精确片段，不遍历全部模板，不读取大型参考文件，并读取 [`../rules/documentation.md`](../rules/documentation.md) 与按目标文件类型适用的规则。

不带 change-id 且能力未被 `openspec/specs/` 覆盖时，先按能力名称在归档目录名或文件清单中定位命中的 change，只读取命中 change 的 `spec.md` 中相关 Requirement 片段；不得读取归档中的 draft、design、tasks，不得批量或整文件读取归档。

文件清单只用于解析真实路径。归档陈述与当前代码不一致时以当前正式接口和代码事实为准，不得让 change 内容扩张、覆盖或反向改写代码事实。

## 门禁

- 带 change-id 时，确切活动 change 必须存在；不得自动改为读取同名归档。
- 不带 change-id 时，至少存在一个可读取的归档 change 或 `openspec/specs/` 稳定能力规格；均不存在时报告缺口，不生成文档。
- 带 change-id 时，spec、design 和 tasks 用于确认范围和意图；制品缺失或未闭包时，只处理当前代码和公开接口能精确确认的行为，并报告证据缺口。
- 某项行为缺少正式实现证据时跳过该项并报告证据缺口；变更记录缺失但代码事实稳定、可观察且能由公开接口验证时，可以写入并注明来源为当前代码，不从实现细节推导新的用户契约。
- 未确认 `[AI 推断]`、开放问题、未实现规格或仅存在于 fixture 的能力不得写成已支持功能。

## 输出

- 仅更新 `docs/` 下最终用户文档和工作区根 `README.md`。
- 根 README 保持 [`../rules/documentation.md`](../rules/documentation.md) 要求的必备章节；详细内容放入 `docs/` 并使用真实存在的相对链接。
- 带 change-id 时只修改能精确归属于该 change 的内容；不带时以 `openspec/specs/` 稳定能力规格和当前代码事实为准，按需读取归档变化对当前用户文档的累积影响。
- 删除或改写已不再反映正式实现的内容前，必须能从所选 change 范围和当前接口事实确认归属；无法确认时保留并报告风险。
- 不修改 `openspec/changes/`、正式模板、values、Schema、稳定样例或其他代码文件。
- 会话按共享格式输出修改文件、跳过项和证据；覆盖范围按章节或模板汇总，不复述条目。
