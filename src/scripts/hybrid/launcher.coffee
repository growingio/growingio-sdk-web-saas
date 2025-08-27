DomObserver = require('./observer/dom_observer')
Sender = require './sender'
hybrid = require './hybrid_mode_detector'
BaseLauncher = require('../core/base_launcher')
info = require('./info/dom_info')
TreeMirror = require('./vendor/tree-mirror')

class Launcher extends BaseLauncher
  constructor: () ->
    @user = info.user()
    super()
    @sender = new Sender @user, @callback
    @observer = new DomObserver(@sender, @user, @, TreeMirror)

  # web 和 hybrid 的 init 有不同的地方，需要分別實現
  afterInitialize: ->
    window.vds['hybridVersion'] = '2.1.5'

    return if window._vds_hybrid
    window._vds_hybrid =
      scale: hybrid.calcScale()

      track: => @system.track arguments...

      isMoving: false

      startTracing: (webviewType) ->
        # 在老版本native sdk中只有iOS才会调用此方法
        hybrid.enabled = true
        hybrid.isiOS = true
        hybrid.withUIWebView = webviewType is 'UIWebView'
        hybrid.withWKWebView = !hybrid.withUIWebView

      saveEvent: => @sender.send arguments...

      pollEvents: => @sender.pollEvents arguments...

      setNativeInfo: (info) -> _vds_hybrid.nativeInfo = info

      impressAllElements: =>
        @observer.trackPageView()
        if @observer.client?
           @observer.client.impressElement document.body

      snapshotAllElements: =>
        try
          @observer.client.snapshoting = true
          if @observer.client?
              @observer.client.impressElement document.body
          @observer.client.snapshoting = false
        catch e
          console && console.error e

    # console.log 'vds_hybrid start'

  defaultSamplingFunc: =>
    return

  beforeConnect: ->
    return true

module.exports = Launcher
