utils = require '../tools/utils'
ie_version = utils.detectIE() || NaN
classRegex = /(^| )(clear|clearfix|active|hover|enabled|hidden|display|focus|disabled|ng-|growing-)[^\. ]*/g

class TaggingNode
  constructor: (node) ->
    @node = node
    @name = node.tagName.toLowerCase()
    @id = node.getAttribute('id') if utils.hasAttr(node, 'id') && (node.getAttribute('id').match(/^[0-9]/) is null)
    @isIgnore = utils.hasAttr(node, 'growing-ignore') || utils.hasAttr(node, 'data-growing-ignore')
    #CAUTION: 不要忘记判断是否有某个属性，低版本浏览器不支持 getAttribute

    if utils.hasAttr(node, 'href')
      elemHref = node.getAttribute('href')

      if elemHref && elemHref.indexOf('javascript') isnt 0
        @href = utils.normalizePath(elemHref.slice(0, 320))

    @grObj = node.getAttribute('data-growing-info') if utils.hasAttr(node, 'data-growing-info')

    @grIdx = parseInt(node.getAttribute('data-growing-idx')) if utils.hasAttr(node, 'data-growing-idx')

    if (@name is "input" && utils.hasAttr(node, 'name') && !!node.getAttribute('name'))
      @klass = [node.getAttribute('name')]
    else
      klass = utils.getKlassName(node, ie_version)?.replace(classRegex, "").trim()
      @klass = klass.split(/\s+/).sort() if klass?.length > 0

  path: ->
    level = "/#{@name}"
    if @id
      level += "##{@id}"
    if @klass
      for kls in @klass
        level += ".#{kls}" if kls
    level

  hasObj: ->
    @grObj?

  hasIdx: ->
    @grIdx?

  isContainer: ->
    utils.hasAttr(@node, 'data-growing-container')

module.exports = TaggingNode
