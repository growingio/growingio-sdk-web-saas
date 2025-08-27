utils = require '../tools/utils'
#支持深度广播 不校验origin
spreadDeepEvents = ['load-plugin', 'circle-mode', 'browse-mode']
sdkEvents = ['load-plugin', 'register-iframe', 'circle-mode', 'browse-mode', 'page-load', 'circle-load']

class MessagingObserver
  constructor: ->
    # origin = window.vds.origin
    # window.vds.origin = "http://growingio.dev:8181"
    @allowOrigin = window.vds.origin
    @bindEvents()

  bindEvents: ->
    utils.bind window, 'message', (e) =>
      data = e.data
      if data.ai isnt window.vds.accountId
        return
      mode = data.mode or data.circleMode
      return if !@isSdkEvent(mode)
      if data.fsna and data.fsna isnt 'sdk'
        return

      #transfer message up
      if data.sna is 'grcw-inner-iframe' and utils.isSpreadPostMessage()
        parent.postMessage(e.data,'*')
        return;
      else if data.mode in spreadDeepEvents
        utils.spreadToInnerIframes data
      #transfer message down
      else if data.tna isnt window.grSource.name and data.tna and data.tid and utils.isSpreadPostMessage()
        utils.spreadToInnerIframes data
        return;

      if data.mode in spreadDeepEvents || data.tna is window.grSource.name || e.origin is window.vds.origin || utils.indexOf(["www.growingio.com", "growingio.com"], e.origin.split("://")[1]) isnt -1
        window.vds.origin = e.origin if e.origin isnt window.vds.origin
        switch data.mode
          when "load-plugin"
            @loadPluginInner()
          when "circle-mode"
            @startCircle()
          when "browse-mode"
            @stopCircle()


  isSdkEvent: (mode) =>
    return mode in sdkEvents

  sendPageLoad: (pageAttrs = null) =>
    url = if window.vds?.pathCaseSensitive
      window.location.toString()
    else
      window.location.toString().toLowerCase()

    for key, value of vds
      if typeof value is 'function'
        vds[key] = utils.functionSerialization(value)

    loadEvent =
      circleMode: "page-load"
      url: url
      ai: window.vds.accountId
      ht: window.vds.hashtag
      sna: window.grSource.name
      sid: window.grSource.id
      tna: ''
      fsna: 'sdk'
      add_on_grSource: {
        grSource:window.grSource,
        vds:window.vds,
        add_on_origin:@allowOrigin
      }
    loadEvent.pa = pageAttrs if pageAttrs?.pg
    parent.postMessage(loadEvent, '*')

  registerInnerIframe: (pageAttrs = null) =>
    return if window.grSource.name is "grcw"

    regEvent =
      circleMode: "register-iframe"
      url: window.location.toString()
      ai: window.vds.accountId
      ht: window.vds.hashtag
      sna: window.grSource.name
      sid: window.grSource.id
      tna: ''
      fsna: 'sdk'

    regEvent.pa = pageAttrs if pageAttrs?.pg
    parent.postMessage(regEvent, '*')

  loadPluginInner: ->
    @pluginLoaded = false
    circleVersion = utils.getCirclePluginFileName(window._gr_support_circle_pop_out)

    for elem in document.getElementsByTagName('script')
      src = elem.getAttribute('src')
      if src? && src.indexOf("/#{circleVersion}.js") isnt -1
        @pluginLoaded = true
        break

  startCircle: ->
    circleVersion = utils.getCirclePluginFileName(window._gr_support_circle_pop_out)
    unless @pluginLoaded
      for elem in document.getElementsByTagName('script')
        src = elem.getAttribute('src')
        if src? && src.indexOf("/#{circleVersion}.js") isnt -1
          @pluginLoaded = true
          break
    if @pluginLoaded
      @publishCircle()

  stopCircle: ->
    CircleEvents?.publish('circle:stop')

  publishCircle: ->
    if CircleEvents?
      @registerInnerIframe()
      CircleEvents.publish('circle:start')
    else
      setTimeout ( => @publishCircle() ), 2000


module.exports = MessagingObserver
