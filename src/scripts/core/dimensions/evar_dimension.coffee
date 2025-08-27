BaseDimension  = require './base_dimension'
utils = require '../tools/utils'

class Evar extends BaseDimension
  constructor: ()->
    super arguments...

  set: (props) =>
    return @launcher.pushToStack ['evar.set', arguments...] unless @launcher.started
    #set {ps1:ps1}
    if arguments.length is 1 and @utils.isObject(arguments[0]) and !@utils.isEmptyObject(arguments[0])
    #set key value  | key cant be null or " "
    else if arguments.length is 2 and @utils.isString(arguments[0]) and @utils.isString(arguments[1]) and !arguments[0].trim().length isnt 0
      _props = {}
      _props[arguments[0]] = arguments[1]
      props = _props
    else
      return

    msg = @_buildEvarMessage props
    @send [msg], 'evar'

  _buildEvarMessage: (props) =>
    msg =
      appId: window.vds.appId
      u: @gruser.vid()
      s: @gruser.sid()
      t: 'evar'
      tm: +Date.now()
      ptm: @observer.pageLoaded
      p: @utils.path()

    vaildVar = utils.vaildVar(props)
    msg.var = vaildVar if vaildVar

    cs1 = @gruser.getCs1()
    msg.cs1 = cs1 if cs1
    msg.d = window.location.host || window.vds.accountId
    q = @utils.query()
    msg.q = q if q.length > 0
    msg

module.exports = Evar
