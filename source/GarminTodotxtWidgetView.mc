using Toybox.WatchUi as Ui;
using Toybox.System;
using Toybox.Lang;
using Toybox.Graphics;

class GarminTodotxtWidgetView extends Ui.View {
  var _todos;
  var _maxCharsPerLine = 20;
  var _rows = 7;

  function initialize(todos) {
    View.initialize();
    _todos = todos;
  }

  function wordWrapByWords(text, maxLen) {
    var words = [];
    var s = text;
    while (s.length() > 0) {
      var chars = s.toCharArray() as Lang.Array;
      var splitIndex = -1;
      var spaceChar = " ".toCharArray()[0] as Lang.Char;
      for (var i = 0; i < chars.size(); i++) {
        if (chars[i].equals(spaceChar)) {
          splitIndex = i;
          break;
        }
      }
      if (splitIndex == -1) {
        words.add(s);
        break;
      } else {
        words.add(s.substring(0, splitIndex));
        s = s.substring(splitIndex + 1, s.length());
      }
    }
    var lines = [];
    var currentLine = "";
    for (var i = 0; i < words.size(); ++i) {
      var word = words[i] as Lang.String;
      if (currentLine.length() == 0) {
        currentLine = word;
      } else if (currentLine.length() + 1 + word.length() <= maxLen) {
        currentLine += " " + word;
      } else {
        lines.add(currentLine);
        currentLine = word;
      }
    }
    if (currentLine.length() > 0) {
      lines.add(currentLine);
    }
    return lines;
  }

  function onLayout(dc) {
    setLayout(Rez.Layouts.MainLayout(dc));
    var allLines = [];
    for (var i = 0; i < _todos.size(); ++i) {
      var todo = _todos[i] as Lang.String;
      var wrapped = wordWrapByWords("- " + todo, _maxCharsPerLine);
      for (var j = 0; j < wrapped.size(); ++j) {
        allLines.add(wrapped[j] as Lang.String);
      }
    }

    // Set up to max rows defined in layout
    for (var row = 1; row <= _rows; ++row) {
      var text = row - 1 < allLines.size() ? allLines[row - 1] : "";
      var label = View.findDrawableById("row" + row) as Ui.Text;
      if (label != null) {
        label.setText(text);
      }
    }
  }

  function onShow() {}

  function onUpdate(dc) {
    View.onUpdate(dc);
  }

  function onHide() {}
}
