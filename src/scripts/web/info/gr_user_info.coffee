BaseGrUser = require('../../core/info/gr_user_info')

class GrUser extends BaseGrUser
  duration10year: 10 * 365 * 24 * 60 * 60 * 1000
  duration30min: 30 * 60 * 1000
  duration15min: 15 * 60 * 1000
  duration1min: 60 * 1000

  # # 测试用30秒
  # duration30min: 30 * 1000
  # # 测试用30秒
  # duration15min: 15 * 1000
  # # 测试用 15秒
  # duration1min: 15 * 1000

  cookieDomain: ->
    unless @grCookieDomains
      # ip和域名 需要区别对待
      try
        array = window.location.hostname.split(".")
        if 0 <= array[array.length-1] <= 255 || array.length == 1
          @grCookieDomains = [window.location.hostname]
        else
          @grCookieDomains = ['.' + array.slice(-2).join('.'), '.' + array.slice(-3).join('.')]
      catch
        @grCookieDomains = [window.location.hostname]
    @grCookieDomains

  vid: ->
    return @userId if @userId
    @userId = @cookie.getItem 'gr_user_id'
    if not @userId
      @userId = @guid()
      @cookie.setItem 'gr_user_id', @userId, @duration10year
    else
      # 3年有效期改成10年  因为没法获取有效期进行比较,所以只能重新设置
      @cookie.setItem 'gr_user_id', @userId, @duration10year
    @userId


  # 判断当前 Sid 是否有效（15分钟内，可以少读一次cookie）
  hasSid: ->
    now = +Date.now()
    return true if @sessionId && @lastUpdated && (now - @lastUpdated) < @duration15min
    [gsi,sendSuccess] = @currentSessionId()
    # 刷新页面或者打开新标签页的时候，lastSessionId=''，但是cookie里面有session id.
    gsi && (!@lastSessionId or gsi is @lastSessionId)

  sid: ->
    [@sessionId,sendSuccess] = @currentSessionId()

    # 如果 session id 没有变，且一分钟之内不用这么频繁刷新 cookie
    now = (+Date.now())
    return @sessionId if @sessionId && @lastUpdated && (now - @lastUpdated) < @duration1min

    # 如果没有 @sessionId 更新 session id 的值, 否则更新 session id 的过期时间
    # 如果没有 sessionId, 肯定是过期了，比如超过了30分钟, 因为session cookies 过期是30分钟
    if not @sessionId
      # 更新 session id 的值
      @sessionId = @guid()
      sendSuccess = false

    @updateSessionId @sessionId, sendSuccess
    @updateCS1(@getCs1(), @sessionId)

    @sessionId

  # visitor
  setVisitor: (properties) ->
    @visitorVar = properties

  # cs1
  getCs1: () ->
    @cookie.getItem "#{window.vds.accountId}_gr_cs1"

  # 上一个被绑定过cs1的session id
  last_sent_sid_with_cs1: () ->
    @cookie.getItem "#{window.vds.accountId}_gr_last_sent_sid_with_cs1"

  # 上一个有效的 cs1
  last_sent_cs1: () ->
    @cookie.getItem "#{window.vds.accountId}_gr_last_sent_cs1"

  updateCS1: (newCS1, sid = @sessionId) ->
    accountId = window.vds.accountId
    return unless newCS1
    @clearCs1()
    @cookie.setItem "#{accountId}_gr_last_sent_sid_with_cs1", sid, @duration30min
    @cookie.setItem "#{accountId}_gr_last_sent_cs1", newCS1, @duration10year
    @cookie.setItem "#{accountId}_gr_cs1", newCS1, @duration10year

  clearCs1: () ->
    accountId = window.vds.accountId
    @cookie.removeItem("#{accountId}_gr_cs1")

  # 当前sessionId/sendSuccess
  currentSessionId: (accountId = window.vds.accountId) ->
    sessionId = @cookie.getItem("#{accountId}_gr_session_id") || ''
    sendStatue = ''+@cookie.getItem("#{accountId}_gr_session_id_sent_vst")
    sendSuccess = sendStatue is sessionId

    # 兼容之前有问题的 sessionId_sendSuccess 格式
    if sessionId && sessionId.indexOf('_') >= 0
      [sessionId, sendSuccess] = sessionId.split('_')
      sendSuccess = sendSuccess is 'true'
      @updateSessionId sessionId, sendSuccess

    # 兼容之前有问题的 sessionId='null' 格式
    if sessionId && sessionId is 'null'
      sessionId=''
      sendSuccess=false

    [sessionId,sendSuccess]

  # 更新sessionId
  updateSessionId: (sid, sendSuccess, accountId) ->
    #sid 变化有vstr发vstr
    if @lastSessionId isnt sid && @visitorVar
      sendVisitor = true
    if !sid
      sid = @guid()

    # 间隔符: 除了-和_ 其他字符作为value存入cookie时 都会被urlencode成%XX
    accountId = window.vds.accountId unless accountId
    @lastUpdated = +Date.now()
    @lastSessionId = sid
    @cookie.setItem "#{accountId}_gr_session_id", sid, @duration30min

    # 移除当前cookie/存储中已有的动态key项(移除老旧版本的cookie key值，解决cookie超限)
    keys = @cookie.getKeys()
    for key in keys
	    if /.+_gr_session_id_.{36}/.test(key)
        @cookie.removeItem key

    @updateSessionIdSendStatus sendSuccess, sid, accountId

    window.gio('visitor.set', @visitorVar) if sendVisitor && @currentSessionId()[0]

  #更新sessionId发送成功与否
  updateSessionIdSendStatus: (sendSuccess, sessionId, accountId = window.vds.accountId) ->
    # 2023-03-02 为了解决cookie中生成过多#{accountId}_gr_session_id#{sessionId}的key导致cookie超限，修改为固定key，值为当前sessoinId
    if sendSuccess
      @cookie.setItem "#{accountId}_gr_session_id_sent_vst", sessionId, @duration30min
    else
      @cookie.removeItem "#{accountId}_gr_session_id_sent_vst"

  isSendNewVisit: ->
    result = false
    if !@hasSid()
      result = true
    else
      if !@getSidSendSuccess()
        result = true
    result


  getSidSendSuccess: (accountId = window.vds.accountId) ->
    [sid,sendSuccess] = @currentSessionId(accountId)
    sendSuccess is true

  setGioId: (grwng_uid) ->
    return unless grwng_uid
    @cookie.setItem "grwng_uid", grwng_uid, @duration10year

  resetUserId: () ->
    # 两个tab访问同一个页面。如果第一个清空内存之后，不刷新页面，直接click，需要把内存里面的u写回cookie，避免重新生成u. 另一个tab不管是刷新还是click，都是旧的u
    if @userId
      @cookie.setItem 'gr_user_id', @userId, @duration10year

module.exports = GrUser
