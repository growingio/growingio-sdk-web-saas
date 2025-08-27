lzstring = require 'lzstring'
utils = require '../core/tools/utils'
beacon = require './beacon.js'

ie = utils.detectIE() || NaN

raw = navigator.userAgent.match(/Chrom(e|ium)\/([0-9]+)\./)
chromeVersion = if raw then parseInt(raw[2], 10) else false
isBot = false
if chromeVersion && chromeVersion < 22
  GrXhrSendArrayBufferView = false
else
  GrXhrSendArrayBufferView = true
  ua = navigator.userAgent
  if !('ArrayBufferView' of window)
    if ua.indexOf('Android') isnt -1
      GrXhrSendArrayBufferView = false
    else if ua.indexOf('CPU OS ') isnt -1
      if ua.indexOf('CPU OS 6_') isnt -1
        GrXhrSendArrayBufferView = false
      else if ua.indexOf('CPU OS 5_') isnt -1
        GrXhrSendArrayBufferView = false
      else if ua.indexOf('CPU OS 4_') isnt -1
        GrXhrSendArrayBufferView = false
      else if ua.indexOf('CPU OS 3_') isnt -1
        GrXhrSendArrayBufferView = false
    else if ua.indexOf('CPU iPhone OS ') isnt -1
      if ua.indexOf('iPhone OS 6_') isnt -1
        GrXhrSendArrayBufferView = false
      else if ua.indexOf('iPhone OS 5_') isnt -1
        GrXhrSendArrayBufferView = false
      else if ua.indexOf('iPhone OS 4_') isnt -1
        GrXhrSendArrayBufferView = false
    else if ua.indexOf('Intel Mac OS X') isnt -1
      if ua.indexOf('Mac OS X 10_6') isnt -1
        GrXhrSendArrayBufferView = false
      else if ua.indexOf('Mac OS X 10_7') isnt -1
        GrXhrSendArrayBufferView = false

class Sender

  pendingXDR = []
  pendingAjax = []

  sendVisitTimeout : 0


  constructor: (@user, @callback) ->
    @listeners = []
    @typeListAccepted = ['page', 'vst', 'clck', 'imp', 'chng', 'sbmt', 'cstm', 'pvar', 'evar', 'ppl', 'reengage', 'vstr']
    @typeListReceivedValid = []
    @setRealTimeMessageCallBack = null
    # 请求队列
    @requestQueue = []
    # 预检状态（'' || 'checking' || 'seccuss' || 'fail' || 'ignore'）
    @precheckStatus = ''
    @options = undefined

  setUrlMap: (options) ->
    @options = options
    @urlMap = @getUrlMap options

  getUrlMap: (options)->
    if options.zone && @options.host is 'api.your-domain.com'
      prefixUrl = options.scheme + "api-#{options.zone}.your-domain.com"
    else
      prefixUrl = options.scheme + @options.host
    prefix = prefixUrl + "/v2/" + options['accountId'] + "/web"
    {
      pv: prefix + "/pv"
      action: prefix + "/action"
      cstm: prefixUrl + "/custom/" + options['accountId'] + "/web/cstm"
      pvar: prefixUrl + "/custom/" + options['accountId'] + "/web/cstm"
      ppl: prefixUrl + "/custom/" + options['accountId'] + "/web/cstm"
      evar: prefixUrl + "/custom/" + options['accountId'] + "/web/cstm"
    }

  connect: (options) ->
    {isBot : isBot} = options
    @callback? @user, @send


  send: (message, type = 'action') =>
    collect = true
    nd = typeof window.vds.enableDataCollect == 'boolean'
    od = typeof window.vds.dataCollect == 'boolean'
    if nd
      collect = window.vds.enableDataCollect
    else if od
      # dataCollect取值是反的
      collect = !window.vds.dataCollect
    return if !collect || window.grBlind

    if typeof(window.webViewRequestSend) is "boolean"
      if not window.webViewRequestSend
        if window._vds_ios or window._vds_bridge
          return
    # 2024-4-22 流量处境问题，先进行预检
    # https://alidocs.dingtalk.com/i/nodes/ZgpG2NdyVXrbMgMjhM9zkwEz8MwvDqPk?cid=49937535263&corpId=dingd6a787f9efb87cd135c2f4657eb6378f&doc_type=wiki_doc&iframeQuery=utm_medium%3Dim_card%26utm_source%3Dim&utm_medium=im_card&utm_scene=team_space&utm_source=im# 「Web 出境流量技术方案」
      # 如果没有预检直接进行预检
    if @precheckStatus is ''
      @precheckStatus = 'checking'
      @requestQueue.push({ message, type })
      @requestPrecheck()
    # 预检中则推入请求队列
    else if @precheckStatus is 'checking'
      @requestQueue.push({ message, type })
    # 预检失败修改host再发数
    else if @precheckStatus is 'fail'
      @options.host = 'api-backup.your-domain.com'
      @urlMap = @getUrlMap(@options)
      @initialRequest(message, type)
      # 预检成功或者忽略预检时直接继续后面的发数流程
    else
      @initialRequest(message, type)


  requestPrecheck: () ->
    # 这里先用上报地址，后面改成上线的预检地址
    url = @options.scheme + 'api.your-domain.com' + "/v2/" + @options['accountId'] + "/web/pv"

    req = new XMLHttpRequest();
    req.open("GET", url, true)
    req.onreadystatechange = =>
      if req.readyState is 4
        if req.status >= 200 && req.status < 400
          # 预检成功开始发数
          @precheckStatus = 'success'
          for rq in @requestQueue
            @initialRequest(rq.message, rq.type)
        else if req.status is 403
          # 预检不通过修改上报地址继续上报事件
          @precheckStatus = 'fail'
          @options.host = 'api-backup.your-domain.com'
          @urlMap = @getUrlMap(@options)
          for rq in @requestQueue
            @initialRequest(rq.message, rq.type)
        else
          # 预检失败重置状态等下一次触发
          @precheckStatus = ''
        @requestQueue = [];
    req.send()

  initialRequest: (message, type) ->
    try
      # 发送vst的时候，需要判断服务器是否成功接收。下次发送PV的时候，如果成功只发page，如果失败，发送page+vst
      # 直接从message里面读取sid, 相比@user.sid()获取sid可以减少一次io读取cookie的操作
      sid = if type is "pv" && message.length is 2 then message[0].s else ""

      if Uint8Array? && !isBot
        data = lzstring.compressToUint8Array(JSON.stringify(message))
      else if window.XMLHttpRequest && ie isnt 7 && !isBot
        data = lzstring.compressToUTF16(JSON.stringify(message))
      else
        data = lzstring.compressToEncodedURIComponent(JSON.stringify(message))
      @sendRemote(data, type, sid)

      if @typeListReceivedValid.length >= 0 and @setRealTimeMessageCallBack
        for msg in message
          if msg.t in @typeListReceivedValid
            @setRealTimeMessageCallBack msg

      if @listeners.length > 0
        setTimeout ( =>
          @dispatchEvents(message)
        ), 500
    catch error
      console && console.warn(error)

  addRealTimeMessageCallBack: (typeListReceived, callback) =>
    try
      if Array.isArray typeListReceived
        for item in typeListReceived
          @typeListReceivedValid.push item if item in @typeListAccepted
      else if typeListReceived.toString() in @typeListAccepted
        @typeListReceivedValid.push typeListReceived.toString()
      else
        throw Error "The second parameter requires an array."

      if typeof callback isnt 'function'
        throw Error "The third parameter requires an function."
      else
        @setRealTimeMessageCallBack = callback
    catch error
      console && console.warn(error)

  sendRemote: (data, type, sid) ->
    if !@urlMap
      @urlMap = @getUrlMap window.vds
    url = @urlMap[type]
    window.grWaitTime = +Date.now() + 300

    if beacon.support()
      res = beacon.send(url, data)
      if res
        @user.updateSessionIdSendStatus true, sid if sid && sid isnt ""
        return

    @sendVisitTimeout += 300 if sid isnt ""
    if window.XMLHttpRequest && ie isnt 7 && !isBot
      req = new XMLHttpRequest()
      if "withCredentials" of req
        req.open("POST", url + "?stm=" + (+Date.now()), true)
        req.withCredentials = true
        # req.timeout使用的是默认值0 所以不考虑ontimeout
        req.onreadystatechange = =>
          if req.readyState is 4
            @sendVisitTimeout -= 300 if sid isnt ""
            @removeAjax(req)
            window.grWaitTime = +Date.now() + 10
            # sid更新后，默认发送状态为false，所以每次都需要发送vst。第一次发送成功后，通过cookie修改sid状态为true。以后就不用在发送vst了。直到seesion过期.
            if sid && sid isnt "" && req.status is 200
              # TODO 只有sendSuccess第一次发生发生变化时 才更新
              @user.updateSessionIdSendStatus(true,sid)
          # TODO: error retrying
          # console.log(req.responseText)
        if ArrayBuffer?
          if GrXhrSendArrayBufferView
            req.send(data)
          else
            req.send(data.buffer)
        else
          req.send(data)
        pendingAjax.push(req)
      else if typeof(XDomainRequest) isnt "undefined"
        # IE 7, 8, 9 and beta versions of 10
        req = new XDomainRequest()
        if 'http:' is document.location.protocol
          # can't make request to https scheme from http page
          url = url.replace("https://", "http://")
        req.open("POST", url + "?stm=" + (+Date.now()))
        # must define all kinds of callbacks
        req.onload = =>
          @removeXDR(req,sid)
          if sid && sid isnt ""
            @user.updateSessionIdSendStatus(true,sid)
        req.onerror = (e) =>
          @removeXDR(req,sid)
        req.onprogress = -> {}
        req.ontimeout = -> {}
        req.send(data)
        # add myself to a queue so that it's referred and the request will not be destroyed by GC
        pendingXDR.push(req)
    else # if ActiveXObject?
      # IE 6 and earlier
      if 'http:' is document.location.protocol
        url = url.replace("https://", "http://")
      src = url + "?data=" + data + "&stm=" + (+Date.now())
      if src.length <= 2036
        @imgSend(src,sid)
    # 拿发送数据API
    window.trackHostUrl = url;

  removeAjax: (req) ->
    idx = pendingAjax.indexOf(req)
    pendingAjax.splice(idx, 1) if idx isnt -1

  removeXDR: (req,sid) ->
    idx = utils.indexOf(pendingXDR, req)
    pendingXDR.splice(idx, 1) if idx isnt -1
    window.grWaitTime = +Date.now() + 10
    @sendVisitTimeout -= 300 if sid isnt ""

  imgSend: (src,sid) ->
    img = document.createElement("img")
    img.width = 1
    img.height = 1
    img.onload = =>
      @imgSendClear(img,sid)
      if sid && sid isnt ""
        @user.updateSessionIdSendStatus(true,sid)
    img.onerror = img.onabort = =>
      @imgSendClear(img,sid)
    img.src = src
    pendingXDR.push(img)

  imgSendClear:(img,sid) =>
    img.onload = null
    img.onerror = null
    img.onabort = null
    @removeXDR(img,sid)

  dispatchEvents: (events) =>
    i = 0
    while(i < events.length)
      @dispathMessage2Listener events[i]
      i++

  dispathMessage2Listener: (message) =>
    i = 0
    while i < @listeners.length
      @listeners[i] message
      i = i + 1

  setListener: (listener) =>
    @listeners.push(listener)

module.exports = Sender
