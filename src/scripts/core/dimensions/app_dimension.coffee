BaseDimension  = require './base_dimension'

class App extends BaseDimension
  constructor: ()->
    super arguments...

  set: (props) =>
    return @clearCache() unless props
    if arguments.length is 2 and @utils.isString(arguments[0]) and arguments[0].trim().length isnt 0
      _props = {}
      _props[arguments[0]] = arguments[1]
      props = _props
    else if arguments.length isnt 1 or !@utils.isObject(arguments[0]) or @utils.isEmptyObject(arguments[0])
      return
    @app_cache = if @app_cache then @app_cache else props
    @app_cache?[key] = props[key] for key of props

    clearTimeout(@lastSetTimeout) if @lastSetTimeout

    @lastSetTimeout = setTimeout ( =>
      @observer.setDeferWithPage({ var: @app_cache }, @defer_condition)
    ),0

  defer_condition: () =>
    return !!@observer.pageLoaded and @launcher.started

  clearCache: () ->
    delete @app_cache

module.exports = App
