DomObserver = require('./observer/dom_observer')
Sender = require './sender'
BaseLauncher = require('../core/base_launcher')
info = require('./info/dom_info')
utils = require('../core/tools/utils')
ie = utils.detectIE() || NaN
treeMirror = undefined

if !(ie < 9)
  window.MutationObserver = require 'mutation-observer'
  treeMirror = require 'tree-mirror'

class Launcher extends BaseLauncher
  constructor: () ->
    @user = info.user()
    super()
    @sender = new Sender @user, @callback
    @observer = new DomObserver(@sender, @user, @, treeMirror)

  # web和hybrid的init 有不同的地方，需要分別實現
  afterInitialize: ->
    # 重写一下updateSessionId，session变更时要清一下sender中的预检状态
    originSetter = @people.gruser.updateSessionId
    selfuser = @people.gruser
    selfsender = @sender
    selfoptions = @options
    @people.gruser.updateSessionId = ->
      if selfsender.precheckStatus isnt 'ignore'
        # 更新session时恢复默认的host
        if selfoptions.host is 'api-cn.growingio.com'
          selfoptions.host = 'api-os.growingio.com';
          selfsender.setUrlMap selfoptions
        if selfsender.precheckStatus isnt 'checking'  && arguments[0] isnt selfuser.lastSessionId
          selfsender.precheckStatus = ''
      originSetter.apply this, arguments
    return

  setListener: (listener) ->
    if typeof listener is 'function'
      @sender.setListener listener

  defaultSamplingFunc: =>
    u = @user.vid()
    ratio = window.vds.sampling_ratio
    mod = (parseInt(u.slice(-2), 16)) % ratio
    mod is 0

  beforeConnect: ->
    # 判断是客户自己设的host则不再进行预检
    if @options.host isnt 'api-os.growingio.com' 
      @sender.precheckStatus = 'ignore'
    @sender.setUrlMap @options

module.exports = Launcher
