BaseInfo = require('../../core/info/dom_info')
GrUser = require('./gr_user_info')

class Info extends BaseInfo
  user: ->
    new GrUser()

info = new Info()

module.exports = info
