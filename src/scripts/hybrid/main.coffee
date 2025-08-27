require("../core/vendor/shim")
Launcher = require("./launcher")

if window.launcher
  console && console.log('already inserted script')
  return

window.launcher = launcher = new Launcher()

(
  parameters = []
  if window['gio'] and window['gio'].hybrid
    parameters = window['gio'].hybrid
  else
    parameters = parameters.concat  window['gio'].q if window['gio']?.q
    parameters = parameters.concat window['_vds'] if window['_vds']
  launcher?.apply param... for param in parameters

  gioGlobal = (args...) ->
    launcher.apply args...

  gioGlobal.platform='hybrid'

  gioGlobal.push = ->
    if arguments.length > 1 then launcher.apply(arguments...) else launcher.apply(arguments[0]...)

  window.gioGlobalArray = window.gioGlobalArray || []
  window.gioGlobalArray.push(gioGlobal)

  window['gio'] =  ->
    for g in window.gioGlobalArray
      if arguments[0] in ['init','send']
        if arguments[0] is 'init' and window.gioGlobalArray.length == 1
          # web js sdk 尚未集成完成， 缓存后续所有数据
          window['gio'].web = parameters
        g(arguments...) if g.platform is 'web'
      else
        g(arguments...)
    if window['gio'].web
      window['gio'].web.push(arguments)

  window['gio'].hybrid = undefined
  # 配置config
  gioGlobal.push ['enableHT', true] if window._vds_hybrid_config?.enableHT
  gioGlobal.push ['setImp', false] if window._vds_hybrid_config?.disableImp

  # Hybid SDK 需要注入后，就立即执行，accountID/appID均来自native赋值
  # window.gio()支持web和hybird并存时， send 和 init 这两个action需要特殊处理，web和hybird不能互相覆盖
  accountID = 'fakeAccountID'
  if window._vds_hybrid_native_info and window._vds_hybrid_native_info.ai
    accountID = window._vds_hybrid_native_info.ai
  appID = 'fakeAppID'
  if window._vds_hybrid_native_info and window._vds_hybrid_native_info.appid
    appID = window._vds_hybrid_native_info.appid

  gioGlobal('init', accountID, appID, {
    setTrackerScheme: 'http'
  })

  gioGlobal('send')
)
