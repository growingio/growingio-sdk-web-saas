var Cookies = require("./js.cookie.min.mjs");
// 特殊的顶级域名，需要过滤
var specialTopDomain =
  /^(\.ac\.|\.br\.|\.co\.|\.com\.|\.edu\.|\.gov\.|\.org\.|\.net\.)/;

var isLocal = function () {
  return (
    ["", "localhost", "127.0.0.1"].indexOf(window.location.hostname) > -1 ||
    ["http:", "https:"].indexOf(window.location.protocol) < 0
  );
};

var isInElectron = function () {
  return navigator.userAgent.indexOf("Electron") > -1;
};

var testCookie = function (domain) {
  var result = false;

  if (navigator.cookieEnabled) {
    result = true;
  }

  try {
    Cookies.set("gioCookie", "yes", {
      expires: 1,
      domain: domain,
      path: "/",
    });
    // 能写入cookie并读到，说明当前cookie可用，存cookie
    result = !!Cookies.get("gioCookie", { domain: domain });
    Cookies.remove("gioCookie", { domain: domain });
  } catch (error) {
    result = false;
  }
  return result;
};

var getActiveDomain = function () {
  var defaultDomain = window.location.hostname;
  var domains = [];
  try {
    var ds = defaultDomain.split(".");
    var lds = ds[ds.length - 1];
    if (
      defaultDomain !== "localhost" &&
      (Number.isNaN(Number(lds)) || Number(lds) < 0 || Number(lds) > 255)
    ) {
      var domain2length = "." + ds.slice(-2).join(".");
      if (!specialTopDomain.test(domain2length)) {
        domains.push(domain2length);
      }
      domains.push(ds.slice(-3).join("."));
    }
    domains.push(defaultDomain);
  } catch (error) {
    domains = [defaultDomain];
  }
  var activeDomain = "";
  domains.some(function (d) {
    if (testCookie(d)) {
      activeDomain = d;
      return true;
    } else {
      return false;
    }
  });
  return activeDomain;
};
var cookieDomain = isInElectron() || isLocal() ? "" : getActiveDomain();
var cookies = Cookies.withAttributes({ path: "/", domain: cookieDomain });
var docCookies = {
  getItem: Cookies.get,
  setItem: function (sKey, sValue, vEnd) {
    cookies.set(sKey, sValue, {
      expires: new Date(+Date.now() + vEnd),
    });
  },
  removeItem: cookies.remove,
  hasItem: !!cookies.get,
  getKeys: function () {
    return Object.keys(cookies.get());
  },
};
var MemoryStorage = (function () {
  function MemoryStorage() {
    var _this = this;

    this.getItem = function (key) {
      return _this.data[key];
    };

    this.setItem = function (key, value) {
      _this.data[key] = value;

      if (!_this.keys.indexOf(key) > -1) {
        _this.keys.push(key);
      }

      _this.length = _this.keys.length;
    };

    this.removeItem = function (key) {
      _this.data[key] = undefined;
      _this.keys = _this.keys.filter(function (o) {
        return o !== key;
      });
      _this.length = _this.keys.length;
    };

    this.getKeys = function (index) {
      if (Number.isInteger(index) && index >= 0) {
        return _this.keys[index];
      } else {
        return undefined;
      }
    };

    this.clear = function () {
      _this.keys = [];
      _this.data = {};
      _this.length = _this.keys.length;
    };

    this.keys = [];
    this.data = {};
    this.length = this.keys.length;
  }

  return MemoryStorage;
})();

var storageAvailable = function (type) {
  try {
    var storage_1 = window[type],
      x = "__storage_test__";
    storage_1.setItem(x, x);
    storage_1.removeItem(x);
    return true;
  } catch (e) {
    return false;
  }
};

var storageType = "cookie";

if (!isLocal() && !isInElectron() && cookieDomain) {
  storageType = "cookie";
} else if (storageAvailable("localStorage")) {
  storageType = "local";
} else {
  storageType = "memory";
}

var memoryStorage = new MemoryStorage();
var customStorage =
  storageType === "local" ? window.localStorage : memoryStorage;
var storage = {
  getItem: function (key) {
    var itemValue = customStorage.getItem(key) || "";

    try {
      var pItemValue = JSON.parse(itemValue);
      return pItemValue.expiredAt > Date.now() ? pItemValue.value : null;
    } catch (error) {
      return null;
    }
  },
  setItem: function (key, value, end) {
    var expiredAt = end
      ? new Date(+Date.now() + end).getTime()
      : new Date(9999, 12).getTime();
    customStorage.setItem(
      key,
      JSON.stringify({
        value: value,
        expiredAt: expiredAt,
      })
    );
  },
  removeItem: function (key) {
    customStorage.removeItem(key);
  },
  hasItem: function (key) {
    return key && this.getKeys().indexOf(key) !== -1;
  },
  getKeys: function () {
    var keys = [];
    for (var i = 0; i < customStorage.length; i++) {
      if (storageType === "local") {
        keys.push(customStorage.key(i));
      } else {
        keys.push(customStorage.getKeys(i));
      }
    }
    return keys;
  },
};
var grCookie = {
  getItem: function (key) {
    return ["local", "memory"].indexOf(storageType) > -1
      ? storage.getItem(key)
      : docCookies.getItem(key);
  },
  hasItem: function (key) {
    return ["local", "memory"].indexOf(storageType) > -1
      ? storage.hasItem(key)
      : docCookies.hasItem(key);
  },
  getKeys: function () {
    return ["local", "memory"].indexOf(storageType) > -1
      ? storage.getKeys()
      : docCookies.getKeys();
  },
  setItem: function (sKey, sValue, vEnd) {
    ["local", "memory"].indexOf(storageType) > -1
      ? storage.setItem(sKey, sValue, vEnd)
      : docCookies.setItem(sKey, sValue, vEnd);
  },
  removeItem: function (sKey, sPath) {
    ["local", "memory"].indexOf(storageType) > -1
      ? storage.removeItem(sKey)
      : docCookies.removeItem(sKey, sPath);
  },
};

module.exports = grCookie;
