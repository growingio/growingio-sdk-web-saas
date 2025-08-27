utils =  require '../core/tools/utils'
App = require '../core/dimensions/app_dimension'
Page = require '../core/dimensions/page_dimension'
Evar = require '../core/dimensions/evar_dimension'
People = require '../core/dimensions/people_dimension'
System = require '../core/dimensions/system_dimension'
Visitor = require '../core/dimensions/visitor_dimension'

class BaseLauncher

  # 请保持version7个字母小写且版本号用双引号括起来。
  version: "2.3.7"
  # 2.2.8(含)至2.3.0(含)之间的版本为废弃版本，path取值混乱导致saas整体出严重问题

  circleHost: (if 'https:' == document.location.protocol then 'https://' else 'http://') + 'your-domain.com'
  ###
  # Endpoint of Websocket
  ###
  endpoint: '/events'

  typeListAccepted = ['page', 'vst', 'clck', 'imp', 'chng', 'sbmt', 'cstm', 'pvar', 'evar', 'ppl', 'reengage', 'vstr']

  defaultOptions: {
    imp: false,
    manualImp: false,
    hashtag: false,
    touch: false,
    bot: true,
    ignoreClck: false,
    # !deprecated since 2.2.7, use enableDataCollect instead.
    dataCollect: undefined,
    enableDataCollect: undefined,
    textEncryptFunc: undefined,
    pathCaseSensitive: true,
    scheme: 'https://',
    host: 'api.your-domain.com',
    # 控制有用户行为时只发60S内的imp上行
    impCtrlDua: 60000,
    circleIframe: true,
    impAttrSeparator: ',',
    dynamicPlatform: false
  }

  constructor: () ->
    # window.grcs = {}
    @options = utils.assignObj({}, @defaultOptions)
    @started = false
    @_setup()
    @identityWindow()
    @initialCSFields()
    @initialPSFields()
    #用于贮存start之前调用的page.set等方法
    @commond_stack = []

  _setup: () ->
    @app = {}
    @people = {}
    @page = {}
    @evar = {}
    @visitor = {}
    @system = {}

  pushToStack: () ->
    @commond_stack.push arguments...

  # ###
  # # system config
  # ###
  setTrackerScheme: (scheme) ->
    if scheme and utils.isString(scheme) and scheme.toLocaleLowerCase() in ['http','https']
      @options.scheme = scheme + '://'

  setZone: (zone) ->
    @options.zone = zone if zone && typeof zone == 'string' && zone.trim().length > 0

  setTrackerHost: (host) ->
    @options.host = host if host

  setAccountId: (accountId) ->
    @options['accountId'] = accountId

  setImp: (includeImp) ->
    @options['imp'] = includeImp

  setSampling: (ratio = 4, func = @defaultSamplingFunc) ->
    @options['sampling'] = true
    @options['sampling_ratio'] = ratio
    @options['sampling_func'] = func

  setImpCtrlDua: (impCtrlDua) ->
    @options['impCtrlDua'] = impCtrlDua if (typeof impCtrlDua) is 'number'

  pathCaseSensitive: (caseSensitive) ->
    @options['pathCaseSensitive'] = !!caseSensitive

  trackBot: (bot) ->
    @options['bot'] = bot

  setTextEncryptFunc: (func) ->
    @options['textEncryptFunc'] = func

  enableHT: (ht) ->
    @options['hashtag'] = ht

  enableTouch: (touch) ->
    @options['touch'] = touch

  setIgnoreClck: (sIC) ->
    @options['ignoreClck'] = sIC

  dataCollect: (collect) ->
    @options['dataCollect'] = collect

  enableDataCollect: (collect) ->
    @prevVal = @options['enableDataCollect']
    @options['enableDataCollect'] = collect
    window.vds.enableDataCollect = collect
    if collect is true and @prevVal is false
      pageService = @observer.pageService
      @messages = []
      @messages.push(pageService._buildVisitMessage())
      @messages.push(pageService._buildPageMessage())
      @sender.send @messages, 'pv'

  setManualImp: (manualImp) ->
    @options['manualImp'] = manualImp

  setCircleIframe: (config) ->
    @options['circleIframe'] = config

  setImpAttrSeparator: (value) ->
    if (value == '' || value == ':')
      console.warn "无效的impAttrSeparator配置【#{value}】，将使用默认值【,】"
      value = ','
    @options['impAttrSeparator'] = value

  setDynamicPlatform: (value) ->
    @options['dynamicPlatform'] = true if value is true

  defaultSamplingFunc: =>
    throw new Error "this a inteface function"

  #### 这是一个老接口，之所以保留的目的
  # 1. 兼容老接口
  # 2. 处理逻辑得和新接口 setUserId 保持一致
  # _vds.push(['setCS1', 'cs1_name', 'cs1_value'])
  # gio('setCS1', 'cs_1')
  setCS1: (key, value) ->
    return if !key || !value
    @setUserId("#{key}:#{value}")

  # 新打点支持的接口
  # _vds.push(['setUserId', 'user_id', 'user_id_value'])
  # gio('setUserId', 'user_id_value')
  setUserId: (userId) ->
    return if !userId || userId.length > 1000
    @people.setId "#{userId}" if @people

  # 新打点支持的接口
  clearUserId: () ->
    @people.clearId() if @people

  initialCSFields: (value) ->
    for i in [20..2]
      @["setCS#{i}"] = ((i)=> (key, value) =>
        @app.set {"#{key}" : value}
        )(i)

  initialPSFields: () ->
    for i in [20..1]
      @["setPS#{i}"] = ((i)=> (value) =>
        @page.setPS "PS#{i}", value
        )(i)

  setPageGroup: (pg) ->
    @page.setName pg

  track: (props) ->
    gruser = @observer.gruser
    pageService = @observer.pageService
    sendPageCallback = @observer.sendPageCallback
    pageService.sendPV {sendVisit: true, addPreProps: true, useNewTime: true}, sendPageCallback if !gruser.hasSid()
    @system.track arguments...

  setAppId: (pid) ->
    @options['appId'] = pid if pid

  getVisitUserId: () ->
    @user.vid()

  addRealTimeMessageCallBack: (list, callback) =>
    if utils.isFunction(list)
      callback = list
      list = typeListAccepted
    @sender.addRealTimeMessageCallBack(list, callback)

  ###
  #目前仅支持setImp trackBot
  ###
  config: (confs) ->
    # 将init方法中传过来config信息初始化到options中去
    configs = {
      'imp': 'setImp',
      'hashtag': 'enableHT',
      'touch': 'enableTouch',
      'bot': 'trackBot',
      'dataCollect': 'dataCollect',
      'enableDataCollect': 'enableDataCollect',
      'pathCaseSensitive': 'pathCaseSensitive',
      'scheme': 'setTrackerScheme',
      'host': 'setTrackerHost',
      'sampling': 'setSampling',
      'zone': 'setZone',
      'origin': 'setOrigin',
      'impCtrlDua': 'setImpCtrlDua',
      'textEncryptFunc': 'setTextEncryptFunc',
      'ignoreClck': 'setIgnoreClck',
      'manualImp': 'setManualImp',
      'circleIframe': 'setCircleIframe',
      'impAttrSeparator': 'setImpAttrSeparator',
      'dynamicPlatform': 'setDynamicPlatform'
    }
    for key, value of confs
      if key of configs
        key = configs[key]
      if typeof value is 'object'
        @apply key, value...
      else
        @apply key, value
    window.vds[key] = @options[key] for key of @options

  trackPV: (props, callback) ->
    @observer?.pageService.replaceProps props if props
    @observer?.pageService.sendPV null, callback

  sendPage: () ->
    # 手动发送page事件, 不发vst, 加上上一个页面的信息, 使用新时间
    options = { sendVisit: false, addPreProps: true, useNewTime: true }
    @observer?.pageService.sendPV options, @observer?.sendPageCallback

  init: (accountId, appId, confs) ->
    #校验 accountid appId options
    if accountId and utils.isString(accountId) and accountId.trim().length isnt 0
      @setAccountId accountId if utils.isString accountId
      if utils.isString(appId) and appId.trim() isnt null
        @setAppId appId
      else if utils.isObject appId
        confs = appId

      window.vds = { origin: @circleHost, version: @version }

      @config(confs)

      @[tDim] = @initDimensions tDim for tDim in ['app', 'people', 'page', 'evar', 'visitor', 'system']

      @afterInitialize()

      @ready = true

  # web和hybrid的init 有不同的地方，需要分別實現
  afterInitialize: ->
    throw new Error "this a inteface function"

  apply: (name, args...) ->
    return unless utils.isString name
    try
      if name.indexOf('.') is -1
        if @[name]?
          @[name] args...
      else
        func = name.split('.')
        obj = @[func[0]]
        if obj && obj[func[1]]?
          obj[func[1]] args...
    catch e
      console && console.error(e)

  ###
  # 以下接口不确定是否有客户在用
  ###
  setOrigin: (origin) ->
    if origin
      @options['origin'] = origin

  set: (key, value) ->
    @options[key] = value

  setGioIdByTouch: =>
    if (!@user?.cookie.getItem("grwng_uid") && @options.scheme && @options.host)
      utils.sendRequest(@options.scheme + @options.host + "/touch",@setGioIdByTouchSuccessCallback)

  setGioIdByTouchSuccessCallback: (req) =>
    if req.status is 200 && req.response?
      response = JSON.parse(req.response)
      @user.setGioId(response.grwng_uid) if response.grwng_uid
      #重新发送一个vst cookie带上grwng_uid
      @observer?.pageService.sendPV { gioId: true, useNewTime:false }

  ###
  #start connect
  # no configure
  ###
  send: () ->
    return if @started
    try
      if @ready
        @connect()
    catch e
      console && console.error e.message
    finally
      @started = true
      @apply cmd... for cmd in @commond_stack


  initSystemConfig: (configs) ->
    @apply config... for config in configs

  ###
  #用于配合iframe圈选，sdk表示window 传递消息时会mark到消息体中
  ###
  identityWindow: () ->
    utils.identityWindow()

  beforeConnect: () ->
    throw new Error "this a inteface function"

  connect: () ->
    ua = window.navigator.userAgent.toLowerCase()
    if ua.match(/(bot|crawler|spider|scrapy|jiankongbao|slurp|transcoder|networkbench|oneapm)/i)
      if @options['bot']
        window.vds.imp = false
        @options.isBot = true
      else
        return

    @beforeConnect()

    # @setGioIdByTouch()

    @sender.connect({
      isBot: !!@options.isBot
    })

  callback: () =>
    @observer.observe()


  initDimensions: (name) ->
    switch name
      when 'people'
        return new People @, @observer, @sender, @user
      when 'visitor'
        return new Visitor @, @observer, @sender, @user
      when 'app'
        return new App @, @observer, @sender, @user
      when 'page'
        return new Page @, @observer, @sender, @user
      when 'evar'
        return new Evar @, @observer, @sender, @user
      when 'system'
        return new System @, @observer, @sender, @user
    dim


module.exports = BaseLauncher
