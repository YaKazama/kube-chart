# Helm 模板规则

本文件定义 Helm 模板的规范约束；核心命名模板调用契约见 [`../references/core-capabilities.md`](../references/core-capabilities.md)，实现模式、排版约定和代码片段见 [`../references/template-snippets.md`](../references/template-snippets.md)。任一契约与实现冲突时停止实现并修正规格，不得自行选择。

## 设计原则

- 规则维护：新增或修改条款时必须同时合并或删除重复、冲突的旧条款；条款只写约束、边界与反例，不写逐行实现流程。
- 尽早报错：必填缺失、类型非法或无法消解的冲突必须通过 `required` 或 `fail` 中断渲染。
- 类型稳定：新 values 字段只定义一种公共类型；已有明确支持多类型的字段必须在上层归一化为 dict 后再委托。
- 简洁高效：在不改变规格、类型、失败与隔离边界的前提下用最少配置点表达逻辑，不得过度防御编程或滥用 Helm/Sprig 内置函数。
- 直白写法：字段处理除必要判断外采用 `取值 → 处理 → 渲染`；非必要禁止集中式批量处理。
- 最小传参：单值传标量，同构集合传 list，多维状态传 dict；业务模板不得无意义透传 `.`，base 工具可按契约接收根上下文。
- 上下文类型：通过 `include` 调用子模板时，除被调用模板契约注释显式声明接收标量、list 或空字符串外，向下传递的上下文必须是 map；需要包装时用 `dict` 显式构造，子模板不重复添加入口类型门禁。
- 状态隔离：修改或合并非当前模板所有的 dict、list 或上下文前使用 `mustDeepCopy`；只读透传不复制，调用链不得修改 `.Values` 或跨资源共享输入。当前契约明确允许注入、覆盖控制变量时，只能修改本模板拥有且契约允许的键。

## 数据合并

多个来源提供同一目标时统一采用新值覆盖旧值，不得让低优先级来源覆盖高优先级来源。

- object 使用 `mustMergeOverwrite`；数组按 Kubernetes 官方 patch merge key 转 dict 合并后再转回 list；string 及其他基本类型由新值覆盖旧值。
- `<key>FileRefs` 与原生字段的 array 合并由 `base.fileRefs` 统一处理，使用整体元素去重，不使用 patch merge key；该例外只适用于显式声明的 FileRefs 合并。
- 合并前按「状态隔离」对不允许修改的来源执行 `mustDeepCopy`；合并方向必须让高优先级来源作为覆盖方。
- 数据合并发生在字段渲染之前；除显式声明的 FileRefs 合并外，array 的 patch merge key 由消费该字段的模板在调用 `base.field` 之前完成。
- 调用方显式选择取值能力的合并模式时以该能力契约为准；实现模式见 [`template-snippets.md`](../references/template-snippets.md#数据合并)。

## 简化与改动边界

简化只在不改变当前 spec 的可观察行为、失败边界、类型与隔离边界且能以已有验证场景回归时成立；判定依据是配置点数量与同一逻辑重复实现次数减少，而非行数或字符数。

消除冗余按以下顺序进行，前者可行时不得使用后者：

1. 复用依赖层已有能力与 Helm/Sprig 内置函数，不得内联 `base.*` 或同域 `definitions.*` 已提供的取值、归一、校验、渲染与枚举逻辑。
2. 合并同构处理：同一字段处理闭环内的重复取值、同义判空、重复枚举与等价分支必须收敛为一处，不跨字段改为集中批量处理。
3. 删除中间状态，仅使用一次的临时变量与只做透传的局部变量直接内联。
4. 收敛分支结构，互斥条件不得写成嵌套 `if`，能用一次判断表达的分支不得保留两层。

以下禁令与上述顺序同时生效：

- 不得以额外 `include`、序列化/反序列化、深拷贝或重复遍历换取表面上的代码缩短，也不得为压缩行数把多个字段的处理闭环并入一行。
- 不得实现 spec 未要求的字段、参数、默认值、模式开关、可选分支或后备路径，也不得为当前输入不可能出现的情况编写防御分支或以“将来可能需要”为由预留能力或占位 `define`；只被一处调用的处理不得抽成独立命名模板或可变参数结构。
- 只修改当前 change 的 write boundary 与 writable scope，不得顺手改动相邻代码、注释、格式或命名，不得重构未损坏的逻辑，新增代码沿用文件既有风格；缺少 design 的受限直接编辑只能修改当前命令输入明确指定的精确文件，且不得改变可观察行为或共享契约；简化产生的孤立变量、参数、注释与调用必须一并删除，change 之外的既有冗余、死代码或可疑实现只报告，不删除。
- 每行改动都必须能追溯到当前 spec、design 或 task，无法追溯的改动不得保留。
- 简化后必须由 [`/opsx:verify`](../commands/verify.md) 重新执行对应验证场景并保持通过；不经实际渲染，不得把仅静态阅读的结论表述为简化完成。

## 正则契约

- 项目内固定用于校验、解析、筛选或拆分的正则统一定义于 [`templates/base/_env.tpl`](../../templates/base/_env.tpl) 的 `base.env` 返回 Map；业务模板不得内联、拼接或复制同一表达式。常量使用按领域、能力和语义分层的全大写下划线键。
- spec 只记录用户可见的匹配范围、全量或子串语义、捕获结果的顺序与类型，以及不匹配时的失败或忽略边界；design 记录 `base.env` 的精确常量键路径、source、operation 和调用层归属。
- 需要匹配完整输入的表达式必须使用 `^` 和 `$` 明确锚定；只有规格明确要求查找子串时才允许非锚定表达式。必须使用真实存在的 `must*` 变体，禁止使用非 `must*` 变体吞掉无效表达式错误。
- 捕获组从 `1` 开始引用；可选捕获组允许得到空 string，但其含义和下游处理必须由规格明确，不得用捕获失败后的空值伪装成合法默认值。
- 正则解析由拥有归一化边界的模板负责：父模板只解析自身声明的字符串简写并传递规范化结果，嵌套结构的表达式由拥有该结构的子模板继续解析。
- design 的验证设计和 tasks 必须覆盖典型匹配、边界匹配、不匹配、可选捕获为空和非法输入类型；修改 `_env.tpl` 时验证必须加载其真实实现，不得用同名 fixture 替代被修改常量。
- 具体表达式恢复、引号剥离、函数选择和常量读取方式见 [`template-snippets.md`](../references/template-snippets.md#正则实现)。

## 取值与渲染

- 多层字段统一使用 `base.get`（同名 `<叶子>Alias` 自动识别并优先），字段统一使用 `base.field` 渲染；调用方必须选择真实存在且符合字段类型的渲染模板，不得臆造命名模板。入参、优先级、合并和返回值解析遵循 [`核心模板能力调用契约`](../references/core-capabilities.md)。
- map/list 子模板按核心能力契约处理；不得把结构子模板直接作为 `base.field` 第三个参数。调用模式见 [`template-snippets.md`](../references/template-snippets.md#核心能力调用模式)。
- 失败消息统一为 `[模板名] 字段路径: 错误原因`。
- 顶层资源模板必须在 `define` 块内最先渲染固定 `apiVersion`、`kind` 头部；其后逐字段按 Kubernetes 官方字段表顺序完成 `取值 → 处理 → 渲染` 闭环，源码中的字段顺序必须与输出顺序一致。
- 优先使用适配版本中真实存在的 Helm/Sprig `must*` 变体；函数清单见 [`template-snippets.md`](../references/template-snippets.md#取值与渲染实现)。
- 规格未定义的输入字段静默忽略；禁止输出 `status` 字段及相关逻辑。
- 必填字段缺失、为 `nil` 或按规格定义为空时立即失败，不得用默认值掩盖缺失；调用 `base.get` 时必须传入必填模式（`true`），可选字段使用默认 `false`，不得用 `false` 规避必填语义，也不得对可选字段传 `true`。字段层判空只用于补充仅空白字符串等边界。非法枚举必须失败并给出合法范围。
- 枚举值以 Kubernetes 官方文档拼写为准；用户输入不强制大小写敏感，模板必须在最终渲染前通过 `base.string.enum` 归一化为官方值，再交给 `base.field` 的官方允许值列表做大小写敏感校验。
- 类型不匹配时只允许规格明确的安全转换，无法转换必须失败；字段冲突或互斥按当前规格的优先级处理，未定义优先级时必须失败。
- 整数字段统一接受 `int`/`int64` 与纯整数字符串；小数 `float64` 与其他类型由 `base.int` 中断，不做截断或取整，最终统一按 integer 输出。Helm 将 YAML 整数解码为无小数 `float64` 时按整数接受。
- boolean 字段统一遵循「缺失、为空时不渲染、显式 true/false 渲染」：缺失、`null`、空字符串与仅空白字符串视为未设置并省略字段，不得设置缺失默认值或回退值；显式 `true`/`false`（原生 bool 或任意大小写字符串）经 `base.scalar.bool` 归一化为小写 `true`/`false` 后必须渲染，不得省略或改写；其他类型、非法字符串或非标量输入由 `base.bool`/`base.scalar` 中断。该规则适用于 map 字段、字符串简写捕获字段与模板间传递的布尔值。
- boolean 字段输出守卫只能依据归一化结果非空判断，不得写成 `if <原始值>`、`if (get ...)` 或仅在 `true` 时输出；互斥、冲突与启用判断仅在归一化结果为 `true` 时触发，显式 `false` 不视为启用。
- 空值和零值是否输出由调用方字段生效条件决定（boolean 字段按上述统一规则），不得交给只接收 key/value 的通用渲染器猜测；解析错误、最终门禁和多类型分支遵循核心能力契约。
- 可选集合字段的缺失、`null`、显式空集合及清洗后为空统一按未设置处理，不输出该字段；不得为区分缺失/`null` 与显式空集合而检查 `base.get` 的原始字符串。

## 分层与依赖

`templates/` 下的一级目录 `base`、`api-resources`、`cloud` 和 `extensions` 平级。目录内部的模板可以互相调用，目录之间也允许相互调用；`base` 作为公共模板，只能依赖自身，不得调用其他目录下的模板。跨目录调用不得形成循环依赖。`templates/` 根目录文件对应父 Chart 层，可调用平级目录下的模板，`base` 不得调用根目录模板。

```text
父 Chart（跨资源编排、Hooks）
  ↓
平级目录（目录内、目录间均可相互调用）
  api-resources/<APIGroup> · cloud/<Provider> · extensions/<Project>
  ↓  单向调用
base（公共模板）：只被调用，不调用其他目录
```

| 依赖域 | 资源层 | 共享结构层 |
|---|---|---|
| Kubernetes 原生 API | `api-resources/<APIGroup>` | `api-resources/Definitions`、`api-resources/Old` |
| 云厂商 | `cloud/<Provider>` | `cloud/<Provider>/Definitions` |
| 扩展项目 | `extensions/<Project>` | `extensions/<Project>/Definitions` |

- `base` 提供取值、校验、转换、序列化、路径、错误及 Kubernetes 基础值等无状态原子能力和项目级基础类型；只能依赖 `base` 内模板，不得感知或调用其他目录下的模板。
- 公共模板（`base.*` 基础能力模板，以及任意目录下命名超过 2 段的模板，如 `x.x.x`）只处理数据，仅返回处理后的结果数据字符串，不渲染结果；不得像其他模板一样调用 `base.field` 做字段渲染处理，字段生效判断与渲染由消费方负责。
- 新资源所需的通用校验与归一化先放在 `api-resources/Definitions` 所属定义内；两个及以上 API 组共用时才提升到 `base`。新增 `base.*` 能力时，design 必须将该依赖标为 `availability: unavailable`、`source: 无`、`operation: add`，并与实际实现一致。
- `api-resources/Definitions` 保存 Kubernetes 原生 API 中可跨资源复用的结构；`api-resources/Old` 保存 Kubernetes 官方文档中同一结构名出现在多个 API 组的旧版/legacy 形态，二者平级，可互相调用。
- `api-resources/<APIGroup>` 对齐 Kubernetes 官方 API；只有目标 API 字段确实嵌套其他 API 组结构时才允许跨组依赖，不得借此组合多个独立资源。
- `cloud/<Provider>/Definitions` 与 `extensions/<Project>/Definitions` 分别保存所属域内可跨资源复用的结构；跨目录调用不改变模板与结构的归属域。
- cloud 或 extensions 的 API schema 明确嵌套 Kubernetes 原生类型时，可以依赖对应的 `api-resources/<APIGroup>` 类型模板；该依赖不得用于组合独立资源。extensions 模板必须明确对应的 CRD API group 和 version。
- 多个独立资源的组合、执行顺序和 Helm Hooks 只由父 Chart 负责。

## 目录、文件与模板命名

- 模板目标产物必须记录 define 名称和 `templates/` 下的路径，并符合本节的命名空间、依赖域、目录和文件名规则。
- 一级分类目录只使用 `base`、`api-resources`、`cloud` 和 `extensions`。`<APIGroup>` 使用 Kubernetes 官方 API group 的稳定目录名；`<Provider>` 与 `<Project>` 使用对应厂商或扩展项目的正式名称，禁止为同一来源创建大小写或别名不同的重复目录。`Definitions` 与 `Old` 只允许出现在上表规定的同域共享结构层位置；`Old` 只接收官方文档中同一结构名在多个 API 组都有定义的旧版/legacy 形态，仅有单组定义的结构留在 `Definitions`。
- [`templates/`](../../templates/) 下除 `NOTES.txt` 外的文件必须以 `_` 开头。
- `templates/base/` 文件使用 `_<小写能力名>.tpl`；`templates/` 根目录文件使用 `_<小写能力名>.tpl`；资源、共享结构和 CRD 文件使用与 Kubernetes Kind 或结构名一致的 `_<名称>.tpl`，保留 `API` 等官方缩写，例如 `_Deployment.tpl` 和 `_APIGroup.tpl`。
- 命名模板使用稳定命名空间：`templates/` 根目录为 `chart.<能力>`；base 为 `base.<能力>`；Kubernetes 共享结构与资源分别为 `definitions.<能力>`、`old.<能力>` 和 `<小写 API 组>.<能力>`；云厂商资源与共享结构分别为 `cloud.<小写厂商>.<能力>` 和 `cloud.<小写厂商>.definitions.<能力>`；扩展项目资源与共享结构分别为 `extensions.<小写项目>.<能力>` 和 `extensions.<小写项目>.definitions.<能力>`。
- 能力名使用小驼峰；官方缩写可以保留大写，例如 `apps.deployment`、`definitions.objectMeta` 和 `definitions.APIGroup`。
- Helm 命名模板位于全局命名空间；新增 `define` 前必须查重。已发布名称属于调用契约，未经规格迁移不得改名或复用为其他语义。
- 非 base 文件围绕与文件名对应的主模板组织；辅助模板沿用同一命名空间和能力前缀，不得在同一文件混入无关能力。

## 模板定义与注释

- 每个命名模板必须使用中文整体契约注释，且紧邻对应 `{{- define "x.y" -}}` 之前，不得写入 `define` 块内；契约内容和字段注释遵循 [`命名模板注释`](../references/template-snippets.md#命名模板注释)。
- 直接渲染 Kubernetes API 字段时，每个字段必须在 `define` 块内、紧邻对应处理闭环之前使用中文注释；整体契约中的字段概述不得替代该注释。
- 整体契约只写输出范围、类型/异常边界与委托关系，不复述取值、解析、校验、中断的逐步流程；字段注释只写字段名、官方 API 类型与一句话职责。
- API 类型必须按官方字段表原样记录；Schema 约束与 Helm/Sprig 运行时类型不得替代或拼接为 API 类型。典型映射见 [`API 类型表达`](../references/template-snippets.md#api-类型表达)。
- 新增或修改直接 `include` 时，被调用模板的 `define` 名称、传入上下文和最小返回边界必须由当前 spec、design 与适用规则唯一确定；否则不得生成执行契约。可以引用 design 标记为 unavailable 的被调用模板，但不得在当前 change 中创建未经授权的实现或占位 `define`。
- 库 Chart 命名模板首尾不得输出 `---`，不得通过 `range` 自行拼接多个独立资源。
- 缩进、空行、变量命名、字段处理顺序和 define 写法遵循 [`模板排版与变量命名`](../references/template-snippets.md#模板排版与变量命名)；隔离验证 fixture 只证明当前模板自身调用和分支行为。

## 资源与父 Chart 边界

- Kubernetes 名称和标签使用 [`核心模板能力调用契约`](../references/core-capabilities.md) 中的共用入口，不得在资源模板重复实现。
- library Chart 负责单个资源渲染和嵌套资源上下文隔离；父 Chart 负责跨资源编排与 Helm Hooks。
- 父 Chart 必须以可写 map 构造局部 `$ctx` 并将其作为顶层资源模板的上下文；顶层资源模板依赖该调用契约，不重复使用 `kindIs "map"` 等入口类型门禁。该约定不适用于 `include` 返回字符串的结构恢复：子模板输出仍须执行 YAML 错误保护，单一目标类型由最终 `base.*` 渲染模板执行类型门禁，多类型输入由调用方使用 `kindIs` 选择分支。
- 上下文身份控制键是内部私有字段，固定以 `base.get` 关闭别名（`alias` 为 `false`）按字面键读取，不参与别名识别，且不得进入任何输出：
  - `_kind`：当前结构身份，只由拥有该结构的模板写入；不拥有该结构的下游定义和子模板只读使用或继续传递，不得自行新增或覆盖。当前规格或变更规格明确要求时，拥有该结构的模板可以原地覆盖已有值并继续传递同一上下文。
  - `_rkind`：顶层资源 kind，只由顶层资源模板写入，取值与该模板固定输出的 `kind` 一致；拥有嵌入结构的模板负责向脱离父上下文的元素注入同一取值。
  - `_pkind`：父级身份兼容只读键，有效资源身份取 `coalesce _pkind _kind`；任何模板不得写入或覆盖，委托 metadata 前必须移除用户数据中的同名键。
- 上述身份控制键写入属于模板自身所有权的原地写入，不要求 `mustDeepCopy`；其他模板修改前仍按状态隔离处理。
- 二级嵌套资源在子模板入口使用 `mustDeepCopy` 与 `mustMergeOverwrite` 构造隔离上下文。
- 父 Chart 通过局部 `$ctx` 注入业务配置，不得直接修改全局上下文。

## 安全与验证

- Pod 安全相关字段遵循 boolean 统一规则：不内置默认值，缺失时不渲染；显式 `false` 按显式值渲染。
- values、样例和文档不得硬编码密钥、令牌、证书或私钥。
- `/opsx:code` 只负责编写 write boundary 内的正式代码，不执行静态检查、扫描、lint 或渲染整个 Chart。
- `/opsx:verify` 的最小 application Chart 只能创建在 `/tmp/sd-kube-chart/<change-id>*`，只加载当前 change 已变更模板及必要依赖并实际执行 `helm template`；同一 change 可复用目录，不得混入其他 change 的模板与 fixture。
- 最小 Chart 必须覆盖最小有效输入、较完整有效输入和关键失败输入；同名最小 fixture 只证明当前模板自身的调用和分支行为，不得表述为真实依赖集成通过。
- `/opsx:ck:publish` 必须对整个 Chart 实际执行 `helm lint .`，并用仓库真实存在的 Helm 命令验证核心样例和关键失败输入；轻量静态检查、隔离 Chart、Markdown checklist、静态推断或臆造校验器不得替代该检查。
- 临时验证文件只能创建于 `/tmp/sd-kube-chart/`，验证后保留由用户统一清理。
