ua = window.navigator?.userAgent?.toLowerCase() || ''

PLATFORM_MAP = {
  web: 'Web',
  minp: 'MinP',
  alip: 'alip',
  baidup: 'baidup',
  qq: 'qq',
  bytedance: 'bytedance',
  android: 'Android',
  ios: 'iOS'
}

getValueFromSearch = (search, key) ->
  return undefined if !search
  return undefined if search.indexOf(key) == -1
  params = search.split('&')
  for param in params
    kv = param.split('=')
    return kv[1] if kv[0] == key
  undefined

# 从search中读取platform值
fromUrlSearch = () ->
  try
    search = window.location.search
    search = search.slice(1) if search.charAt(0) == '?'
    platform = getValueFromSearch(search, 'gio_platform')
    return undefined if !platform
    return PLATFORM_MAP[platform.toLowerCase()]
  catch
    return undefined

isInWxClient = () ->
  return !!window.WeixinJSBridge or /micromessenger\/[0-9]/.test(ua)

isMinp = () ->
  if isInWxClient() and (window.__wxjs_environment == 'miniprogram' or /miniprogram/.test(ua))
    return true
  false

isAlip = () ->
  if ua.indexOf('aliapp') != -1 and /miniprogram/.test(ua)
    return true
  false

isQQ = () ->
  if /qq\/[0-9]/.test(ua) and /miniprogram/.test(ua)
    return true
  false

isByteDance = () ->
  return /toutiaomicroapp/.test(ua)

isBaidu = () ->
  return /swan\/[0-9]/.test(ua)

isInAndroidApp = () ->
  return !!window._vds_bridge or (!!window.GrowingWebViewJavascriptBridge and /android/.test(ua))

isInIosApp = () ->
  return !!window._vds_ios or (!!window.GrowingWebViewJavascriptBridge and /(ipad|iphone|ipod)/.test(ua))

module.exports = {
  detect: ->
    try
      searchPlatform = fromUrlSearch()
      if (searchPlatform)
        return searchPlatform
      if isMinp()
        return "MinP"
      if isAlip()
        return "alip"
      if isQQ()
        return "qq"
      if isByteDance()
        return "bytedance"
      if isBaidu()
        return "baidup"
      if isInAndroidApp()
        return 'Android'
      if isInIosApp()
        return 'iOS'
      "Web"
    catch
      return "Web"
}
