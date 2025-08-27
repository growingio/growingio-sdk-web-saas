TreeMirrorClient = require('../../core/vendor/tree-mirror');

TreeMirrorClient.Client.prototype.impressElement = function(element) {
  var children = [];
  for (var child = element.firstChild; child; child = child.nextSibling) {
    var d = this.serializeNode(child);
    if (d !== null) {
      children.push(d);
    }
  }
  this.mirror.initialize(children);
};

TreeMirrorClient.Client.prototype.appendDataAttrs = function (data, elm) {
  if (this.snapshoting && elm.getBoundingClientRect) {
    var rect = elm.getBoundingClientRect();
    data.ex = rect.left;
    data.ey = rect.top;
    data.ew = rect.width;
    data.eh = rect.height;
  }
}

module.exports = TreeMirrorClient
