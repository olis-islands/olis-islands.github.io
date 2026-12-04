// Oli's Islands QA reports (docs/specs/qa-automation.md, D31).
// Bound to the QA sheet; deploy as a web app: Execute as "Me", Who has access "Anyone".
// Setup: Project settings > Script properties > QA_TOKEN = the same value as the build setting VITE_QA_REPORT_TOKEN.
// It adds one row to the "Reports" tab (columns A to G) and does nothing else. The routine's columns (H to K) are never written here.

var MAX_TEXT = 500
var MAX_PER_HOUR = 60
var FIELDS = ['key', 'question_id', 'text', 'device', 'screen', 'app_version']

/** Reports are plain text: a value that would run as a formula gets a leading apostrophe. */
function sanitizeCell(value) {
  var s = String(value)
  return /^[=+\-@]/.test(s) ? "'" + s : s
}

/** Returns an error string, or '' when the report may be stored. `knownKeys` is Tests column A. */
function validateReport(report, expectedToken, knownKeys) {
  if (!report || typeof report !== 'object') return 'not an object'
  if (!expectedToken || report.token !== expectedToken) return 'bad token'
  for (var i = 0; i < FIELDS.length; i++) {
    var v = report[FIELDS[i]]
    if (typeof v !== 'string' || v.trim() === '') return 'missing ' + FIELDS[i]
  }
  if (report.text.length > MAX_TEXT) return 'text too long'
  if (report.question_id.length > 200 || report.device.length > 100 || report.screen.length > 40 || report.app_version.length > 60) return 'field too long'
  if (knownKeys.indexOf(report.key) === -1) return 'unknown key'
  if (report.question_id.indexOf(report.key + '#') !== 0) return 'question_id does not match key'
  return ''
}

function doPost(e) {
  var lock = LockService.getScriptLock()
  lock.waitLock(10000)
  try {
    var report
    try { report = JSON.parse(e.postData.contents) } catch (err) { return reply('bad json') }
    var ss = SpreadsheetApp.getActiveSpreadsheet()
    var props = PropertiesService.getScriptProperties()
    var tests = ss.getSheetByName('Tests')
    var keys = tests.getRange(2, 1, Math.max(tests.getLastRow() - 1, 1), 1).getValues().map(function (r) { return String(r[0]) })
    var problem = validateReport(report, props.getProperty('QA_TOKEN'), keys)
    if (problem) return reply('rejected: ' + problem)

    var hour = Utilities.formatDate(new Date(), 'UTC', 'yyyyMMddHH')
    var count = Number(props.getProperty('count:' + hour) || 0) + 1
    props.setProperty('count:' + hour, String(count))
    var reports = ss.getSheetByName('Reports')
    var now = new Date().toISOString()
    if (count > MAX_PER_HOUR) {
      if (!props.getProperty('logged:' + hour)) {
        props.setProperty('logged:' + hour, '1')
        reports.appendRow([now, '(rate limit)', '', 'Report limit reached this hour; later reports were dropped.', '', '', ''])
      }
      return reply('rate limit')
    }
    reports.appendRow([now].concat(FIELDS.map(function (f) { return sanitizeCell(report[f]) })))
    return reply('ok')
  } finally {
    lock.releaseLock()
  }
}

function reply(text) {
  return ContentService.createTextOutput(text)
}
