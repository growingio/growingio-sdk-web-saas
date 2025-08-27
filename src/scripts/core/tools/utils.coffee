guid = require './guid'
GrLocalStore = require './local_store'
cookie = require('../vendor/cookie')

strToCamel = (str) => str.replace(/-(\w)/g, (_, $1) => $1.toUpperCase())

utils =
  bind: (elem, type, callback, useCapture = false) ->
    if document.addEventListener?
      elem.addEventListener(type, callback, useCapture)
    else if document.attachEvent?
      elem.attachEvent "on#{type}", ->
        e = window.event
        e.currentTarget = elem
        e.target = e.srcElement
        callback.call(elem, e)
    else
      elem["on#{type}"] = callback

  getCirclePluginFileName:(flag)->
    return if flag?
      "inner-circle-plugin"
    else
      "circle-plugin"

  hasAttr: (tag, attrName) ->
    if tag.hasAttribute then tag.hasAttribute(attrName) else !!(tag[attrName])

  path: () ->
    path = @normalizePath(window.location.pathname)
    if window.vds.hashtag
      hash = window.location.hash
      if hash.indexOf("?") isnt -1
        path += hash.split('?')[0]
      else
        path += hash
    else
      path

    if window.vds?.pathCaseSensitive
      path
    else
      path.toLowerCase()

  isObject: (obj) ->
    return obj and typeof obj is 'object' and obj.constructor is Object

  isArray: (obj) ->
    return obj and typeof obj is 'object' and obj.constructor is Array

  isString: (str) ->
    return str and typeof str is 'string' and str.constructor is String

  isFunction: (fun) ->
    return fun and typeof fun is 'function'

  isEmptyObject: (obj) ->
    return false for key,value of obj
    true

  isUndefined: (obj) ->
    return typeof(obj) is "undefined"
  getKlassName: (node, ie_version = @detectIE() || NaN ) ->
    if ie_version < 8
      node.className
    else
      node.getAttribute('class')
  normalizePath: (path) ->
    len = path.length
    if len > 1 && path.charAt(len - 1) is "/"
      path.slice(0, len - 1)
    else
      path

  # window.grSource.name 有三层概念
  # grcw-outer-inframe: growingio官网
  # grcw: 客户网站
  # grcw-inner-iframe: 客户网站内部的iframe
  # 注： grcw-outer-inframe只在官网才会有，chrome插件没有。grcw 和 grcw-inner-iframe，官网和chrome插件两种情况下都有
  identityWindow: () ->
    gid = guid()
    sna = @getWindowSourceName()
    if !sna or sna isnt 'grcw'
      if window.top is window.self
        sna = 'grcw-outer-iframe'
      else
        @printWarning('检测到疑似window复写或者嵌套iframe。 window.name值: ' + sna)
        sna = 'grcw-inner-iframe'
    window.grSource = {name: sna, id: gid}

  printWarning: (text) ->
    console && console.log('%c [gio warning]', 'color:red', text)

  getWindowSourceName: () ->
    winSourceName = if window.name? then window.name else window.self.name
    if winSourceName and window.nameStorage
      nameArray = winSourceName.split /[:?]/
      if nameArray.length is 3 and nameArray[0] is 'nameStorage'
        winSourceName = nameArray[1]
    winSourceName

  query: ->
    query = window.location.search
    hash = window.location.hash
    if window.vds.hashtag && hash.indexOf('?') isnt -1
      query = query + '&' + hash.substring(hash.indexOf('?') + 1)
    if query.length > 1 && ['?', '&'].indexOf(query.charAt(0)) > -1
      query = query.slice(1)
    if window.vds?.pathCaseSensitive
      query
    else
      query.toLowerCase()

  functionSerialization: (value) ->
    if typeof value is 'function'
        value = value.toString();
    value;

  functionDeserialization: (value) ->
    if typeof value is 'string'
      rfunc = /function[^\(]*\(([^\)]*)\)[^\{]*{([^\}]*)\}/
      match = value.match(rfunc);

      if match
        args = match[1].split(',').map( arg -> arg.replace(/\s+/, ''))
        return new Function(args, match[2]);
    return value;

  parentOfLeafText: (node) ->
    content = ""
    return "" unless node.childNodes
    for childNode in node.childNodes
      if childNode.nodeType is 3
        if childNode.textContent?
          childTextContent = childNode.textContent.trim()
        else if childNode.data?
          childTextContent = childNode.data.trim()
        if childTextContent.length > 0
          content += childTextContent + " "
    content = content.replace(/[\n \t]+/g, " ").trim()
    utils.processText(content) if content.length > 0 && content.length < 50

  indexOf: (array, value) ->
    if Array.prototype.indexOf?
      array.indexOf(value)
    else
      length = array.length
      index = -1

      while (++index < length)
        other = array[index]
        if other is value
          return index
      return -1

  detectIOS: () ->
    !!window.navigator.userAgent.match(/(iPad|iPhone|iPod)/g)

  detectIE: () ->
    ua = window.navigator.userAgent

    # Test values; Uncomment to check result

    # IE 10
    # ua = 'Mozilla/5.0 (compatible; MSIE 10.0; Windows NT 6.2; Trident/6.0)';

    # IE 11
    # ua = 'Mozilla/5.0 (Windows NT 6.3; Trident/7.0; rv:11.0) like Gecko';

    # IE 12 / Spartan
    # ua = 'Mozilla/5.0 (Windows NT 10.0; WOW64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/39.0.2171.71 Safari/537.36 Edge/12.0';

    # Edge (IE 12+)
    # ua = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/46.0.2486.0 Safari/537.36 Edge/13.10586';

    # ActiveXObject is supported in the following document modes: Quirks, Internet Explorer 6 standards, Internet Explorer 7 standards, Internet Explorer 8 standards, Internet Explorer 9 standards, Internet Explorer 10 standards, Internet Explorer 11 standards.
    if !!window.ActiveXObject
      msie = ua.indexOf('MSIE ')
      if msie > 0
        # IE 10 or older => return version number
        return parseInt(ua.substring(msie + 5, ua.indexOf('.', msie)), 10)

    trident = ua.indexOf('Trident/')
    if trident > 0
      # IE 11 => return version number
      rv = ua.indexOf('rv:')
      return parseInt(ua.substring(rv + 3, ua.indexOf('.', rv)), 10)

    edge = ua.indexOf('Edge/')
    if edge > 0
      # Edge (IE 12+) => return version number
      return parseInt(ua.substring(edge + 5, ua.indexOf('.', edge)), 10)

    # other browser
    false

  hashCode: (string="") ->
    hash = 0
    return hash if !string? || typeof string is 'boolean' || string.length is 0
    i = 0
    while i < string.length
      char = string.charCodeAt(i)
      hash = ((hash<<5)-hash)+char
      hash = hash & hash #Convert to 32bit integer
      i++

    hash

  sendRequest: (url, successCallback, errorCallback) ->
    if window.XMLHttpRequest
      req = new XMLHttpRequest()
      if "withCredentials" of req
        req.open("GET", url, true)
        req.withCredentials = true
        req.onreadystatechange = ->
          if req.readyState is 4 # && req.status isnt 200
            successCallback? req
          else
            errorCallback? req
        req.send()
      else if typeof(XDomainRequest) isnt "undefined"
        # IE 7, 8, 9 and beta versions of 10
        req = new XDomainRequest()
        if 'http:' is document.location.protocol
          # can't make request to https scheme from http page
          url = url.replace("https://", "http://")
        req.open('GET', url)
        # must define all kinds of callbacks
        req.onload = =>
          successCallback? req
        req.onerror = (e) =>
          errorCallback? req
        req.onprogress = -> {}
        req.ontimeout = -> {}

  spreadToInnerIframes: (data) ->
    innerIframes = document.getElementsByTagName('iframe')
    for inIframe in innerIframes
      @spread(data,inIframe)

  spread:(data,innerIframe) ->
    innerWindow = innerIframe?.contentWindow
    innerWindow.postMessage(data,'*') if innerWindow

  assignObj: (obj, sources) ->
   obj[sKey] = sValue for sKey, sValue of sources
   obj

  getDocumentReferrer: (prevUrl)->
    referrer = if !!prevUrl
      prevUrl
    else
      document.gioreferrer || document.referrer

    if window.vds?.pathCaseSensitive
      referrer
    else
      referrer.toLowerCase()

  # 是否是有效的id
  isVaildIdentifier: (idStr) ->
    if idStr? and typeof idStr is 'string' and idStr.constructor is String
      if 0 < idStr.length and idStr.length <= 50
        exp = /^[a-zA-Z_][a-zA-Z0-9_:]*$/
        if exp.test(idStr)
          return true

    return false

  # 有效的 Event number
  vaildEventNumber: (num) ->
    if num? and typeof num is 'number' and not isNaN(num)
      if num % 1 != 0
        # 小数的话需要截取两位
        return parseFloat num.toFixed(2)
      else
        return num
    return null

  # 兼容ie8以下 不支持Object.getOwnPropertyNames
  getOwnPropertyNames: (obj) ->
    return Object.getOwnPropertyNames(obj) if Object.getOwnPropertyNames
    arr = []
    for  k in obj
      arr.push(k)
    return arr

  # 有效的自定义事件变量
  vaildVar: (v) ->
    obj = null
    if v?
      for key, value of v
        obj ?= {}
        k = if key.length <= 50 then key else key.slice(0, 50)
        if value? and typeof value is 'string' and value.constructor is String
          value = if value.length <= 1000 then value else value.slice(0, 1000)
        obj[k] = value
        # 最多用有100个属性
        if @getOwnPropertyNames(obj).length >= 100
          return obj

    return obj

  # 只有在官网的圈选页面，才需要广播PostMessage事件
  # chrome插件圈选 不需要广播
  # chrome权限控制，只能判断parent 不能判断top
  isSpreadPostMessage: () ->
    url = null
    if parent != window
      try
        url = parent.location.href
      catch e
        url = document.referrer
    else if parent == self
      url = location.href
    /.*growingio.*\/projects\/.*\/circle\/.*/.test(url)

  processText: (text) ->
    if window.vds.textEncryptFunc?
      window.vds.textEncryptFunc.call(@, text) if text?
    else
      text

  parseImpAttrs: (attrs, separator = ',') ->
    return null if !attrs
    if /^{.*}$/.test(attrs)
      try
        return JSON.parse attrs
      catch
        console.warn '不符合规范的imp自定义变量对象'
        return null
    resultVar = attrs.split(separator).reduce ((result, attr) ->
      arr = attr.split(':')
      if arr.length is 2
        key = arr[0].trim()
        result[key] = arr[1]
      result
    ), {}
    if Object.keys(resultVar).length == 0 && attrs
      console.warn "imp自定义变量对象解析失败，请检查当前分隔符【#{separator}】是否合适。"
    return resultVar

  #  click等其他事件以后也可用 符合规范de
  getManualImpInfo: (elem) =>
    attrSeparator = window.vds?.impAttrSeparator
    if elem.hasAttribute('data-gio-imp-track') && elem.getAttribute('data-gio-imp-track')
      isTrackGrowingImp = elem.getAttribute('data-gio-imp-track')
      try
        event = {
          n: isTrackGrowingImp
        };
        varObj = utils.parseImpAttrs(elem.dataset.gioImpAttrs, attrSeparator)
        if varObj
          event.var = varObj
          return event

        attrs = elem.attributes;
        for attr in attrs
          # 是否是data-gio-track- 开头
          matchStr = attr.name.match(/^data-gio-track-(.+)/);
          if matchStr
            event.var = {} unless event.var
            key = matchStr[1]
            key = if key.indexOf('-') != -1 then strToCamel(key) else key
            event.var[key] = elem.getAttribute(attr.name);
        return event
      catch e
        console.warn '半自动imp打点格式不正确'
    else
      return null

module.exports = utils
