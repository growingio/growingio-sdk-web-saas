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

### 集成代码

请将以下代码放置到需要分析的页面中的 `<head>` 和 `</head>` 标签之间：

```html
<!-- GrowingIO Analytics code version 2.1 -->
<!-- Copyright 2015-2022 GrowingIO, Inc. More info available at http://www.growingio.com -->
<script type='text/javascript'>
!function(e,t,n,g,i){e[i]=e[i]||function(){(e[i].q=e[i].q||[]).push(arguments)},n=t.createElement("script"),tag=t.getElementsByTagName("script")[0],n.async=1,n.src=('https:'==document.location.protocol?'https://':'http://')+g,tag.parentNode.insertBefore(n,tag)}(window,document,"script","assets.giocdn.com/2.1/gio.js","gio");
  gio('init', 'your-project-id', {});
  
  //custom page code begin here
  
  //custom page code end here
  
  gio('send');
</script>
<!-- End GrowingIO Analytics code version: 2.1 -->
```

> **注意**：请使用您创建 Web 应用所在项目的项目 ID 替换代码中的 `your-project-id`。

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

## 配置选项

## 配置系统变量

设置系统变量的代码请插入上述追踪代码的 `custom page code` 部分，在 `init` 和 `send` 中间。

### hashtag 系统变量

GrowingIO 默认不会把 hashtag 识别成页面 URL 的一部分。对于使用 hashtag 进行页面跳转的单页面网站应用来说，可以启用 hashtag 作为标识页面的一部分：

```javascript
gio('config', {'hashtag': true}); // 放在 init 和 send 之间
```

以此监听 hashtag 的变化，并采集不同页面的数据。每次 hashtag 的改变都会触发一次 PV，hashtag 的信息也会记录在页面 URL 中。

### 其他系统变量

```javascript
// 修改系统变量
gio('config', {
  hashtag: true,              // 启用 hashtag 监听
  sampling: 0.1,              // 设置采样率（0-1 之间）
  sessionTimeout: 1800000,    // 设置会话超时时间（毫秒）
  pathCaseSensitive: false,   // 设置页面标题大小写敏感
  zone: 'cn'                  // 设置数据上报域名区域 ('cn' 或 'us')
});
```

## 高级设置

高级设置可以帮助您更自如地进行圈选操作，请将高级设置插入您 Web 应用的 HTML 代码中。

### 1. 设置采集容器（data-growing-container）

GrowingIO 默认视 button 或 a 标签为可圈选容器。同时，默认可以圈选页面 DOM 上所有叶子结点和叶子结点的上一级父节点。

当您想以 button 和 a 标签以外的标签作为容器进行圈选时，您可以为期望圈选的容器标签添加 `data-growing-container` 属性，圈选时即可圈到这个容器。容器内子标签的点击都会汇总到容器中。

```html
<div id="1" data-growing-container>
  <div id="2">
    <h1 id="3">商品名称</h1>
  </div>
  <div id="4">
    <div id="5">商品图片</div>
  </div>
  <div id="6">
    <div id="7">商品描述</div>
  </div>
</div>
```

### 2. 设置采集文本信息（data-growing-title）

对于一些图片或者区块，可以通过设置 title 或者 `data-growing-title` 属性来设置采集点文本，其中 title 的优先级高于 `data-growing-title`。

```html
<li data-growing-title="上一页" class="ant-pagination-disabled ant-pagination-prev">
  <a></a>
</li>
```

这时，采集到的 li 节点的内容就是"上一页"。

### 3. 设置采集位置信息（data-growing-idx）

除了内容以外，元素在列表里所在位置在某些场景下也是非常重要的信息，比如对于推荐广告位而言，我们是希望知道哪个位置的点击率最高。GrowingIO SDK 会自动识别列表元素，并附带上元素在列表里的位置。

LI 标签、TR 标签、DL 标签，会被自动识别为列表元素，列表内所有元素结点都会附带上位置信息。其他标签默认并不会带有位置信息，比如一些用 DIV 标签做的平铺容器。对于这种情况，可以使用 `data-growing-idx`。

```html
<div data-growing-idx="1">
  <div class="left-container">
    <img src="" alt="图片1"/>
  </div>
  <div class="right-container">
    <h3 class="title">
      文章一标题
    </h3>
  </div>
</div>
```

> **注意**：`data-growing-idx` 属性需要赋值，建议传不为 0 的纯数字。由于 index 必须是数字类型，Web JS SDK 在采集数据时，只会截取 `data-growing-idx` 中的数字部分（不包括单值为 0 时），自动忽略其他字符串，所以建议您传不为 0 的纯数字。

### 4. 设置数据采集黑名单（data-growing-ignore）

如果您希望过滤一些内容，可以在网站 DOM 结点上设置 `data-growing-ignore` 属性，这样这个容器里所有的元素的浏览量和点击量都不会被采集。

```html
<div data-growing-ignore='true'>
  <!-- 此容器内的所有元素都不会被采集 -->
</div>
```

### 5. 开启输入文本框内容采集（data-growing-track）

由于输入文本框可能涉及一些隐私信息，比如账号、密码等，GrowingIO 在采集数据的时候默认不采集输入文本框的数据。如果您希望采集某些文本框输入内容，比如搜索词，可以在 input 标签中设置 `data-growing-track` 属性，这样该文本框中的输入内容就会被采集到。

```html
<input type="text" data-growing-track placeholder="搜索关键词" />
```

> **注意**：如果 input 类型是 password，即使开启内容采集，也不会采集该文本框的输入内容。

## 手动测试

1. 添加 `127.0.0.1 sdk.test.com` 到 hosts 文件
2. 运行 `npm run test:manual` 启动测试服务器
3. 访问 `http://sdk.test.com:9002/xxx.html` 查看测试页面
4. 测试页面位于 `test/server/assets` 目录下


## 不可直接调用的方法
* `DOM addEventListener`, `DOM attachEvent`  replace with  `utils#bind`
* `DOM hasAttribute` replace with `utils#hasAttr`
* `Array indexOf` replace with `utils#indexOf`

## Utils 具体方法

### `#bind`

* **描述**
代替  `DOM addEventListener`  和  `DOM attachEvent`

> For IE 8 and earlier versions `document.attachEvent`

* **Arguments**
`elem`  {dom}  (必须) 需要绑定事件的 DOM， example: document
`type`  {string} (必须) 绑定事件的类型，example: click
`callback`  {function}  (必须) 回调函数
`useCapture`  {boolean}  (可选，默认 false)  回调执行时段
	true: 捕获时执行
	false: 冒泡时执行

* **Example**
```js
utils.addEventListener(document, 'click', callback, true);
```

---

### `#hasAttr`

* **描述**
代替  `hasAttribute`

> browser not support `dom[attrName]`

* **Arguments**
`tag`  {dom}  (必须)  需要查看元素属性的 DOM
`attrName`  {string}  (必须)  属性名称

* **Example**
```js
var dom = document.querySelector('a');
utils.hasAttr(dom, 'href');
```

---

### `#indexOf`

* **描述**
用于替换 `Array indexOf`

> < IE 9 or < firefox 1.5 手动遍历

* **Arguments**
`array`  {array}  (必须) 需要查找的目标数组
`value`  {any}  (必须)  需要查找的元素

* **Example**
```js
utils.indexOf([1,2,3], 1);
```

## 自定义数据上传

除上述的用户行为数据（无埋点数据）之外，GrowingIO 还提供了多种 API 接口，供您上传一些自定义的数据指标及维度。90% 以上的用户都会上传登录用户 ID，以便分析登录用户的数据情况。 <mcreference link="https://docs.growingio.com/v3/developer-manual/sdkintegrated/web-js-sdk/latest-jssdk" index="2">2</mcreference>

## API 文档

### 事件追踪

```javascript
// 追踪自定义事件
gio('track', 'eventName');
gio('track', 'eventName', {
  property1: 'value1',
  property2: 'value2'
});
```

### 用户属性

```javascript
// 设置登录用户变量
gio('people.set', 'name', '张三');
gio('people.set', {
  name: '张三',
  email: 'zhangsan@example.com',
  vip_level: 'gold'
});

// 设置访问用户变量
gio('visitor.set', 'key', 'value');
gio('visitor.set', {
  browser: 'Chrome',
  device: 'Desktop'
});

// 设置页面级变量
gio('page.set', 'page_type', 'product');
gio('page.set', {
  page_type: 'product',
  category: 'electronics'
});

// 设置转化变量
gio('evar.set', 'campaign', 'summer_sale');
gio('evar.set', {
  campaign: 'summer_sale',
  source: 'google'
});
```

### 用户身份管理

```javascript
// 设置登录用户ID
gio('setUserId', 'user123');

// 清除登录用户ID
gio('clearUserId');
```

## 域名支持

### 多级域名支持

对于长度为 2 的根域名（如 `example.com.cn`），SDK 支持以下几种格式的根域名：

* `.co.` - 例如: `example.co.jp`
* `.com.` - 例如: `example.com.cn`
* `.org.` - 例如: `example.org.hk`
* `.edu.` - 例如: `example.edu.uk`
* `.net.` - 例如: `example.net.cn`

**注意：** 正确配置域名对于会话管理和数据质量至关重要。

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
## 贡献

欢迎提交 Issue 和 Pull Request 来改进这个项目。

## 支持

如果您在使用过程中遇到问题，请：

1. 查看 [官方文档](https://docs.growingio.com/v3/developer-manual/sdkintegrated/web-js-sdk/)
2. 查看本项目的文档和示例
3. 搜索已有的 Issues
4. 创建新的 Issue 描述问题

## 更新日志

查看 [CHANGELOG.md](CHANGELOG.md) 了解版本更新信息。
