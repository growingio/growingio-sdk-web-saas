BaseGrUser = require('../../core/info/gr_user_info')

# Hybrid SDK 的用户信息均有native赋值过来
class GrUser extends BaseGrUser

  isHybrid: true

  cookieDomain: ->
    if window._vds_hybrid_native_info
      return window._vds_hybrid_native_info.d
    else
      return ""

  vid: ->
    if window._vds_hybrid_native_info
      return window._vds_hybrid_native_info.u
    else
      return ""

  hasSid: ->
    if window._vds_hybrid_native_info
      return if window._vds_hybrid_native_info.s then true else false
    else
      return false

  sid: ->
    if window._vds_hybrid_native_info
      return window._vds_hybrid_native_info.s
    else
      return ""

  getCs1: () ->
    if window._vds_hybrid_native_info
      return window._vds_hybrid_native_info.cs1
    else
      return ""

  updateCS1: (newCS1, sid = @sessionId) ->
    # Hybrid JS SDK 不需要支持

  clearCs1: () ->
    # Hybrid JS SDK 不需要支持

  updateSessionId: (sid, accountId) ->
    # Hybrid JS SDK 不需要支持

  updateSessionIdSendStatus: (sendSuccess, sessionId) ->
    # Hybrid JS SDK 不需要支持

  isSendNewVisit: ->
    true

module.exports = GrUser
