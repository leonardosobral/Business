component output=false {
    public void function record(required string eventName, required string userAgent) {
        if (compare(arguments.eventName, "login_success") != 0
            && compare(arguments.eventName, "request_sent") != 0) return;

        var agent = left(arguments.userAgent, 512);
        var device = "unknown";
        if (reFindNoCase("iPad|Tablet", agent)
            || (findNoCase("Android", agent) && !findNoCase("Mobile", agent))) {
            device = "tablet";
        } else if (reFindNoCase("Mobile|iPhone|iPod|Windows Phone", agent)) {
            device = "mobile";
        } else if (reFindNoCase("Windows NT|Macintosh|X11|CrOS", agent)) {
            device = "desktop";
        }
        writeLog(file="runpro_access", type="information",
            text="event=" & arguments.eventName & " device=" & device);
    }
}
