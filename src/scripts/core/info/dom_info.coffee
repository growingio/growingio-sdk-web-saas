utils = require '../tools/utils'
TaggingNode = require('./tagging_node_info')

# domainRegex = /\.?([a-zA-Z0-9\-]+\.[a-zA-Z]{2,6})$/
supportedClickTags = ["I", "SPAN", "EM", "svg"]
listTags = ["TR", "LI", "DL"]
supportedContainerTags = ["A", "BUTTON"]

class Info
#  path: (node, calculateContainer = false) ->
#    depth = ""
#    isIgnore = false
#    containerMessage = []
#    hasObj = false
#    hasIdx = false
#
#    return { isIgnore: true } if node is document
#
#    cnode = new TaggingNode(node)
#
#    while cnode.name isnt "body" && cnode.name isnt "html"
#      level = cnode.path()
#      isIgnore = true if cnode.isIgnore
#      if !hasObj && cnode.hasObj()
#        hasObj = true
#        grObj = cnode.grObj
#      if !hasIdx && cnode.hasIdx()
#        hasIdx = true
#        grIdx = cnode.grIdx
#
#      # NOTE: 计算 container，如果有一个事件的 父级元素中有 a 或者 button 的话，需要将 a 和 button 也记录一次点击。
#      if calculateContainer && depth isnt "" && (utils.indexOf(supportedContainerTags, cnode.node.tagName) isnt -1 || cnode.isContainer())
#        containerPath = @path(cnode.node)
#        containerMessage =
#          x: containerPath.xpath
#          h: cnode.href
#          v: @containerElemContent(cnode.node)
#        res =
#          xpath: containerMessage.x + depth
#          isIgnore: isIgnore || containerPath.isIgnore
#          pnode: cnode.node
#
#        if hasIdx
#          containerMessage.idx = grIdx
#          res.idx = grIdx
#        else if containerPath.idx
#          containerMessage.idx = containerPath.idx
#          res.idx = containerPath.idx
#        else
#          containerMessage.idx = @index(cnode.node) if containerPath.xpath.indexOf("/dl") isnt -1 || containerPath.xpath.indexOf("/tr") isnt -1 || containerPath.xpath.indexOf("/li") isnt -1
#
#        if hasObj
#          containerMessage.obj = grObj
#          res.obj = grObj
#        else if containerPath.obj
#          containerMessage.obj = containerPath.obj
#          res.obj = containerPath.obj
#
#        res.containerMessage = containerMessage
#
#        return res
#
#      depth = level + depth
#      parentNode = cnode.node.parentNode
#      if parentNode && parentNode.tagName
#        cnode = new TaggingNode(parentNode)
#      else
#        break
#
#    res = { xpath: depth, containerMessage: containerMessage, isIgnore: isIgnore }
#    res.obj = grObj if hasObj
#    res.idx = grIdx if hasIdx
#    res

  # NOTE: 计算 container 规则 (参考 https://sishen.gitbooks.io/gio-js-book/content/5/3.html)
  # 1. 如果有一个元素的父级元素中有 a 或者 button 或者 含data-growing-container属性 的话，也分别对应记录一次点击。
  # 2. 遇到 a 或者 button， 继续往上冒泡，直到 body 或 html 或 含data-growing-container属性 (不支持data-growing-container嵌套)
  # 3. 只建议 data-growing-container 包裹 a|button, 不建议 a|button 包裹 data-growing-container, 两者都能算出来，但是后者没有实际意义, 需要CSM引导用户正确使用.
  # 4. 跟path类似，都是从当前node一直向上找到body，遍历一次，时间复杂度没有变化，性能基本不受影响.
  path: (node, calculateContainer = false) ->
    depth = ""
    isIgnore = false
    containerMessage = {}
    hasObj = false
    hasIdx = false
    pnode = undefined
    depthLevel = 0
    paths = []
    containers = []

    return { isIgnore: true } if node is document
    return { isIgnore: true } unless node.tagName

    cnode = new TaggingNode(node)

    while cnode.name isnt "body" && cnode.name isnt "html"
      containerMessage =
        x: cnode.path()
        h: cnode.href
        v: @containerElemContent(cnode.node)
      paths.push(containerMessage.x)
      level = cnode.path()
      isIgnore = true if cnode.isIgnore
      if !hasObj && cnode.hasObj()
        hasObj = true
        grObj = cnode.grObj

      if !hasIdx
        if cnode.hasIdx()
          hasIdx = true
          grIdx = cnode.grIdx
        else
          xpath = cnode.path()
          if xpath.indexOf("/dl") isnt -1 || xpath.indexOf("/tr") isnt -1 ||  xpath.indexOf("/li") isnt -1
            hasIdx = true
            grIdx = @index(cnode.node)

      parentNode = cnode.node.parentNode

      if calculateContainer && depth isnt "" && (utils.indexOf(supportedContainerTags, cnode.node.tagName) isnt -1 || cnode.isContainer())
        if hasObj
          containerMessage.obj = grObj
        else
          containerMessage.obj = cnode.node.parentNode.getAttribute('data-growing-info') if utils.hasAttr(cnode.node.parentNode, 'data-growing-info')

        containerMessage.x = depthLevel
        containers.push(containerMessage)

      depth = level + depth
      depthLevel++

      if parentNode && parentNode.tagName
        cnode = new TaggingNode(parentNode)
        pnode=cnode.node if depthLevel == 1
      else
        break

    paths.reverse()

    for message in containers
      message.x = paths.slice(0,depthLevel-message.x).join('')
      if hasIdx
        message.idx = grIdx
      if hasObj
        message.obj = grObj

    res = { xpath: depth, containerMessage: containers, isIgnore: isIgnore}
    res.obj = grObj if hasObj
    res.idx = grIdx if hasIdx
    res.pnode = pnode if pnode
    res

  index: (node) ->
    pnode = node
    while pnode && pnode.tagName isnt "BODY" && utils.indexOf(listTags, pnode.tagName) is -1
      pnode = pnode.parentNode
    if pnode
      ppnode = pnode.parentNode
      idx = 1
      for n in ppnode.childNodes
        continue unless n.tagName is pnode.tagName
        if utils.hasAttr(n, 'data-growing-idx')
          idx = parseInt(n.getAttribute('data-growing-idx'))
        return idx if n is pnode
        idx += 1

  isLeaf: (node) ->
    if node.hasChildNodes() && node.tagName isnt 'svg'
      for cnode in node.childNodes
        if cnode.nodeType is 1
          return false
    true

  isParentOfLeaf: (node) ->
    return false unless node.childNodes
    return false if node.tagName is 'svg'
    for childNode in node.childNodes
      return false unless @isLeaf(childNode)
    true

  depthInside: (node, threshold, depth = 1) ->
    if node.hasChildNodes() and node.tagName != 'svg'
      return false if depth > threshold

      for n in node.childNodes
        if n.nodeType is 1 # Node.ELEMENT_NODE
          return false unless @depthInside(n, threshold, depth+1)

    depth <= threshold

  onlyContainsChildren: (node, validTagNames) ->
    return false if !node.children.length is 0
    for child in node.children
      return false if utils.indexOf(validTagNames, child.tagName) is -1

    true

  containerElemContent: (target) ->
    if utils.hasAttr(target, 'data-growing-title') && target.getAttribute('data-growing-title').length > 0
      return target.getAttribute('data-growing-title')
    if utils.hasAttr(target, 'title') && target.title.length > 0
      return utils.processText(target.getAttribute('title'))

    if target.tagName is 'BUTTON'
      if target.name.length > 0
        target.name
      else if @onlyContainsChildren(target, supportedClickTags) && target.textContent?
        polt = target.textContent.replace(/[\n \t]+/g, " ").trim()
        utils.processText(polt) if polt.length > 0 && polt.length < 50
    else if target.tagName is 'A'
      if @onlyContainsChildren(target, supportedClickTags) && target.textContent?
        polt = target.textContent.replace(/[\n \t]+/g, " ").trim()
        # polt.length = 0 -> polt = undefined -> 不发送v这个字段
        (if polt.length <= 50  then utils.processText(polt) else utils.processText(polt.slice(0,50))) if polt.length > 0
      else if utils.hasAttr(target, 'href') && target.getAttribute('href').length > 0
        target.getAttribute('href')
    else if target.tagName is 'LABEL'
      if target.textContent?
        polt = target.textContent.replace(/[\n \t]+/g, " ").trim()
        utils.processText(polt) if polt.length > 0 && polt.length < 50

  isDOM: (obj) ->
    if "HTMLElement" of window
      return obj && obj instanceof HTMLElement
    # Older browsers
    return !!(obj && typeof(obj) is "object" && obj.nodeType is 1 && obj.nodeName)

module.exports = Info
