BaseDimension  = require './base_dimension'
utils = require '../tools/utils'

class Page extends BaseDimension
  constructor: ()->
    super arguments...
    @properties = {}
    @pageService = @observer.pageService
    @currentUrl = ''

  set: (props) =>
    return @launcher.pushToStack ['page.set', arguments...] unless @launcher.started
    #set { ps1:ps1 }
    if arguments.length is 1 and @utils.isObject(arguments[0]) and !@utils.isEmptyObject(arguments[0])
    #set key value  | key cant be null or " "
    else if arguments.length is 2 and @utils.isString(arguments[0]) and @utils.isString(arguments[1]) and !arguments[0].trim().length isnt 0
      _props = {}
      _props[arguments[0]] = arguments[1]
      props = _props
    else
      return

    if window.location.href isnt @currentUrl
      @currentUrl = window.location.href
      @properties = {}

    @properties[key] = value for key, value of props

    clearTimeout(@lastSetTimeout) if @lastSetTimeout

    @sendPvar()

  sendPvar: () ->
    return if @utils.isEmptyObject(@properties)

    @lastSetTimeout = setTimeout ( =>
      msg = @_buildMessage @properties
      @send [msg], 'pvar'
    ),0

  setName: (@name) =>
    return if !@name or !@utils.isString(@name) or @name.trim().length is 0
    @observer.setPageGroup @name

  setPS: (key, value) =>
    return if !@name or !@utils.isString(key) or key.length is 0
    @pageService.reduceProps {"#{key}": value}

  _buildMessage: (props) ->
    msg =
      u: @gruser.vid()
      s: @gruser.sid()
      t: 'pvar'
      tm: +Date.now()
      ptm: @observer.pageLoaded
      p: @utils.path()

    vaildVar = utils.vaildVar(props)
    msg.var = vaildVar if vaildVar

    cs1 = @gruser.getCs1()
    msg.cs1 = cs1 if cs1
    msg.appId = window.vds.appId if window.vds.appId
    msg.d = window.location.host || window.vds.accountId
    q = @utils.query()
    msg.q = q if q.length > 0
    msg

  reset: () ->
    @clearCache

  clearCache: () ->
    @properties = {}

module.exports = Page
