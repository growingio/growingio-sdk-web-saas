utils =  require './tools/utils'
platform = require './tools/platform'

class PageService
  constructor: (@sender, @gruser, @launcher) ->
    @properties = {}
    @preProperties = {}
    @defaultOptions = sendVisit: true, addPreProps: false, useNewTime: true, gioId: false

  ###
  # props: send with page
  ###
  replaceProps: (props) ->
    @properties = props if props

  reduceProps: (props) ->
    @properties[key] = props[key] for key of props if props

  ###
  # 发送page 和 visit
  # addPreProps: 加上上一个page的属性
  # useNewTime: 用新时间
  # sendVisit: 是否发送visit
  # gioId: 是否touch请求之后的补发v cookie带上grwng_uid
  ###
  sendPV: (part_options, callback= ()->{}) ->
    # 如果上一次发送vst的ajax还没有返回更新cookie状态，先不忙生成这一次的vst，否则会造成vst多发
    if @sender.sendVisitTimeout? && @sender.sendVisitTimeout > 0
      setTimeout ( => @sendPV(part_options, callback)),@sender.sendVisitTimeout
      return
    @messages = []
    # 注意 这里是等于 不是 clone 所以第一次改了defaultOptions 以后每次都生效(比如addPreProps)
    @options = @defaultOptions

    @options[key] = part_options[key] for key of part_options if part_options

    if @options.addPreProps || @options.gioId
      @properties[key]?= @preProperties[key] for key of @preProperties

    # touch请求之后的补发v 必须发
    if @options.gioId || (@options.sendVisit &&  @gruser.isSendNewVisit())
      @messages.push(@_buildVisitMessage())

    if @options.useNewTime
      @pageLoaded = +Date.now()

    @pageLoaded?= +Date.now()

    @messages.push(@_buildPageMessage()) unless @options.gioId
    @sender.send @messages, 'pv'
    @preProperties = @properties
    @properties = {}
    @options.gioId = false if @options.gioId  #touch补v只有一次 因为@options=@defaultOptions 所以要手动修改
    callback @

  ###
  #set pg
  #只发送page 且带上设置的pg
  #需要确定是否用以前的属性（应该是）
  ###
  setPageGroup: (name, callback) ->
    return if !name
    @reduceProps { 'pg': name }
    if @pageLoaded && (+Date.now() - @pageLoaded) < 4000 and @launcher.started
      setTimeout ( =>
        @sendPV { sendVisit: false, addPreProps: true, useNewTime: false }, callback
      ), 10

  ###
  #补发page 带上visit
  #加上新属性
  ###
  setDeferSendWithPage: (props, defer_condition, callback) ->
    return if !defer_condition and !props
    @reduceProps props
    if defer_condition(@)
      @sendPV {addPreProps: true, useNewTime: false}, callback

  _buildPageMessage: () ->
    tl = '';
    if typeof document.title is 'string'
      tl = document.title.slice(0, 255)
    msg =
      u: @gruser.vid()
      s: @gruser.sid()
      tl: tl
      t: "page"
      tm: @pageLoaded
      pt: window.location.protocol.substring(0, window.location.protocol.length - 1)
      d: window.location.host || window.vds.accountId
      p: utils.path()
      rf: utils.getDocumentReferrer()
    msg.q = utils.query() if utils.query().length > 0
    cs1 = @gruser.getCs1()
    msg.cs1 = cs1 if cs1
    msg.appId = window.vds.appId if window.gio
    msg[key] = @properties[key] for key of @properties if @properties
    msg

  _getPlatform: () ->
    b = 'Web'
    if @launcher.options['dynamicPlatform']
      b = platform.detect()
    b

  _buildVisitMessage: () ->
    msg =
      ai: window.vds.accountId
      av: window.vds.version
      b: @_getPlatform()
      u: @gruser.vid()
      s: @gruser.sid()
      t: "vst"
      tm: +Date.now()
      pt: window.location.protocol.substring(0, window.location.protocol.length - 1)
      sh: window.screen.height
      sw: window.screen.width
      d: window.location.host || window.vds.accountId
      p: utils.path()
      rf: utils.getDocumentReferrer()
      l: (navigator.language || navigator.browserLanguage)?.toLowerCase()
    msg.q = utils.query() if utils.query().length > 0
    cs1 = @gruser.getCs1()
    msg.cs1 = cs1 if cs1
    msg.appId = window.vds.appId if window.gio
    msg

  # PI-4641 同域名集成相同sdk的两个页面同时打开，1个页面更新cs1，session变化；另一个页面不刷新点击,只发click 不发p
  sendPVOnSidChanged: (sendPageCallback) ->
    [sessionId,sendSuccess] =  @gruser.currentSessionId()
    if @gruser.lastSessionId isnt sessionId
      unless sessionId
        sessionId=@gruser.guid()
        @gruser.resetUserId()
      @gruser.updateSessionId(sessionId, false) # sessionId变化，必须补v
      @sendPV {sendVisit: true, useNewTime: true}, sendPageCallback


module.exports = PageService
