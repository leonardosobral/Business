<cfscript>
function checkNotice(required boolean yes,required string condition) {
    if (!yes) throw(message="Event notice: " & condition);
    checks++;
}
svc=new services.EventStartNotice();
checks=0;
sample={id_evento="101",id_evento_percurso="1011",first_day="2027-01-05",last_day="2027-01-05",race_day="2027-01-05",listed_time="07:00",url_hotsite="https://corrida.example/"};
post={notice_checked="1",notice_status="confirmed",notice_url="https://corrida.example/comunicado",notice_time="06:45",notice_place="Portão Sul",
      notice_previous_place="Portão Norte",notice_route="https://www.google.com/maps/dir/?api=1&destination=Rio",
      notice_kit_place="Arena",notice_kit_window="Das 10h às 17h",notice_kit_until="2027-01-04T17:00"};
civil=createDateTime(2027,1,1,12,0,0);
item=svc.buildDocument(post,sample,civil);
checkNotice(item.startTime=="06:45" && item.previousTime=="07:00" && item.place=="Portão Sul","changed start");
checkNotice(item.kitUntil=="2027-01-04 17:00" && len(item.route),"kit and map");
checkNotice(item.validUntil=="2027-01-08 12:00" && item.reviewed=="2027-01-01 12:00","seven days");
checkNotice(item.officialHost=="corrida.example" && item.eventId=="101" && item.courseId=="1011","bound values");
copy=duplicate(post);
copy.notice_time="00:30";
checkNotice(compare(svc.buildDocument(copy,sample,civil).startTime,"00:30")==0,"valid 00:30");
copy.notice_status="pending";
pending=svc.buildDocument(copy,sample,civil);
checkNotice(pending.url==post.notice_url && !len(pending.kitPlace & pending.kitUntil & pending.kitWindow & pending.startTime & pending.place & pending.previousPlace & pending.previousTime & pending.route),"pending removes stale instructions");
for (change in [
    {notice_url="https://other.example/aviso"},{notice_url="https://corrida.example@other.example/"},
    {notice_url="http://corrida.example/aviso"},{notice_url="https://corrida.example/login/"},
    {notice_url="https://corrida.example/%2e%2e/old"},{notice_time="24:00"},{notice_time="00:00"},
    {notice_place=""},{notice_place="<script>"},{notice_place=repeatString("a",221)},
    {notice_kit_until="2027-01-06T12:00"},{notice_kit_place=""},{notice_kit_until="2027-01-01T12:00"},
    {notice_kit_until="2027-01-06"},{notice_route="https://www.google.com/maps/search/Portao"},
    {notice_route="https://www.google.com/maps/place/../login/"},{notice_route="https://other.example/maps/dir/x"},
    {notice_checked=""},{notice_status="other"},{notice_time=["09:00","07:00"]}
]) {
    copy=duplicate(post);
    structAppend(copy,change,true);
    refused=false;
    try {svc.buildDocument(copy,sample,civil);} catch(EventStartNotice.Validation expected) {refused=true;}
    checkNotice(refused,"invalid " & structKeyList(change));
}
writeOutput("EVENT_START_NOTICE_PASS " & checks);
</cfscript>
