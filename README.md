# Photo Watermarker

一款跨平台的照片水印应用，支持手机、平板和桌面端，能够为照片自动添加基于EXIF信息的水印。

## 功能特性

- 📷 **照片选择** - 从相册选择照片进行处理
- 📊 **EXIF解析** - 自动读取照片元数据（设备品牌、型号、拍摄时间、GPS位置、拍摄参数等）
- 🎨 **水印模板** - 内置多种水印模板，支持自定义
- 💾 **多平台支持** - 支持 Android、iOS、Windows、macOS、Linux

## 平台支持

| 平台 | 支持状态 |
|------|----------|
| Android | ✅ |
| iOS | ✅ |
| Windows | ✅ |
| macOS | ✅ |
| Linux | ✅ |

## 开发环境

- Flutter SDK: >=3.0.0
- Dart SDK: >=3.0.0

## 开始使用

### 安装依赖

```bash
flutter pub get
```

### 运行应用

```bash
# Android
flutter run -d android

# iOS
flutter run -d ios

# Windows
flutter run -d windows

# macOS
flutter run -d macos

# Linux
flutter run -d linux
```

## 项目结构

```
lib/
├── main.dart
├── app.dart
├── core/
│   ├── constants/
│   ├── theme/
│   └── utils/
├── features/
│   ├── photo/          # 照片选择功能
│   ├── exif/           # EXIF解析功能
│   ├── watermark/      # 水印处理功能
│   └── template/       # 模板管理功能
├── shared/
│   └── widgets/
└── l10n/
```

## 开发计划

详见 [doc/plan.md](doc/plan.md)

## 技术栈

- **状态管理**: Riverpod
- **路由**: go_router
- **图片选择**: photo_manager
- **EXIF解析**: exif
- **图片处理**: image

## License

MIT
