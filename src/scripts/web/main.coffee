require("../core/vendor/shim")
utils = require('../core/tools/utils')
Launcher = require("./launcher")
launcher = new Launcher()

# 为避免圈选优化上线时候的顺序问题，该标志表面圈选已经支持了圈选pop移除iframe
window._gr_support_circle_pop_out = true;

# web js sdk 设置为 disable 则不执行 web js sdk相关代码
if window._disable_js_vds
  return
else if typeof(window.webViewRequestSend) is "boolean"
  # 需求:
  # https://growingio.atlassian.net/wiki/spaces/SDK/pages/45842901/GrowingIO+Native+SDK+Tagging+Mechanism+on+Hybrid+mApps
  # 当用户设置了 webViewRequestSend
  # 且 webViewRequestSend 的值为 false
  # 且 Hybrid JS SDK 已经加载 (通过_vds_ios/_vds_bridge判断)
  # 则不进行 Web JS SDK 的采集
  if not window.webViewRequestSend
    if window._vds_ios or window._vds_bridge
      return

# 如果目标网页是 file 协议、localhost 或者 127.0.0.1 则不开启
# Hybrid SDK 不用判断
# window._gr_ignore_local_rule为true不用判断
if !window._vds_hybrid and !window._gr_ignore_local_rule and utils.indexOf(['', 'localhost', '127.0.0.1'], window.location.hostname) isnt -1
  return

(
  #grSdkInstalled标记用于容错用户不慎重复加载sdk的js文件
  if window.grSdkInstalled?
    utils.printWarning('重复加载GrowingIO SDK')
    return
  window.grSdkInstalled = true

  parameters = []
  if window['gio'] and window['gio'].web
    parameters = parameters.concat window['gio'].web
  else
    parameters = parameters.concat  window['gio'].q if window['gio']?.q
    parameters = parameters.concat window['_vds'] if window['_vds']
  launcher?.apply param... for param in parameters

  gioGlobal = (args...) ->
    launcher.apply args...

  gioGlobal.push = ->
    if arguments.length > 1 then launcher.apply(arguments...) else launcher.apply(arguments[0]...)

  gioGlobal.track = ->
    launcher['system'].track arguments...

  gioGlobal.platform='web'

  window.gioGlobalArray = window.gioGlobalArray || []
  window.gioGlobalArray.push(gioGlobal)

  window['gio'] =  ->
    if (window._vds_bridge or window._vds_ios) and window.gioGlobalArray.length == 1 and window['gio'] and window['gio'].hybrid
      window['gio'].hybrid.push(arguments)
    for g in window.gioGlobalArray
      if arguments[0] in ['init','send']
        g(arguments...) if g.platform is 'web'
      else
        g(arguments...)

  if (window._vds_bridge or window._vds_ios) and window.gioGlobalArray.length == 1
    window['gio'].hybrid = parameters

  window['gio'].web = undefined
  window._vds =
    push: ->
      g.push arguments...  for g in window.gioGlobalArray
    track: ->
      g.track arguments...  for g in window.gioGlobalArray
)
