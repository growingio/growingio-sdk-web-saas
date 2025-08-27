hybrid = require './hybrid_mode_detector'
utils = require '../core/tools/utils'

class Sender
  constructor: (@user, @callback) ->
    @eventCounter = 0
    @nativeQueueReady = true
    # console.log("hybrid-log Sender init nativeQueueReady:true")
    @dataIframe = null
    @messageQueue = []

  connect: ->
    @callback? @user, @send

  pollEvents: ->
    # console.log("hybrid-log Before Sender.pollEvents nativeQueueReady:" +  @nativeQueueReady ? "true" : "false")
    # console.log JSON.stringify(@messageQueue, null, 2)

    if @messageQueue?.length
      # console.log("hybrid-log Sender.pollEvents MQ is full nativeQueueReady:" +  @nativeQueueReady ? "true" : "false")
      @sendWithIframe @messageQueue
      @messageQueue = []
    else
      @nativeQueueReady = true
      # console.log("hybrid-log Sender.pollEvents messageQueue empty nativeQueueReady:" +  @nativeQueueReady ? "true" : "false")

    # # console.log(@nativeQueueReady)

  send: (message, type) =>
   if utils.isArray(message)
     @_send(msg, type) for msg in message
   else
     @_send(msg, type)

  _send: (message, type) =>
    # message = message[0]
    message = message

    message.d = window.location.host
    if message.t is 'snap'
      message.e = message.e.reverse()
      for elem in message.e
        elem.nodeType = 'hybrid'
        elem.ex *= _vds_hybrid.scale
        elem.ey *= _vds_hybrid.scale
        elem.ew *= _vds_hybrid.scale
        elem.eh *= _vds_hybrid.scale
    message.v = message.tl if message.tl

    # console.log('hybrid send')
    # console.log JSON.stringify(message, null, 2)

    if hybrid.isAndroid
      # 圈选数据传输 snap
      if message.t is 'snap'
        window._vds_bridge.hoverNodes JSON.stringify message
      else if message.t is 'vst'
        # Android SDK 没有丢弃 vst, 这里 Hybrid JS SDK 特殊处理下, 不给 Android SDK 发送 vst 事件了
        # 详见 PI-912
        return
      else if message.t is 'cstm' and window._vds_bridge.saveCustomEvent
        # Android老版本使用的是'saveCustomEvent'方法进行'cstm'事件的处理, 此处为了兼容老版本需要进行判断
        window._vds_bridge.saveCustomEvent JSON.stringify message
      else
        window._vds_bridge.saveEvent JSON.stringify message
    else if hybrid.isiOS
      @sendQueue message

  sendQueue: (data) =>
    if hybrid.withUIWebView
      if @nativeQueueReady
        # console.log("hybrid-log Sender.sendQueue messageQueue sendData data nativeQueueReady:" +  @nativeQueueReady ? "true" : "false")
        @sendWithIframe [data]
      else
        # console.log("hybrid-log Sender.sendQueue messageQueue push data nativeQueueReady:" +  @nativeQueueReady ? "true" : "false")
        @messageQueue.push data
    else if hybrid.withWKWebView
      # running with WKWebView
      window.webkit.messageHandlers.GrowingIO_WKWebView.postMessage [data]

  sendWithIframe: (data) =>
    @nativeQueueReady = false
    # console.log("hybrid-log Sender.sendWithIframe  nativeQueueReady:" +  @nativeQueueReady ? "true" : "false")
    src = 'https://api-os.growingio.com/growinghybridsdk-' + (@eventCounter++) + '?' + encodeURIComponent JSON.stringify data
    unless @dataIframe
      @dataIframe = document.createElement 'iframe'
      @dataIframe.style.display = 'none'
      @dataIframe.style.position = 'fixed'
      @dataIframe.style.width = 0
      @dataIframe.style.height = 0
      @dataIframe.style.border = 'none'
      @dataIframe.src = src
      document.body.appendChild @dataIframe
    else
      @dataIframe.src = src

module.exports = Sender
