cookie = require 'cookie'

class GrLocalStore
  @get: (key) ->
    try
      if window.localStorage
        @_readFromLocalStorage(key)
      else
        @_readFromCookie(key)
    catch e
      return null

  @set: (key, value, lifetime = 86400000) ->
    try
      if window.localStorage
        # 注意要用“毫秒”
        @_setInLocalStorage(key, value, lifetime)
      else
        # 注意要用“秒”
        @_setInCookie(key, value, lifetime)
    catch e
      return null

  @_readFromCookie: (key) ->
    cookie.getItem key

  @_setInCookie: (key, value, lifetime) ->
    cookie.setItem key, value, lifetime

  @_readFromLocalStorage: (key) ->
    v = window.localStorage.getItem(key)
    if v
      parsedV = JSON.parse(v)
      if parsedV.expiredAt && +parsedV.expiredAt >= +Date.now()
        parsedV.value
      else
        null
    else
      null

  @_setInLocalStorage: (key, value, lifetime) ->
    window.localStorage.setItem key, JSON.stringify({expiredAt: +Date.now() + lifetime, value: value})
  
  @removeInCookie: (key) ->
    cookie.removeItem key

  @removeInLocalStorage: (key) ->
    window.localStorage.removeItem key

  @removeItem: (key) ->
    try
      @removeInLocalStorage key if window.localStorage
      @removeInCookie key 
    catch e 
      return null

window.GrLocalStore = GrLocalStore
module.exports = GrLocalStore
