using Toybox.Application as App;
using Toybox.WatchUi as Ui;
using Toybox.System;
using Toybox.Communications;
using Toybox.Lang;

class GarminTodotxtWidgetApp extends App.AppBase {
  function initialize() {
    AppBase.initialize();
  }

  function onStart(state) {
    makeRequest();
  }

  function onStop(state) {}

  function getInitialView() {
    var view = new GarminTodotxtWidgetView([]);
    return [view, new GarminTodotxtWidgetDelegate(view)];
  }

  function onReceive(responseCode as Lang.Number, data as Lang.Dictionary or Lang.String or Null) as Void {
    // Expecting data to be an array of objects with 'id' and 'todo'
    var todos = [];
    if (data != null) {
      // Handle if data is an array directly or wrapped in a dictionary
      var dataArray = data;
      if (data instanceof Lang.Dictionary) {
        // If wrapped, try to extract the array
        dataArray = data.get("items");
        if (dataArray == null) {
          dataArray = data;
        }
      }

      if (dataArray instanceof Lang.Array && dataArray.size() > 0) {
        for (var i = 0; i < dataArray.size(); ++i) {
          var item = dataArray[i];
          if (item instanceof Lang.Dictionary) {
            var todoPrefix = "";

            var context = item.get("context");
            if (context != null) {
              todoPrefix += context + " ";
            }

            var project = item.get("project");
            if (project != null) {
              todoPrefix += project + " ";
            }

            todos.add(todoPrefix + item.get("todo"));
          }
        }
      }
    }
    var view = new GarminTodotxtWidgetView(todos);
    Ui.switchToView(
      view,
      new GarminTodotxtWidgetDelegate(view),
      Ui.SLIDE_IMMEDIATE
    );
  }

  function makeRequest() {
    var apiEndpoint = App.Properties.getValue("apiEndpoint");
    var apiKey = App.Properties.getValue("apiKey");

    var params = null;
    var options = {
      :method => Communications.HTTP_REQUEST_METHOD_GET,
      :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON,
      :headers => { "X-API-Key" => apiKey },
    };

    Communications.makeWebRequest(
      apiEndpoint,
      params,
      options,
      method(:onReceive)
    );
  }
}
