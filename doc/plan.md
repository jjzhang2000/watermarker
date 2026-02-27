# Flutter 照片水印应用 - 迭代开发计划

## 项目目标

创建一个支持手机、平板、桌面的Flutter应用，能够为照片添加基于EXIF信息的水印。

---

## 阶段 1：项目初始化与基础架构

**目标**：搭建可运行的项目骨架

1. 创建Flutter项目，配置多平台支持（Android、iOS、Windows、macOS、Linux）
2. 设置项目目录结构
3. 添加基础依赖（provider/riverpod状态管理、go_router路由）
4. 实现基础导航框架（主页、设置页占位）

**交付物**：可在各平台运行的空白应用框架

---

## 阶段 2：照片选择功能

**目标**：能够从设备选择照片

1. 集成 `image_picker` 或 `photo_manager` 库
2. 申请相册访问权限（各平台权限配置）
3. 实现单张照片选择
4. 显示选中照片的预览

**交付物**：可选择照片并预览的应用

---

## 阶段 3：EXIF信息读取

**目标**：解析并展示照片元数据

1. 集成EXIF读取库（如 `exif`、`flutter_exif_plugin`）
2. 解析关键EXIF字段：
   - 拍摄设备品牌（Make）
   - 设备型号（Model）
   - 拍摄时间（DateTimeOriginal）
   - GPS位置信息（GPSLatitude/GPSLongitude）
   - 拍摄参数（光圈Aperture、快门ExposureTime、ISO、焦距FocalLength等）
3. 设计EXIF信息展示界面

**交付物**：可显示照片EXIF信息的应用

---

## 阶段 4：基础水印功能

**目标**：实现最简单的文本水印

1. 设计水印模板数据结构
2. 实现固定文本水印渲染
3. 水印位置选择（9宫格位置）
4. 基础样式设置（字体大小、颜色）

**交付物**：可添加简单文本水印的应用

---

## 阶段 5：水印预览与自定义

**目标**：完善水印编辑体验

1. 实时水印预览
2. 水印样式自定义：
   - 字体选择
   - 文字颜色、阴影
   - 透明度调节
3. 水印位置拖拽调整
4. 支持多行水印

**交付物**：具备完整水印编辑功能的应用

---

## 阶段 6：内置模板系统

**目标**：提供预定义的水印模板

1. 设计模板数据模型
2. 创建内置模板：
   - 简约模板（品牌+型号）
   - 专业模板（完整拍摄参数）
   - 旅行模板（时间+地点）
   - 自定义模板
3. 模板选择界面
4. 模板与EXIF字段动态绑定

**交付物**：拥有多个内置模板的应用

---

## 阶段 7：保存与导出

**目标**：保存处理后的照片

1. 水印图片合成导出
2. 保存到相册/指定目录
3. 导出质量设置
4. 批量处理多张照片

**交付物**：完整可用的水印应用

---

## 阶段 8：完善与优化

**目标**：提升用户体验

1. UI/UX美化与适配（平板、桌面布局）
2. 深色模式支持
3. 处理进度反馈
4. 错误处理与用户提示
5. 性能优化（大图处理）

**交付物**：完善的正式版本

---

## 技术选型

| 用途 | 推荐方案 |
|------|----------|
| 状态管理 | Riverpod 或 Provider |
| 路由 | go_router |
| 图片选择 | photo_manager（更强大）或 image_picker |
| EXIF解析 | exif 或 flutter_image_compress |
| 图片处理 | image 库 |
| 本地存储 | shared_preferences + hive |

---

## 目录结构规划

```
lib/
├── main.dart
├── app.dart
├── core/
│   ├── constants/
│   ├── theme/
│   └── utils/
├── features/
│   ├── photo/
│   │   ├── data/
│   │   ├── domain/
│   │   └── presentation/
│   ├── exif/
│   │   ├── data/
│   │   ├── domain/
│   │   └── presentation/
│   ├── watermark/
│   │   ├── data/
│   │   ├── domain/
│   │   └── presentation/
│   └── template/
│       ├── data/
│       ├── domain/
│       └── presentation/
├── shared/
│   └── widgets/
└── l10n/
```
