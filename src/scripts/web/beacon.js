// 使用beacon发送数据

function getIOSVersion(ua) {
  ua = ua.toLowerCase();
  var matches = ua.match(/cpu.*os (.*?) like mac os/i);
  if (!matches || matches.length < 2) {
    return 0;
  }
  return +matches[1].split('_').slice(0, 2).join('.');
}

var beacon = {
  support: function() {
    var hasBeacon = !!window.navigator.sendBeacon;
    var ua = window.navigator.userAgent;
    if (ua.match(/(iPad|iPhone|iPod)/g)) {
      var version = getIOSVersion(ua);
      return hasBeacon && version > 11.1;
    }
    return hasBeacon;
  },
  send: function(url, data) {
    return window.navigator.sendBeacon(url + "?stm=" + (+Date.now()), data);
  }
};

module.exports = beacon;
