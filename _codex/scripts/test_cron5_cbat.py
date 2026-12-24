"""Run isolated CF2025 regression checks for the Business history and the News importer."""
import ast
import json
import pathlib
import re
import shlex
import subprocess

ROOT = pathlib.Path(__file__).resolve().parents[2]
TESTS = ROOT / "_codex/tests/cron-jobs"
news = (ROOT.parent / "News/admin/importer_cbat_corridaderua.cfm").read_text(encoding="utf-8-sig")
home = (ROOT / "administracao/cron-jobs/home.cfm").read_text(encoding="utf-8-sig")
service = (ROOT / "includes/backend/cron_jobs_service.cfm").read_text(encoding="utf-8-sig")


def function(source, name):
    return re.search(r"^function " + name + r"\([\s\S]*?^}", source, re.M).group()


# Only the failure branch runs. An unexpected fall-through fails before any writes.
start = news.index("if (!detailFetch.success)")
failure = news[start:news.index("detailsRead++;", start)]
response = news[news.index("if (isApiExecution) {", news.index("fatalErrorMessage = errorMessage;")):]
response = response[:response.index("} else {\n    sourceDesk")] + "}"
simulation = """
function simulateDetailFailure(required any db, required struct feedItem, numeric status=403,
                               numeric detailsRead=1, boolean reimportMode=false, string importMode="latest") {
    var detailFetch = {success=false, status_code=arguments.status, error_message="HTTP " & arguments.status};
    var targetContentTypeId = 7;
    var fixedSourceName = "CBAt";
    var isApiExecution = true;
    var summary = {errors=0, skipped=0, created=0, updated=0, processed=1+arguments.detailsRead, pages=1};
    var results = [];
    var preservedTitles = [];
    var outOfScopeCount = 0;
    var fatalErrorMessage = "";
    for (var i=1; i LTE 1; i++) {
        """ + failure + """
        throw(message="A failed fetch must stop before content or media writes.");
    }
    """ + response + """
    return request.cbatImporterResponse;
}
"""
names = ["textOrFallback", "decodeHtmlEntities", "stripHtmlTags", "buildImportSourceKey", "hasPublishedCbatCopy"]
names += ["buildSourceHash", "comparableCbatHtml", "onlyCbatEmailMarkupChanged"]
checks = home.split("</cfscript>", 1)[0] + "</cfscript>\n"
checks += (TESTS / "history-summary.cfm").read_text()
checks += "<cfscript>\n" + "\n".join(function(news, name) for name in names)
checks += "\n" + function(service, "cronJobsResponsePreview") + "\n" + simulation + "</cfscript>\n"
checks += (TESTS / "cbat-403.cfm").read_text()
checks += """<cfscript>
outcome = simulateDetailFailure(fixtureDb, sample);
outcome.results[1].message = repeatString("a",4500);
preview = cronJobsBuildFriendlySummary(cronJobsResponsePreview(serializeJSON(outcome)));
checkCbat(find("403",preview.message) AND find("Teste",preview.message) AND !arrayLen(preview.errors),
    "The cron history must retain the warning after compaction.");
writeOutput("CRON5_SOURCE_PASSED " & serializeJSON({history=cronHistoryChecks, importer=cbatChecks}));
</cfscript>"""

# Reuse the existing localhost-only test runner. No application settings are loaded.
tree = ast.parse((ROOT / "_codex/scripts/test_user_acquisition_native.py").read_text())
remote = next(ast.literal_eval(node.value) for node in tree.body if isinstance(node, ast.Assign)
              and any(isinstance(t, ast.Name) and t.id == "REMOTE" for t in node.targets))
remote = remote.replace("user_acquisition_", "cron5_").replace("USER_ACQUISITION_", "CRON5_")
remote = remote.replace("business-user-acquisition-test-", "business-cron5-test-")
payload = {"mode": "source", "tests/source.cfm": checks}
run = subprocess.run(["ssh", "-o", "BatchMode=yes", "-o", "StrictHostKeyChecking=yes", "-o", "ConnectTimeout=12",
                      "rr-prod", "python3 -c " + shlex.quote(remote)],
                     input=json.dumps(payload), capture_output=True, text=True, timeout=75)
if run.returncode:
    raise SystemExit(run.stderr[-800:])
result = json.loads(run.stdout)
print(json.dumps(result, ensure_ascii=False))
raise SystemExit(0 if result["ok"] and result["stage_removed"] else 1)
