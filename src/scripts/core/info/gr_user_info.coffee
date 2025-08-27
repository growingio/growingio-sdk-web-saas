cookie = require('../vendor/cookie')
guid   = require('../tools/guid')
utils  = require('../tools/utils')

class GrUser
  constructor: ->
    @userId = null         #浏览器多tab共享同一个，通过guid()生成,然后存到cookie key=gr_user_id 有效期10年
    @sessionId = ''        #第一次从cookie读取 key=#{accountId}_gr_session_id 有效期30分钟  (因为读写cookie之后，typeof null会从object变成string，为了减少判断的复杂性，相关都统一改成string)
    @lastSessionId = ''    #浏览器多tab访问同一个页面时，sessionId共享。有可能其他tab的操作更新了cookie里面的sessionId,所以每个tab需要通过自己的lastSessionId进行比较
    @cookie = cookie
    @guid = guid
    @utils = utils
    @visitorVar = null
    @cookieDomain()

  isHybrid: false

  cookieDomain: ->
    throw new Error "this a inteface function"

  vid: ->
    throw new Error "this a inteface function"

  hasSid: ->
    throw new Error "this a inteface function"

  sid: ->
    throw new Error "this a inteface function"

  getCs1: () ->
    throw new Error "this a inteface function"

  setVisitor: (properties) ->
    throw new Error "this a inteface function"

  updateCS1: (newCS1, sid = @sessionId) ->
    throw new Error "this a inteface function"

  clearCs1: () ->
    throw new Error "this a inteface function"

  updateSessionId: (sid, accountId) ->
    throw new Error "this a inteface function"

  updateSessionIdSendStatus: (sendSuccess, sessionId) ->
    throw new Error "this a inteface function"

  isSendNewVisit: ->
    throw new Error "this a inteface function"

module.exports = GrUser
