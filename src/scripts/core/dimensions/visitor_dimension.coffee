BaseDimension  = require './base_dimension'
utils = require '../tools/utils'

class Visitor extends BaseDimension
  constructor: ()->
    super arguments...

  set: (props) =>
    return @launcher.pushToStack ['visitor.set', arguments...] unless @launcher.started
    if arguments.length > 1 and @utils.isString(arguments[0]) and arguments[0].trim().length isnt 0
      _props = {}
      _props[arguments[0].trim()] = arguments[1]
      props = _props
    else if !@utils.isObject(arguments[0]) or @utils.isEmptyObject(arguments[0])
      return

    @gruser.setVisitor props
    visitorMessage = @_buildVisitorMessage props
    @send [visitorMessage], 'cstm'

  _buildVisitorMessage: (props) =>
    msg =
      appId: window.vds.appId
      u: @gruser.vid()
      s: @gruser.sid()
      t: 'vstr'
      tm: +Date.now()

    vaildVar = utils.vaildVar(props)
    msg.var = vaildVar if vaildVar

    cs1 = @gruser.getCs1()
    msg.cs1 = cs1 if cs1
    msg.d = window.location.host || window.vds.accountId
    msg

module.exports = Visitor
