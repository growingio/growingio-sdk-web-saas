BaseDimension  = require './base_dimension'
utils = require '../tools/utils'

class System extends BaseDimension
  constructor: () ->
    super arguments...

  track: (name) =>
    return unless name
    return @launcher.pushToStack ['track', arguments...] unless @launcher.started
    for arg, i  in arguments
      if @utils.isFunction arg
        callback = arg
      else if @utils.isObject arg
        props = arg
      else if i is 0
        name = arg
      else
        num = arg

    trackMessage = @_buildTrackMessage name, props, num
    if trackMessage
      @send [trackMessage], 'cstm'
    callback() if callback


  _buildTrackMessage: (name, props={}, num) =>
    if not utils.isVaildIdentifier(name)
      return null

    msg =
      u: @gruser.vid()
      s: @gruser.sid()
      t: 'cstm'
      tm: +Date.now()
      ptm: @observer.pageLoaded
      p: @observer.currentPath
      n: name

    msg.appId = window.vds.appId if window.vds.appId
    
    vaildNum = utils.vaildEventNumber(num)
    msg.num = vaildNum if vaildNum

    vaildVar = utils.vaildVar(props)
    msg.var =  vaildVar if vaildVar

    cs1 = @gruser.getCs1()
    msg.cs1 = cs1 if cs1
    msg.d = window.location.host || window.vds.accountId
    q = @utils.query()
    msg.q = q if q.length > 0
    msg


module.exports = System
