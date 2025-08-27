utils = require '../tools/utils'
class BaseDimension
  constructor: (@launcher, @observer, @sender, @gruser) ->
    @send = @sender.send
    @utils = utils
    

  set: () ->
    throw new Error "this a abstruct function"

  pageChange: () ->
    @reset()

  reset: () ->

  #可以提出一个功能的消息组成方法
  buildMessage: () ->

module.exports = BaseDimension
