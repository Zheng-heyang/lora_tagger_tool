# LoRA 数据集批量打标工具

给一个文件夹里的所有图片批量打 prompt tag，标签可手动增删改查，最终为每张图生成与图片同名的 `.txt` 标签文件——直接就是 kohya-ss / sd-scripts / OneTrainer 训练 LoRA 要的格式。

- **网页界面**：缩略图墙看图打标，边看边改，保存即写盘
- **自动反推**：本地 WD14 ONNX 模型（CPU 就能跑，约 0.7 秒/张），不依赖 torch 和显卡
- **手动编辑**：单张改标签、从已有标签库点选插入、常用模板一键追加
- **批量操作**：全局加标签 / 删标签（支持正则）/ 替换 / 转小写 / 空格↔下划线 / 去重 / 清理稀有标签
- **查询统计**：每个标签出现在多少张图里、按标签找图、查单图内重复标签、导出全表 CSV
- **安全**：原有 txt 自动备份到 `.tag_backup/`，删除/替换不会一把火烧掉历史标注

## 目录结构

```
image_tagger/
├── core.py          # 数据层：扫描、读写 txt/json、批量增删改、查询统计
├── tagger_wd14.py   # WD14 ONNX 反推（模型下载、预处理、阈值过滤）
├── app.py           # Gradio 网页界面
├── cli.py           # 命令行（无界面服务器批量跑）
└── tests/smoke_test.py   # 55 项自测
docs/                # 界面截图
demo_dataset/10_demo # 8 张示例图，可用来试流程（第一次打开会往里写 txt）
requirements.txt
run_gui.sh / run_gui.bat
```

## 安装

```bash
python -m pip install -r requirements.txt
```

只需要 Python 3.9+、CPU 即可；想要更快的反推可以装 `onnxruntime-gpu`。

## 启动

```bash
# 直接跑，界面里再填目录
python -m image_tagger.app

# 或者带上默认目录
python -m image_tagger.app --dir ./demo_dataset --port 7860
# Windows：run_gui.bat D:\datasets\my_lora
```

浏览器打开 <http://127.0.0.1:7860>。

## 界面怎么用

![单张打标](docs/01_单张打标.png)

1. **① 数据集与全局设置**：填图片文件夹 → 点「加载」。触发词（例如 `ohwx`）和固定前缀（例如 `masterpiece, best quality`）填在这里，点下面那个按钮就能一键套到全部图片。
2. **缩略图墙**：点哪张，右侧就切到哪张；也可用「上一张 / 下一张」或「跳到指定图片」。
3. **标签框**：直接编辑，逗号分隔。改完点「保存当前标签」立刻写 `.txt`。
4. **从已有标签库插入**：多选库里已有的标签，点「插入」补到当前图，避免手打错字。
5. **常用标签模板**：画质词、构图词、白底、负面示例，一键追加（不会覆盖已有标签）。

![自动打标](docs/04_自动打标.png)

**② 自动打标（WD14）**：

- 「自动反推这张」只处理当前图；「批量自动打标」按参数跑整个数据集
- 阈值：通用标签 0.35 起步，角色/版权 0.90；标签太多就往 0.4~0.5 调，太少往 0.25 调
- 角色标签（`hatsune miku` 这类）和作品标签（`genshin impact` 这类）默认**不保留**——练画风/角色一致性时容易污染；如果你是练具体角色，就勾上
- 默认「跳过已有标签的图片」，想全部覆盖就取消勾选
- 首次运行会下载模型到本地缓存（默认 `SmilingWolf/wd-swinv2-tagger-v3`，约 400MB）

![批量操作](docs/02_批量操作.png)

**③ 批量增删改**：先选作用范围（全部 / 当前 / 未标注），然后：

| 操作 | 说明 |
|---|---|
| 添加 | 逗号分隔；可选插到最前或最后；已有同名标签不会重复写 |
| 移除 | 支持正则，例如 `^.+_(hair|eyes)$` 一次清掉所有头发/眼睛标签 |
| 替换 | `old → new`，新值留空就是删除；正则勾上后可按模式改 |
| 规范化 + 去重 | 统一小写、空格↔下划线（booru 风格 `long_hair`）、去掉重复 |
| 清理 / 截断 | 删掉只出现 1 次的偶然标签（阈值可调），或每张只保留前 N 个高频标签 |

![标签库与查询](docs/03_标签库与查询.png)

**④ 标签库与查询**：标签按出现图片数排序，点「图片数」就能看出哪些词是噪音；查询支持包含 / 完全匹配 / 正则三种模式，还能查单张图内部有没有重复标签。

**⑤ 保存与导出**：`全部写盘` 把所有修改落盘；`导出 CSV` 得到一张"图片 + 目录 + 标签"的总表，方便拿去核对。

## 命令行（无界面）

```bash
# 全自动反推（跳过已有标签的图）
python -m image_tagger.cli --dir ./10_style --auto

# 指定阈值 / 保留角色标签 / 最多 25 个标签 / booru 下划线风格
python -m image_tagger.cli --dir ./10_style --auto \
    --threshold 0.4 --include-character --max-tags 25 --underscore

# 覆盖已有标注重跑
python -m image_tagger.cli --dir ./10_style --auto --overwrite

# 加触发词和画质词
python -m image_tagger.cli --dir ./10_style --trigger ohwx \
    --prefix "masterpiece, best quality" --apply-prefix

# 全局改标签（可多次 --replace）
python -m image_tagger.cli --dir ./10_style \
    --replace "long hair=long_hair" --replace "solo=solo focus"

# 正则清理 + 去重 + 转小写
python -m image_tagger.cli --dir ./10_style --remove "^.+_background$" --regex --normalize

# 只看不做（确实不写盘）
python -m image_tagger.cli --dir ./10_style --stats 30 --dry-run

# 查询 / 导出
python -m image_tagger.cli --dir ./10_style --find 1girl
python -m image_tagger.cli --dir ./10_style --export tags.csv
```

`python -m image_tagger.cli -h` 看全部参数。

## 产出文件长什么样

```
10_style/
├── img_01.png
├── img_01.txt          # ← 训练真正读的文件：1girl, solo, silver hair, standing
└── img_01.tags.json    # ← 审计用：来源（auto/manual）、更新时间、备注
```

`img_01.txt` 内容就是一行逗号分隔的标签：

```
ohwx, masterpiece, best quality, 1girl, solo, silver hair, looking at viewer
```

`.tags.json` 只是给人和脚本看的记录，训练器不读它，删掉不影响训练。

## 接 kohya / sd-scripts 训练

目录名前缀的数字是 repeat 次数，工具会递归扫描并就近写 txt，所以直接这么放就行：

```
dataset/
└── my_lora/
    └── 10_ohwx style/      # 每张图每 epoch 重复 10 次
        ├── img_01.png / img_01.txt
        └── ...
```

`config.toml` 片段：

```toml
[[datasets]]
resolution = 1024
batch_size = 1
  [[datasets.subsets]]
  image_dir = "dataset/my_lora/10_ohwx style"
  caption_extension = ".txt"
  num_repeats = 1        # 重复次数已经写在目录名里，这里保持 1
```

标签顺序不影响训练，但建议把**触发词 + 画质词放最前**（工具的「应用触发词/前缀」就是干这个的）。

## 模型选择

| 模型 | 体积 | 适用 |
|---|---|---|
| `SmilingWolf/wd-swinv2-tagger-v3` | ~400MB | 默认，速度和准确度平衡 |
| `SmilingWolf/wd-vit-tagger-v3` | ~400MB | 细节标签更全 |
| `SmilingWolf/wd-eva02-large-tagger-v3` | ~1GB+ | 最准，慢，适合最后过一遍 |
| `SmilingWolf/wd-v1-4-moat-tagger-v2` | ~130MB | 老机器 / 只想快速跑 |

离线或公司网络下载不动时，手动下 `model.onnx` + `selected_tags.csv` 放同一目录，把「模型」填成该目录路径即可；也可以先 `export HF_ENDPOINT=https://hf-mirror.com` 走镜像。

## 常见问题

- **模型下载失败**：见上一条；工具会明确提示是"本地路径不存在"还是"下载失败"。
- **标签写乱了想回滚**：每次覆盖已有 txt 前都会把旧内容存一份到 `<数据集>/.tag_backup/`（首次才存，不会反复覆盖备份），复制回来即可。
- **不想留 json**：界面上取消「附 .tags.json」，CLI 加 `--no-json`。
- **图片很多很卡**：缩略图墙一次渲染全部图片，几千张时建议先用 CLI 批量跑，再在界面里抽检。
- **中文路径 / 中文标签**：文件读写统一 UTF-8，`导出 CSV` 用 `utf-8-sig`，Excel 打开不乱码。
- **只想要"复制粘贴同一套标签"**：用批量「添加」即可，不需要装模型。

## 自测

```bash
python image_tagger/tests/smoke_test.py
```

会现场生成 8 张测试图，覆盖：扫描/读写/备份/批量增删改/正则/前缀/统计/查询/CSV 导出、CLI 全流程与 dry-run、界面回调与真实 HTTP 启动，共 55 项断言。
