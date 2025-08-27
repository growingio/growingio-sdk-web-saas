gioWebView = window._vds_ios
if gioWebView
  wkWebView = window.webkit?.messageHandlers?.GrowingIO_WKWebView
  uiWebView = not wkWebView

isAndroid = if window._vds_bridge then true
isiOS = if gioWebView then true
enabled = window._vds_bridge or gioWebView

module.exports =
  isAndroid: isAndroid
  isiOS: gioWebView
  enabled: enabled
  withUIWebView: uiWebView
  withWKWebView: wkWebView
  calcScale: ->
    initScale = 1
    meta = document.querySelector 'meta[name="viewport"]'
    if meta and meta.content
      metaKvs = meta.content.split ','
      for metaKv in metaKvs
        contentKv = metaKv.split '='
        continue if contentKv.length isnt 2
        if contentKv[0].trim() is 'initial-scale'
          scale = parseFloat contentKv[1]
          if scale isnt NaN
            initScale = scale
            break
    # Android的Scale按如下公式计算较为准确
    if isAndroid
      initScale = window.screen.width * window.devicePixelRatio / window.innerWidth
      initScale = window.devicePixelRatio if initScale > window.devicePixelRatio

    # 当 webView 的宽度和 phone 的宽度不一致的时候，缩放比例会有问题
    if initScale == 1 and window._vds_hybrid_config.phoneWidth and window.innerWidth != window._vds_hybrid_config.phoneWidth
      initScale = window._vds_hybrid_config.phoneWidth / window.innerWidth

    initScale
