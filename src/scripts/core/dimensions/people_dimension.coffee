BaseDimension  = require './base_dimension'
utils = require '../tools/utils'

class People extends BaseDimension
  constructor: ()->
    super arguments...

  set: (props) =>
    return @launcher.pushToStack ['people.set', arguments...] unless @launcher.started
    if arguments.length > 1 and @utils.isString(arguments[0]) and arguments[0].trim().length isnt 0
      _props = {}
      _props[arguments[0].trim()] = arguments[1]
      props = _props
    else if !@utils.isObject(arguments[0]) or @utils.isEmptyObject(arguments[0])
      return

    # hybrid cs1 以原生为准
    unless @gruser.isHybrid
      unless @getId()
        @people_cache = props
        return

    delete @people_cache
    peopleMessage = @_buildPeopleMessage props
    @send [peopleMessage], 'ppl'

  _buildPeopleMessage: (props) =>
    msg =
      appId: window.vds.appId
      u: @gruser.vid()
      t: 'ppl'
      tm: +Date.now()
      ptm: @observer.pageLoaded
      p: @utils.path()
      cs1: @getId()

    vaildVar = utils.vaildVar(props)
    msg.var = vaildVar if vaildVar

    cs1 = @gruser.getCs1()
    msg.cs1 = cs1 if cs1
    msg.d = window.location.host || window.vds.accountId
    q = @utils.query()
    msg.q = q if q.length > 0
    msg

  ##### setId 一共 8 种场景
  # a -> a
  # a -> b
  # a -> null  ### 这个其实就是 clearUserId
  # a -> null -> b
  #   1. last_message.vst.sessionId != current sessionId
  #   2. last_message.vst.sessionId == current sessionId
  # a -> null -> a
  #   1. last_message.vst.sessionId != current sessionId
  #   2. last_message.vst.sessionId == current sessionId
  # 若还看不懂这段代码，不要BB问，请先看需求文档： https://docs.google.com/document/d/1Tp2CouONaFykp7asX5XppMFGbxIHPgOnHcrgwn9bIss/edit
  setId: (userId) =>
    # 如果还没有启动 launcher 就把命令压入命令栈
    return @launcher.pushToStack ['people.setId', arguments...] unless @launcher.started
    return unless userId
    return unless window.vds['accountId']
    return if @getId() is userId
    @set @people_cache if @people_cache

    #### 当cs1变化，处理三件事情
    # 1. 补发 page 和 vist #### 任何情况下都会发page 和 vist
    # 2. 更新 cs1          #### 任何情况下都会更新 cs1
    # 3. 看条件更新 session #### session 更新策略如下

    # 上一次发送的sid
    last_sent_sid = @gruser.lastSessionId
    current_sid = @gruser.sid()
    addPreProps = useNewTime = true

    last_sent_sid_with_cs1 = @gruser.last_sent_sid_with_cs1()
    last_sent_cs1 = @gruser.last_sent_cs1()
    # 通过抽象可知，上面的 8 种场景中，只有这两种情况会强制更新 current_sid
    # a -> b
    if @getId() and @getId() isnt userId
      # 无论如何这种情况都应该更新为新的 session
      current_sid = @gruser.guid()
      # 这个时候补发的 Page 不需要更新时间
      useNewTime = false
      # console.log('在 setId 了生成新的sid了: ' + current_sid)
    # a -> null -> b (last_message.vst.sessionId == current sessionId)
    if current_sid is last_sent_sid and last_sent_sid_with_cs1 is current_sid and @gruser.last_sent_cs1() isnt userId
      current_sid = @gruser.guid()
      # console.log('在 setId 了生成新的sid了: ' + current_sid)

    # null -> a
    # 这种情况需要 补发 page, 且不更新时间戳
    useNewTime = false unless @getId()

    @gruser.updateCS1(userId, current_sid)

    #session_id 不变,就不需要重发vst cs1:null -> a s不变
    sendSuccess = (last_sent_sid_with_cs1 && last_sent_sid_with_cs1 is current_sid ) || (!last_sent_sid_with_cs1 && !last_sent_cs1);
    @gruser.updateSessionId(current_sid, sendSuccess)

    # 补发 page 和 vist
    setTimeout ( =>
      @observer.pageService.sendPV { sendVisit: !sendSuccess, addPreProps, useNewTime }, @observer.sendPageCallback
      # 同时需要如果有pvar 也需要补发pvar
      @launcher.page.sendPvar()
    ), 10

  ###
  # 首先取内存
  # 其次取cookie
  ###
  getId: () =>
    @gruser.getCs1()

  clearId: () =>
    @gruser.clearCs1()

module.exports = People
