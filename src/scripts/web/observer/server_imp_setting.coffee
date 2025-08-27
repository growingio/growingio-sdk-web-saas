cookie = require 'cookie'
utils = require '../../core/tools/utils'
GrLocalStore = require '../../core/tools/local_store'

class ServerImpSetting
  @initialize: ->
    ServerImpSetting._checkingImpSetting()

  @impSetting: ->
    GrLocalStore.get "gr_imp_#{utils.hashCode(window.vds.accountId)}"

  @_checkingImpSetting: ->
    if typeof(@impSetting()) isnt "undefined" && @impSetting() isnt null
      window.vds.imp = false if @impSetting() is "false" || @impSetting() is false
    else
      ServerImpSetting._fetchServerSetting()

  @_fetchServerSetting: ->
    zone = if window.vds?.zone
      '-' + window.vds.zone
    else
      ''
    url = (if 'https:' == document.location.protocol then 'https://' else 'http://') + "tags" + zone + ".your-domain.com/products/#{window.vds.accountId}/web/#{window.location.hostname}/settings/general"

    utils.sendRequest(url, (req) =>
      if req?.responseText
        try
          value = JSON.parse(req.responseText).imp
        catch e
          value = true
      else
        value = true
      GrLocalStore.set("gr_imp_#{utils.hashCode(window.vds.accountId)}", value)
      window.vds.imp &= value
      window._vds.push(['deregisterDomObserver']) unless window.vds.imp
    )

module.exports = ServerImpSetting
