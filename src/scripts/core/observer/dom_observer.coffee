utils = require '../tools/utils'
ie = utils.detectIE() || NaN
isIOS = utils.detectIOS() || NaN
require('../vendor/intersection-observer')
require('../vendor/mutation-observer')
IntersectionObserver = window.IntersectionObserver
MutationObserver = window.MutationObserver

if ie <= 9
  require 'json2'

MessagingObserver = require './messaging_observer'
PageService = require '../page_service'

class DomObserver
  mirrorClient = null

  times = 3
  queuedMessages = []

  prevPageAttrs = {}

  unsupportedSubTags = {"tspan": 1, "text": 1, "g": 1, "rect": 1, "path": 1, "defs": 1, "clipPath": 1, "desc": 1, "title": 1}
  start = {}
  touchTimeout = null
  safeguard = null
  touchTime = null
  hasTouch = true

  blacklistedTags = ['TEXTAREA', 'HTML', 'BODY']
  supportedInputTypes = ['button', 'submit']
  supportedTags = ['A', 'BUTTON', 'INPUT', 'IMG']
  supportedClickTags = ["I", "SPAN", "EM", "svg"]
  supportedIconTags = ['A', 'BUTTON']
  supportedContainerTags = supportedIconTags
  # supportedContainerTags = ['A', 'BUTTON']
  supportedChangeTypes = ["radio", "checkbox"]

  constructor: (@sender, @gruser, @launcher, @TreeMirror) ->
    @content = {}
    @pageService = new PageService @sender, @gruser, @launcher

  sendPageCallback: (page_service) =>
    @pageLoaded = page_service.pageLoaded
    @prevPageAttrs = utils.assignObj({}, page_service.preProperties)
    @lastActionTime = +Date.now()

  setPageGroup: (name) ->
    @pageService.setPageGroup(name, (page_service) =>
      @sendPageCallback(page_service)
      @messagingObserver?.sendPageLoad { pg: name}
    )

  ###
  #跟着page 一起补发
  #暂时没想到好的方式..
  ###
  setDeferWithPage: (props, defer_condition) ->
    return unless defer_condition
    @pageService.setDeferSendWithPage props, defer_condition, @sendPageCallback

  initImpObserver: ->
    self = @
    @intersectionObserver = new IntersectionObserver((elements) ->
      if elements.length
        elements.map((elem) ->
          if elem.intersectionRatio > 0
            manualImpEvent = utils.getManualImpInfo(elem.target)
            self.sendManualImp manualImpEvent
            self.intersectionObserver.unobserve(elem.target)
        )
    )
    @mutationObserver = new MutationObserver((mutationList) ->
      mutation = mutationList[0]
      if mutation.type is 'attributes'
        mutationList.map((mut) ->
          node = mut.target
          if node.dataset.gioImpTrack
            self.intersectionObserver.observe(node)
        )
      else
        mutationList.map((mut) ->
          node = mut.target
          if node.dataset?.gioImpTrack
            self.intersectionObserver.observe(node)
          added = mut.addedNodes
          if added.length > 0
            Array.from(added).reduce((result, node) ->
              result.push node
              if node.nodeType == 1
                result = result.concat Array.from node.querySelectorAll('*')
              result
            , []).map((node) ->
              if node.dataset and node.dataset.gioImpTrack
                self.intersectionObserver.observe(node)
            )
        )
    )
    mutationObserverConfig =
      attributes: true
      childList: true
      subtree: true
      attributeFilter: ['data-gio-imp-track', /^data-gio-track-.+/]
    @mutationObserver.observe(document.body, mutationObserverConfig)
    observeList = document.querySelectorAll('[data-gio-imp-track]')
    Array.from(observeList).map((item) ->
      # 目的是为了全量更新，触发重新observe
      originalSetAttribute = item.setAttribute
      item.setAttribute = (name, value) ->
        attr = @.getAttribute('data-gio-imp-track')
        if attr
          originalSetAttribute.call(@, 'data-gio-imp-track', attr)
        originalSetAttribute.call(@, name, value)
      self.intersectionObserver.observe(item)
    )

  registerDomObserver: ->
    ###
    # Disconnect existed mirror client to aviod double observing
    ###
    return unless window.vds.imp

    mirrorClient?.disconnect()
    domObserver =
      #impression when it initialize
      initialize: (children) =>
        message =
          u: @gruser.vid()
          s: @gruser.sid()
          t: "imp"
          tm: +Date.now()
          ptm: @pageLoaded
          d: window.location.host || window.vds.accountId
          p: @currentPath
        message.q = @currentQuery if @currentQuery.length > 0

        cs1 = @gruser.getCs1()
        message.cs1 = cs1 if cs1

        # 设置 ps group 字段
        @setPSForActionMessage(message)

        elems = []
        for child in children
          elems = elems.concat(@getLeafNodes(child, children.length)) if child.tagName isnt 'use'
        message.e = elems
        #console.log('imp', message);
        @sender.send [message] if elems.length > 0


      #when the dom change it the function will be apply
      #addedOrMoved add or move node
      applyChanged: (removed, addedOrMoved, attributes, text) =>
        if addedOrMoved.length > 0 && !document.body.className.match(/\bvds-entrytext\b/)
          if !@gruser.hasSid()
            @pageService.sendPV {sendVisit: false, addPreProps: true, useNewTime: false}, @sendPageCallback
          message =
            u: @gruser.vid()
            s: @gruser.sid()
            t: if mirrorClient.snapshoting then "snap" else "imp"
            tm: +Date.now()
            ptm: @pageLoaded
            d: window.location.host || window.vds.accountId
            p: @currentPath

          cs1 = @gruser.getCs1()
          message.cs1 = cs1 if cs1
          message.q = @currentQuery if @currentQuery.length > 0

          # 设置 ps group 字段
          @setPSForActionMessage(message)

          elems = []
          for node in addedOrMoved
            elems = elems.concat(@getLeafNodes(node, node.length)) if node.tagName isnt 'use'
          message.e = elems
          if elems.length > 0
            @sendPolicy(message)



    if @TreeMirror
      @client = mirrorClient = new @TreeMirror.Client document.body, domObserver

  #=== 当dom changed, applyChanged 发送事件
  #=== hybrid 和 web 保持一致
  sendPolicy: (message)->
    queuedMessages.push(message)
    if times < 0
      @sendQueue()
    else
      clearTimeout(@queueTimeout) if @queueTimeout
      @queueTimeout = setTimeout ( => @sendQueue()), 3000
      @checkingBlance()

  deregisterDomObserver: ->
    mirrorClient?.disconnect()

  idle: ->
    @lastSentTime = @lastSentTime || +Date.now()
    @lastSentTime && (+Date.now() - @lastSentTime) / queuedMessages.length > 300

  checkingBlance: ->
    times -= 1 if @idle()

  sendQueue: ->
    @sender.send(queuedMessages) if queuedMessages.length > 0 && (+Date.now() - @lastActionTime < 120000)
    @queueTimeout = null
    @lastSentTime = +Date.now()
    queuedMessages = []
    times = 3

  getLeafNodes: (node, size) ->
    leafs = []
    parent_of_leaf = true
    if node.leaf
      if node.nodeType is 1
        if (node.attributes?.href || node.text? || node.obj?)
          message = @nodeMessage(node, true)
          message.idx = node.idx if size > 1
          leafs.push(message)
    else
      if node.isContainer
        message = @nodeMessage(node, true)
        leafs.push(message)
      if node.childNodes.length is 0 && utils.indexOf(supportedTags, node.tagName) is -1
      else
        for childNode in node.childNodes
          parent_of_leaf = false unless childNode.leaf
          leafs = leafs.concat(@getLeafNodes(childNode, node.childNodes.length)) if childNode.tagName isnt 'use'
        if (utils.indexOf(supportedContainerTags, node.tagName) isnt -1) || (parent_of_leaf && (node.attributes?.any || node.text))
          unless node.text
            domNode = node.dom
            if domNode
              node.text = @info.containerElemContent(domNode)
            else
              node.text = utils.parentOfLeafText(node)
          message = @nodeMessage(node, false)
          leafs.push(message)
        if node.tagName is 'SPAN'
          for childNode in node.childNodes
            if childNode.tagName is 'svg'
              for child in childNode.childNodes when child.nodeType is 1
                if child.tagName is "use" && utils.hasAttr(child, "xlink:href")
                  node.text = child.getAttribute("xlink:href")
                  message = @nodeMessage(node, false)
                  leafs.push(message)
    leafs

  nodeMessage: (node, leaf) ->
    message =
      x: node.path

    # 如果 v 的长度大于 50，如果不是 A 标签，那么将不收 v ，如果是 A 收前 50 个
    message.v = utils.processText(node.text)

    if node.tagName is 'A' && node.text?.length is 0
      message.v = undefined
    if node.text?.length > 50
      if node.tagName is 'A'
        message.v = utils.processText(node.text.slice(0, 50))
      else
        message.v = undefined

    if attributes = node.attributes
      if attributes.href && attributes.href.indexOf('javascript') isnt 0
        message.h = utils.normalizePath(attributes.href.slice(0, 320))
        delete node.attributes.href
    message.idx = node.idx if node.idx
    message.obj = node.obj if node.obj

    @appendMessageAttrs(mirrorClient, message, node)

  appendMessageAttrs: ()->
    throw new Error "this a inteface function"

  appendEventAttrs: ()->
    throw new Error "this a inteface function"

  registerEventListener: ->
    ###
    # Events listened and the properties need track
    # For more events, please check dom events at http://www.w3schools.com/jsref/dom_obj_event.asp
    ###
    events =
      click: "clck"
      change: "chng"
      submit: "sbmt"
      snapshot: "snap"

    ###
    # Unique id added by Mutation Summary to track node. Send to server to identify the node which event tagets on
    ###
    ID_PROP = '__mutation_summary_node_map_id__'

    addEventListener = (element, eventType, eventHandler) ->
      if element.addEventListener
        element.addEventListener eventType, eventHandler, true
      else if element.attachEvent
        element.attachEvent('on' + eventType, eventHandler)
      else
        element['on' + eventType] = eventHandler

    touchStartHandler = (event) ->
      return if event.which > 1
      touchTime = +Date.now()
      return if safeguard is touchTime
      safeguard = touchTime
      start = { time: touchTime, target: event.target || event.srcElement, x: page('x', event), y: page('y', event) }
      touchTimeout = setTimeout ( ->
        event = { target: start.target, type: 'click' }
        eventHandler(event)
      ), 100

    touchMoveHandler = (event) ->
      move = { adx: Math.abs(page('x', event) - start.x), ady: Math.abs(page('y', event) - start.y) }
      if move.adx > 10 || move.ady > 10
        clearTimeout(touchTimeout)

    touchStopHandler = (event) ->
      duration = +Date.now() - start.time
      clearTimeout(touchTimeout) if duration > 1000

    page = (coord, event) ->
      evt = if hasTouch then event.touches[0] else event
      evt['page' + coord.toUpperCase()]

    addTouchListener = ->
      ua = navigator.userAgent
      isChrome = /chrome/i.exec(ua)
      isAndroid = /android/i.exec(ua)
      hasTouch = 'ontouchstart' of window && !(isChrome && !isAndroid)
      startEvents = if hasTouch then ['touchstart'] else ['mousedown']
      stopEvents = if hasTouch then ['touchend', 'touchcancel'] else ['mouseup', 'mouseleave']
      moveEvents = if hasTouch then ['touchmove'] else ['mousemove']

      addEventListener(document, event, touchStartHandler) for event in startEvents
      addEventListener(document, event, touchMoveHandler) for event in moveEvents
      addEventListener(document, event, touchStopHandler) for event in stopEvents

    eventHandler = (event) =>
      unless document.body.className.match(/\bvds-entrytext\b/)
        return if window.vds.ignoreClck && event.type == 'click'
        @lastActionTime = +Date.now()
        target = event.target || event.srcElement
        while target && unsupportedSubTags[target.tagName] is 1 && target.parentNode
          target = target.parentNode

        calculateXpath = @info.path(target, true)
        return if calculateXpath.isIgnore
        window.grImpCtrl = Date.now() if window.vds.impCtrlDua
        tagName = target.tagName
        if event.type is 'click'
          # 如果是 ['TEXTAREA', 'HTML', 'BODY'] 就直接退出
          return if utils.indexOf(blacklistedTags, tagName) isnt -1
          # 如果是 input 标签，但是 type 属性不是 button, submit 就直接退出
          return if tagName is 'INPUT' && utils.indexOf(supportedInputTypes, target.type) is -1
          # 如果不是 ['A', 'BUTTON', 'INPUT', 'IMG']， 那么他的 深度超过4， 就直接退出
          return if (tagName != 'svg' && utils.indexOf(supportedTags, tagName) is -1 && !@info.depthInside(target, 4))

        if !@gruser.hasSid()
          @pageService.sendPV {sendVisit: true, addPreProps: true, useNewTime: true}, @sendPageCallback
        else
          # PI-4641 同域名集成相同sdk的两个页面同时打开，1个页面更新cs1，session变化；另一个页面不刷新点击,只发click 不发p
          @pageService.sendPVOnSidChanged(@sendPageCallback)  if event.type is 'click'

        message = {}
        message.u = @gruser.vid()                   # user id
        message.s = @gruser.sid()                   # session id
        message.t = events[event.type]              # type
        message.tm = +Date.now()
        message.ptm = @pageLoaded
        message.d = window.location.host || window.vds.accountId  # domain
        message.p = @currentPath                                  # path
        message.q = @currentQuery if @currentQuery.length > 0 # query
        cs1 = @gruser.getCs1()
        message.cs1 = cs1 if cs1

        # 为 action 设置 ps 字段
        @setPSForActionMessage(message)

        snapshoting = event.type is 'snapshot'
        event.type = 'click' if snapshoting # 按照click事件方式处理snapshot
        elem = @compute((if snapshoting then 'click' else event.type), target)
        @appendElemAttrs(elem, snapshoting, target, calculateXpath)

        elem.x = calculateXpath.xpath
        elem.obj = calculateXpath.obj if calculateXpath.obj
        if calculateXpath.idx
          elem.idx = calculateXpath.idx
        else
          elem.idx = @info.index(target) if elem.x.indexOf("/dl") isnt -1 || elem.x.indexOf("/tr") isnt -1 || elem.x.indexOf("/li") isnt -1
        if calculateXpath.containerMessage.length is 0
          message.e = [elem]
        else
          if utils.indexOf(supportedContainerTags, calculateXpath.pnode.tagName) isnt -1 && @info.onlyContainsChildren(calculateXpath.pnode, supportedClickTags)
            message.e = calculateXpath.containerMessage
          else
            message.e = [elem].concat(calculateXpath.containerMessage)

        if snapshoting
          @snapshotCallback(event,message)
        else
          @sender.send [message]

    addEventListener document, event, eventHandler for event of events
    addEventListener document, 'scroll', (e) ->
      window.grImpCtrl = Date.now() if window.vds.impCtrlDua
    if window.vds.touch
      addTouchListener()

  snapshotCallback: () ->
    throw new Error "this a inteface function"

  appendElemAttrs: () ->
    throw new Error "this a inteface function"

  compute: (event_type, target) ->
    elem = {}
    tagName = target.tagName

    if tagName is "IMG"
      elem.h = target.src if target.src?.length > 0 && target.src.indexOf("data:image") is -1
    else if utils.hasAttr(target, 'href') # href
      elemHref = target.getAttribute('href')
      elem.h = utils.normalizePath(elemHref.slice(0, 320)) if elemHref && elemHref.indexOf('javascript') isnt 0

    # data-growing-title 是最高优先级
    if utils.hasAttr(target, 'data-growing-title') && target.getAttribute('data-growing-title').length > 0
      elem.v = target.getAttribute('data-growing-title')
    # title attribute 是第二优先级
    else if utils.hasAttr(target, 'title') && target.getAttribute('title').length > 0
      elem.v = utils.processText(target.getAttribute('title'))
    else
      # Click Event
      if event_type is 'click'
        # Leaf Node
        if @info.isLeaf(target)  # value
          if tagName is "IMG"
            if target.alt
              elem.v = target.alt
            else if elem.h
              imageUrl = elem.h.split("?")[0]
              imageParts = imageUrl.split("/")
              elem.v = imageParts[imageParts.length - 1] if imageParts.length > 0
          else if tagName is "INPUT" && utils.indexOf(supportedInputTypes, target.type) isnt -1
            elem.v = utils.processText(target.value)
          else if tagName is "svg"
            for child in target.childNodes when child.nodeType is 1
              if child.tagName is "use" && utils.hasAttr(child, "xlink:href")
                elem.v = child.getAttribute("xlink:href")
          else
            text = ""
            if target.textContent?
              text = target.textContent.replace(/[\n \t]+/g, " ").trim()
            else if target.innerText?
              text = target.innerText.replace(/[\n \t]+/g, " ").trim()

            if text.length > 0
              if text.length < 50
                elem.v = utils.processText(text)
              else if tagName is 'A'
                elem.v = utils.processText(text.slice(0, 50))

        # Support Container: A, Button
        else if utils.indexOf(supportedContainerTags, tagName) isnt -1
        # 和imp采集规则一致
          elem.v = @info.containerElemContent(target)

        # Parent of Leaf, concat the text node
        else if @info.isParentOfLeaf(target) # value
          elem.v = utils.parentOfLeafText(target)

      # Change event: radio/checkbox/select/input
      else if event_type is 'change'
      # obj 是真实展示的值，v 是作为 rule 规则里比较的值。所以，对于 radio/checkbox，这里用 v 来匹配元素，用 obj 来展示用户选择。
        if "TEXTAREA" != tagName
          if "INPUT" is tagName
            if utils.indexOf(supportedChangeTypes, target.type) isnt -1
              elem.v = utils.processText(target.value)
              inputParent = target.parentNode
              if inputParent.tagName is "LABEL"
                inputLabel = inputParent
              else if inputParent.tagName isnt "BODY"
                inputParent = inputParent.parentNode
                if inputParent.tagName is "LABEL"
                  inputLabel = inputParent
                else if target.id
                  labelElements = inputParent.getElementsByTagName("label")
                  inputLabel = labelElement if labelElement.for is target.id for labelElement in labelElements

              if inputLabel?
                ipec = @info.containerElemContent(inputLabel)
                if ipec?.length > 0
                  elem.obj = ipec + " (" + target.checked + ")"

            else if target.type isnt "password" && (utils.hasAttr(target, 'growing-track') || utils.hasAttr(target, 'data-growing-track'))
              elem.v = utils.processText(target.value)

          else if "SELECT" is tagName
            elem.v = utils.processText(target.value)
            if target.selectedIndex != -1 && target.options[target.selectedIndex]?.label?
              elem.obj = target.options[target.selectedIndex].label

      else if event_type is 'submit'
        for input in target.getElementsByTagName("input")
          if input.type is "search" || (input.type is "text" && (input.id is 'q' || input.id.indexOf("search") isnt -1 || input.className.indexOf("search") isnt -1 || input.name is 'q' || input.name.indexOf("search") isnt -1))
            elem.x = @info.path(input).xpath
            elem.v = utils.processText(input.value.trim())

    elem

  registerCircleHandler: ->
    try
      unless @messagingObserver
        @messagingObserver = new MessagingObserver()
        @messagingObserver.sendPageLoad(@prevPageAttrs)
    catch e

  registerHistoryHandler: ->
    pushState = window.history.pushState
    replaceState = window.history.replaceState
    if pushState?
      window.history.pushState = =>
        @prevUrl = window.location.toString()
        pushState.apply(window.history, arguments)
        setTimeout (=> @pageChanged()), 0
    if replaceState?
      window.history.replaceState = =>
        @prevUrl = window.location.toString()
        replaceState.apply(window.history, arguments)
        setTimeout (=> @pageChanged()), 0
    if pushState?
      @prevUrl = utils.getDocumentReferrer()
      Object.defineProperty?(document, "gioreferrer", {
        get: => @prevUrl
        configurable: true
      })
      utils.bind window, "popstate", @pageChanged, true
    if window.vds.hashtag
      utils.bind window, "hashchange", @pageChanged, true

  pageChanged: =>
    newPath = utils.path()
    newQuery = utils.query()
    if @currentPath isnt newPath || @currentQuery isnt newQuery
      if window.vds.hashtag
        @prevUrl = window.location.protocol + "//" + window.location.host + @currentPath
        if @currentQuery && @currentQuery.trim().length > 0
          @prevUrl += "?#{@currentQuery}"
      @currentPath = newPath
      @currentQuery = newQuery
      @pageService.sendPV {sendVisit: true, useNewTime: true}, @sendPageCallback
      @messagingObserver?.sendPageLoad(@prevPageAttrs)

  domLoadedHandler: (e) ->
    return if @domLoadedHandler.done
    @domLoadedHandler.done = true
    #加上元素的 click change 监听
    @registerEventListener()
    if @TreeMirror?
      # 初始化服务端对 imp 的设置，这里会复写 window.vds.imp
      @initServerImpSetting()
      window.grImpCtrl = Date.now() if window.vds.impCtrlDua
      try
        if utils.detectIE() && window.angular?.version?
          if window.angular.version.major > 1 || (window.angular.version.major is 1 && window.angular.version.minor > 4) || (window.angular.version.major is 1 && window.angular.version.minor is 4 && window.angular.version.dot > 0)
            vds.imp and  setTimeout ( => @registerDomObserver() ), 1500
            vds.manualImp and setTimeout ( => @initImpObserver() ), 1500
        else
          vds.imp and setTimeout ( => @registerDomObserver() ), 1500
          vds.manualImp and setTimeout ( => @initImpObserver() ), 1500
      catch e
        vds.imp and setTimeout ( => @registerDomObserver() ), 1500
        vds.manualImp and setTimeout ( => @initImpObserver() ), 1500
    @registerHistoryHandler() if window.history.pushState
    @sendRegisterCircleOption()

  initServerImpSetting: ->
    throw new Error "this a inteface function"

  blind: ->
    throw new Error "this a inteface function"

  #1.通过data.ai 判断非gio事件直接返回
  #2.gr-命名空间保证消息名唯一
  #3.try catch 保证内部报错不会导致异常中断
  bindEvent: () ->
    utils.bind window, 'message', (e) =>
      try
        data = e.data
        mode = data.mode or data.circleMode
        # if window.this is window.top
        #   console.log("top ",mode)
        # else if window.parent is window.top
        #   console.log("grcw",mode)
        # else
        #   console.log("iner",mode)

        if mode is 'update-global-env'
            window.grCircleEnv = data.add_on_grSource

#        unless window.self is window.top
#          return if data.ai isnt window.vds.accountId

        switch mode
          when 'gr-register-SDK-circle'
            @registerCircleHandler()
            utils.spreadToInnerIframes data
          when 'gr-register-SDK-option'
            # 因为chrome浏览器的权限限制,grcw-inner-iframe的事件,只能通过parent的grcw来中转到top的grcw-outer-iframe,tArr是用来防止无限传递给自己
            if @canPostRegisterMessage() and window.grSource.name is 'grcw' and  window.grSource.id not in data.tArr
              data.tArr.push window.grSource.id
              parent.postMessage(data, '*')
          #added by fuyue to load outer frame circle suite
          when 'page-load'
            if window.self is window.top and data.add_on_grSource?
              @loadPluginOuter data

      catch error

  #added by fuyue to load outer frame circle suite
  loadPluginOuter: (data)->
    @pluginLoaded = false
    for elem in document.getElementsByTagName('script')
      src = elem.getAttribute('src')
      if src? && src.indexOf("/outer-circle-plugin.js") isnt -1
        @pluginLoaded = true
        break
    unless @pluginLoaded
      origin = data.add_on_grSource.add_on_origin
      window.grCircleEnv = data.add_on_grSource

  sendRegisterCircleOption: () ->
    return unless @canPostRegisterMessage()
    optionEvent =
      circleMode: "gr-register-SDK-option"
      url: window.location.toString()
      ai: window.vds.accountId
      sna: window.grSource.name
      sid: window.grSource.id
      tna: ''
      fsna: 'sdk'
      tArr: [window.grSource.id]
    parent.postMessage(optionEvent, '*')

  ###
  #  发送规则
  #  1. self isnt parent 和 self isnt top
  #  2. 如果是最外面的document 则说明正常使用 不发
  ###
  canPostRegisterMessage: () ->
#    return parent and typeof(parent.postMessage) is 'function' and window.self isnt window.top and window.self isnt window.parent
    if window.grSource.name is 'grcw-outer-iframe'
      return false
    else
      # 官网的grcw处于第二层，grcw-inner-iframe处于第三层，拿不到top的url
      # 所以utils.isSpreadPostMessage()=false，此时需要通过原来的逻辑判断
      if utils.isSpreadPostMessage()
        return true
      else if not vds.circleIframe
        return false
      else
        return parent and typeof(parent.postMessage) is 'function' and window.self isnt window.top and window.self isnt window.parent


  observe: () ->
    # console.log('dom_observer.observer start ')
    @bindEvent()

    #system_dimension里发cstm用到了currentPath，应无视blind，否则发回的是undefined。
    @currentPath = utils.path()

    if @blind()
      @sendRegisterCircleOption()
      return

    ###
    # Only register once for each event listener to avoid duplicate listeners send same events multiple times
    ###
    @currentQuery = utils.query()
    @pageService.sendPV {}, @sendPageCallback
    if document.addEventListener
      if document.readyState is "interactive" || document.readyState is "complete"
        @domLoadedHandler()
      else
        utils.bind document, "DOMContentLoaded", =>
          @domLoadedHandler()
    else if document.attachEvent
      utils.bind document, "onreadystatechange", =>
        @domLoadedHandler()
      toplevel = false
      try
        toplevel = window.frameElement == null;
      catch e

      if document.documentElement.doScroll && toplevel
        doScrollCheck = =>
          try
            document.documentElement.doScroll("left")
          catch e
            setTimeout(doScrollCheck, 1)
            return

          @domLoadedHandler()

        doScrollCheck()

    utils.bind window, 'load', =>
      @domLoadedHandler()

    utils.bind window, 'beforeunload', (e) =>
      if @queueTimeout
        @sendQueue()
      tn = +Date.now()
      if window.grWaitTime
        te = tn + 50
        tn = +Date.now() while tn < te
      return

    if isIOS
      utils.bind window, "pagehide", (e) =>
        if @queueTimeout
          @sendQueue()
        tn = +Date.now()
        if window.grWaitTime
          te = tn + 50
          tn = +Date.now() while tn < te
        return

    utils.bind window, "unload", (e) =>
      if window.grWaitTime
        tn = +Date.now() while tn < window.grWaitTime
      return

  setPSForActionMessage: (message)  =>
    message.pg = @prevPageAttrs.pg if @prevPageAttrs.pg

  sendManualImp: (child) =>
    msg =
      u: @gruser.vid()
      s: @gruser.sid()
      t: "cstm"
      tm: +Date.now()
      ptm: @pageLoaded
      d: window.location.host || window.vds.accountId
      p: @currentPath
    msg.q = @currentQuery if @currentQuery.length > 0
    msg.n = child.n

    validNum = utils.vaildEventNumber(child.num)
    msg.num = validNum if validNum

    validVar = utils.vaildVar(child.var)
    msg.var = validVar if validVar

    cs1 = @gruser.getCs1()
    msg.cs1 = cs1 if cs1

    @setPSForActionMessage(msg)

    try
      window['gio']('track', msg.n, msg.var, msg.num);
    catch e
      @sender.send [msg], 'cstm'
module.exports = DomObserver
