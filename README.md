# growingio-sdk-web-saas

> ⚠️ **重要说明：此 SDK 已停止维护**
> 
> 本 SDK 是为老 SaaS 平台设计的 2.0 版本，新 SaaS 平台无法兼容。此项目仅为开源目的，不再提供维护和技术支持。
> 
> **强烈建议使用最新的 4.0 版本 SDK：**
> - 项目地址：[growingio-sdk-webjs-autotracker](https://github.com/growingio/growingio-sdk-webjs-autotracker)
> - 4.0 版本具备更好的性能、更完善的功能和持续的技术支持
> - 支持现代浏览器和最新的 Web 标准

一个开源的 Web 端用户行为数据采集 SDK，支持自动埋点和手动埋点。

## 特性

- 🚀 自动采集页面浏览、点击、表单提交等用户行为
- 📊 支持自定义事件和用户属性
- 🔧 灵活的配置选项
- 📱 支持单页面应用（SPA）
- 🌐 跨域数据采集支持
- 📦 轻量级，压缩后约 50KB

## 环境要求

- Node.js 10.x（硬性要求，高于 10.x 版本会导致打包失败）
- npm >= 6.0.0 或 yarn >= 1.0.0

## 快速开始

### 本地构建

如果需要本地构建，可以下载源码：

```bash
git clone https://github.com/your-username/web-autotracker-2.0.git
cd web-autotracker-2.0
npm install
npm run build
```

## 开发调试命令

```bash
npm run start    # 本地开发模式（热更新）
npm run test     # 运行测试用例
npm run build    # 打包 SDK
npm run publish  # 构建并发布
```

## 版本说明

### 关于此 SDK

此 Web AutoTracker SDK 是为 GrowingIO 老 SaaS 平台开发的历史版本，具有以下特点：

- ✅ **功能完整**：包含完整的 H5 页面追踪功能
- ⚠️ **兼容性限制**：仅适用于 GrowingIO 老 SaaS 平台
- 🚫 **不再维护**：此项目不再进行功能更新和 bug 修复
- 📚 **开源目的**：仅为学习和参考目的开源

### 推荐使用新版本

强烈建议使用 GrowingIO 4.0 版本的 WebJS SDK：

- 🆕 **最新技术**：基于最新的 Web 技术栈
- 🔄 **持续维护**：官方团队持续维护和更新
- 🚀 **更好性能**：优化的性能和更小的体积
- 🛡️ **更强兼容性**：支持新老 SaaS 平台
- 📖 **完善文档**：详细的集成文档和示例

**4.0 版本项目地址**：https://github.com/growingio/growingio-sdk-webjs-autotracker

## 许可证

本项目采用 [GPL-3.0](LICENSE) 许可证。
