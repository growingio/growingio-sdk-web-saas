BaseObserver = require('../../core/observer/dom_observer')
info = require('../info/dom_info')
hybrid = require '../hybrid_mode_detector'

class DomObserver extends BaseObserver
  constructor: (@sender, @gruser, @launcher, @TreeMirror) ->
    @info = info
    super(@sender, @gruser, @launcher, @TreeMirror)

  snapshotCallback: (event, message)->
    message.seqid = event.seqid
    event.snapshotCallback message

  appendMessageAttrs: (mirrorClient, message, node)->
    if mirrorClient.snapshoting
      message.ex = node.ex
      message.ey = node.ey
      message.ew = node.ew
      message.eh = node.eh
    message

  appendElemAttrs: (elem,  snapshoting, target, calculateXpath) ->
    if hybrid.enabled and snapshoting and target.getBoundingClientRect
      targetRect = target.getBoundingClientRect()
      elem.ex = targetRect.left
      elem.ey = targetRect.top
      elem.ew = targetRect.width
      elem.eh = targetRect.height
      if calculateXpath.containerMessage.length > 0 and calculateXpath.pnode
        containerRect = calculateXpath.pnode.getBoundingClientRect()
        for containerMessage in calculateXpath.containerMessage
          containerMessage.ex = containerRect.left
          containerMessage.ey = containerRect.top
          containerMessage.ew = containerRect.width
          containerMessage.eh = containerRect.height

  initServerImpSetting: ->
    return true

  blind: ->
    return false

  # 设备激活后重新发送Page事件
  trackPageView: ->
    @pageService.sendPV { useNewTime: true }, @sendPageCallback

  # 重新发送page事件
  resendPage: (useNewTime) ->
    @pageService.sendPV { useNewTime: useNewTime }, @sendPageCallback

module.exports = DomObserver
