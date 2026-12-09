# WeType Theme Contribution

本文规定新增或调整主题时需要核对的颜色角色、构建配置和验证记录。

## 1. 提取完整色系

先确认官方包的版本、构建号和架构。不同构建的二进制偏移不能互用。以实际资源和代码为准，不能只从一张截图取主色后把所有颜色替换成同一值。

逐个记录这些表面：

- 候选窗选中背景、V 菜单选中态、菜单强调色和浅色背景。
- 设置页「外观」示例的四个渐变停靠点，以及第 1 个候选项的选中背景。
- 按钮两端颜色、语音波纹两端颜色、语音浅色强调色。
- 手机和工具栏示例各自的渐变停靠点。
- 设置图标 SVG/PNG 的原始颜色、目标颜色、alpha 和准确资源计数。
- Dark Aqua、Aqua 等外观变体中单独存储的颜色。

一个颜色值只有在确认所有使用场景相同后才共享。颜色名称、RGBA/ARGB 顺序、alpha 语义以及浅色/深色外观要记录在对应构建的反向工程参考中。

## 2. 更新主题配置

在 `references/theme-palettes.js` 增加主题对象，并保持字段结构与现有主题一致。`appearanceSelectedBackground` 表示外观示例里被选中候选项的实色背景，必须使用候选主色，不能使用 `appearance[0]`、`settingsLight` 或半透明淡化色。`appearanceSelectedForeground` 需保证文字对比度。

保留独立的色阶：

- `appearance`、`phonePreview`、`toolbarPreview`：各自四个渐变停靠点。
- `buttonGradient`、`voiceGradient`：各自两个渐变停靠点。
- 候选选中色、设置强调色、深色档、浅色背景、图标颜色：按实际用途分别定义。

候选窗主题主色应在 `nativeCandidate`、`namedColors.candidate` 与 `appearanceSelectedBackground` 之间保持一致。若某个官方表面确实使用不同颜色，应在配置说明及参考文档中写明依据。

`appearanceSelectedBackground` 和 `appearanceSelectedBackgroundDark` 是主题设计值。697 的构建器会通过 `aot_snapshot_colors.pl` 将设置页的六个颜色值编码为 Dart 有符号变长整数，并保留原始记录宽度。`settingsAccentDark` 单独定义设置页深色档。不能把 ARGB 原始字节直接写入快照；657、684、689 的同类记录暂时保持原值，只有完成对应版本的启动和实际渲染验证后才能启用。

## 3. 使用预览器

直接打开 `references/theme-picker.html`，离线切换 `macBlue`、`rosePink` 和 `wechatGreen`。检查外观示例中的「1 微信」底色、候选窗、四档渐变、按钮、语音波纹和色值读数。选中背景应为主色实底，不能因放在渐变背景上而误读成浅色档。

## 4. 添加构建补丁

为每个支持的 WeType 构建及 arm64/x86_64 分别记录补丁：

1. 使用该构建的官方包和切片重新定位目标颜色，不复用其他构建的偏移。
2. 记录文件、切片、thin-file offset、原始字节、目标字节、表面名称和资源数量。
3. 补丁必须拒绝意外原始字节，并允许对目标文件重复运行而不再改变结果。SVG 补丁器先核对完整源色计数，只接受官方源资源或完整已改色资源；部分改动和缺失计数必须在写入前失败。
4. 更新对应 `patch_wetype_*`、构建脚本、验证脚本和 `*-reverse-engineering.md`。
5. 新主题使用独立配置驱动颜色值，不增加无守卫的全局字符串替换。
6. 新增 WeType 构建时，同步更新 `verify_official_wetype.sh` 的源包指纹，以及 `wetype-theme` 的构建、签名和验证脚本映射。

## 5. 验证与提交

在官方包副本上构建，不触碰安装路径。分别验证 arm64 和 x86_64、资源计数、补丁幂等性、签名与版本清单，并用独立的已知值校验编码。新增构建或修改设置页 AOT 补丁时，还要启动已签名候选包的设置页，检查相关控件和外观示例实际显示；签名、字节校验和进程存活不能替代界面检查。按 `references/version-adaptation-and-acceptance.md` 分别记录验证证据。

每次改色安装均使用 `scripts/install_wetype_and_check.sh`：它在替换前验证候选包并检查设置页启动，在替换后核对签名、快捷键绑定、相隔 5 秒的两次 TIS 状态和已安装设置页启动。若输入源缺失、重复、未选中或状态不稳定，命令会打开键盘设置并引导移除重加，完成后自动复查；复查未通过时必须返回失败，不得报告改色完成。已有安装可运行 `wetype-theme tis-check` 和 `wetype-theme settings-check` 分别检查输入源和设置进程。

普通改色不要求打开 TextEdit。只有实际切换、输入或特定宿主兼容性出现问题时，才进入 TextEdit、Edge 或目标应用测试。

提交前检查：

- 三套主题都能被 `theme_query.pl` 正确读取。
- 主题预览中的选中候选背景与配置一致，文本可读。
- 四档渐变、按钮渐变、语音波纹和图标颜色没有被压平。
- 参考文档中的目标字节和验证范围与实际脚本一致。
- 仓库中不含 WeType.app、签名包、用户词库、密钥或个人签名材料。
