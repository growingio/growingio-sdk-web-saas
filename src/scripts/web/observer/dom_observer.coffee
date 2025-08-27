BaseObserver = require('../../core/observer/dom_observer')
info = require('../info/dom_info')
ServerImpSetting = require './server_imp_setting'
utils = require('../../core/tools/utils.coffee')

class DomObserver extends BaseObserver
  constructor: (@sender, @gruser, @launcher, @TreeMirror) ->
    @info = info
    super(@sender, @gruser, @launcher, @TreeMirror)

  snapshotCallback: (event, message)->


  appendMessageAttrs: (mirrorClient, message)->
    message

  appendElemAttrs: (elem) ->
    elem

  initServerImpSetting: ->
    ServerImpSetting.initialize()

  blind: ->
    blind = false
    if window.vds.sampling
      blind = true unless utils.functionDeserialization(window.vds.sampling_func).call(@)
    window.grBlind = blind
    blind

module.exports = DomObserver
