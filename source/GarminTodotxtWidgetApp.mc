using Toybox.Application as App;
using Toybox.WatchUi as Ui;
using Toybox.System;
using Toybox.Communications;
using Toybox.Lang;
using Toybox.Timer;

class GarminTodotxtWidgetApp extends App.AppBase {
  var _requestTimer = null;
  var _retryCount = 0;
  var _maxRetries = 3;
  var _requestPending = false;

  function initialize() {
    AppBase.initialize();
  }

  function onStart(state) {
    // Delay the initial request slightly to ensure the app context is fully
    // initialized. On firmware 14.14+, immediate requests in onStart() may
    // have their callbacks dropped due to lifecycle timing changes.
    _requestTimer = new Timer.Timer();
    _requestTimer.start(method(:makeRequest), 500, false);
  }

  function onStop(state) {
    if (_requestTimer != null) {
      _requestTimer.stop();
      _requestTimer = null;
    }
  }

  function getInitialView() {
    var view = new GarminTodotxtWidgetView([]);
    return [view, new GarminTodotxtWidgetDelegate(view)];
  }

  function onReceive(responseCode as Lang.Number, data as Lang.Dictionary or Lang.String or Null) as Void {
    _requestPending = false;

    // Log response for debugging
    System.println("onReceive: responseCode=" + responseCode);

    if (responseCode != 200) {
      System.println("Request failed with code: " + responseCode);
      // Retry on transient failures
      if (_retryCount < _maxRetries && (responseCode == -300 || responseCode == -1001 || responseCode == -104)) {
        _retryCount++;
        System.println("Retrying request, attempt " + _retryCount);
        _requestTimer = new Timer.Timer();
        _requestTimer.start(method(:makeRequest), 2000 * _retryCount, false);
        return;
      }
      // Show error state
      var view = new GarminTodotxtWidgetView(["Error: " + responseCode]);
      Ui.switchToView(
        view,
        new GarminTodotxtWidgetDelegate(view),
        Ui.SLIDE_IMMEDIATE
      );
      return;
    }

    _retryCount = 0;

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

    if (todos.size() == 0) {
      todos.add("No items");
    }

    var view = new GarminTodotxtWidgetView(todos);
    Ui.switchToView(
      view,
      new GarminTodotxtWidgetDelegate(view),
      Ui.SLIDE_IMMEDIATE
    );
  }

  function makeRequest() as Void {
    if (_requestPending) {
      System.println("Request already pending, skipping");
      return;
    }

    var apiEndpoint = App.Properties.getValue("apiEndpoint");
    var apiKey = App.Properties.getValue("apiKey");

    if (apiEndpoint == null || apiEndpoint.length() == 0) {
      System.println("Error: apiEndpoint not configured");
      return;
    }

    _requestPending = true;
    System.println("Making request to: " + apiEndpoint);

    var params = {};
    var options = {
      :method => Communications.HTTP_REQUEST_METHOD_GET,
      :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON,
      :headers => {
        "X-API-Key" => apiKey,
        "Accept" => "application/json"
      },
    };

    Communications.makeWebRequest(
      apiEndpoint,
      params,
      options,
      method(:onReceive)
    );
  }
}
