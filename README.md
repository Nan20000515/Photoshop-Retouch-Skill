# P图 · Photoshop Portrait Skill

用 Codex 操作本机 Photoshop 精修人像，保留原片，输出高质量 JPG、分层 PSD 和一张中文标注对比图。

## 适用环境

本项目包含 Codex 技能说明和三个 Swift 辅助工具。修图时，Codex 根据照片和指令组织 Photoshop 操作。需要自行安装 Photoshop 桌面版，并允许 Codex 访问指定照片和操作 Photoshop。项目不包含 Photoshop、自动修图插件或模型权重。

已在 macOS 和 Photoshop 2026 上使用。辅助工具依赖 Swift 和 macOS 的 AppKit，可在终端运行 `swift --version` 检查工具链。Windows 尚未适配这三个工具。没有工具时可在 Photoshop 里手动检查和排版。

## 安装

下载仓库并解压，找到 `skills/ptu`。将整个 `ptu` 文件夹复制到用户目录下的 `~/.agents/skills/`。安装后检查 `~/.agents/skills/ptu/SKILL.md` 是否存在。如果已安装同名技能，先备份并比较版本。也可以仅安装在当前项目的 `.agents/skills/` 目录下。

在 Codex 里输入 `$ptu` 选择技能。如果未显示，重启 Codex 后再试。参见 [Codex 技能文档](https://developers.openai.com/codex/skills/)。

## 第一张试片

在 Codex 中附上一张有权处理的照片，输入下面的指令。

> 用 $ptu 在 Photoshop 里只试修这张照片。保持原来的光向、脸型和身材比例，保留特征痣，淡化暂时性红印，清理地面杂物。导出后检查眼角、嘴角和下颌线，确认提亮没有削弱面部和身体的立体感。另存分层 PSD、JPG 和一张标注对比图。

默认完整流程会调整身形和轮廓。可指定力度，也可以只做调色或皮肤修复。建议先看一张成片再批量处理。大尺寸 PSD 和 Photoshop 暂存文件会占用较多磁盘空间。

## 单独测试真实肤质平肤

> 用 $ptu 从原图副本只做真实肤质平肤。局部压柔亮边、轻补沟底，保留毛孔、特征痣和骨相阴影。不要调色、改变五官或加妆。用同一张图标注原图和修后差异。

## 工作流程

1. 保留原片底层，按可见部位调整头脸、发丝、皮肤、身形与衣料。禁止换脸或把原片五官裁下贴回。
2. 沿现场光调色，按需清理地面。对照相同构图与形状的调色前后版本，检查脸颊、下颌、肩臂和腰腹的明暗过渡。
3. 重新打开实际导出图，逐张看全图和放大细节。若出现接缝、肢体扭曲或暗部过亮，回退相关图层再复查。
4. 将身形与头脸的修前修后对比放在同一张图里，各区下方列出具体变化。

## 辅助工具

| 文件 | 用途 |
| --- | --- |
| [compare.swift](skills/ptu/scripts/compare.swift) | 按传入坐标绘制中文引线和说明 |
| [structure.swift](skills/ptu/scripts/structure.swift) | 比较指定区域的纹理偏移和边缘变化，生成离线检查页 |
| [depth.swift](skills/ptu/scripts/depth.swift) | 比较选定区域的亮面、过渡面和暗面明度 |

坐标需要根据每张照片重新选择。检测只能提示疑点，无法保证人体结构自然或代替目视检查。完整操作和参数见 [SKILL.md](skills/ptu/SKILL.md)。

在仓库根目录运行明度检查的内置测试，无需提供照片。

```sh
swift skills/ptu/scripts/depth.swift --test
```

## 隐私与反馈

离线检查页内嵌照片预览。请将照片、工作目录和导出文件保存在仓库以外。提交问题时请提供系统版本、Photoshop 版本、复现步骤和脱敏错误信息。不要上传未经授权的肖像、带定位信息的原片或含个人路径的日志。

本项目由社区独立维护，与 Adobe 或 OpenAI 无官方隶属关系。
