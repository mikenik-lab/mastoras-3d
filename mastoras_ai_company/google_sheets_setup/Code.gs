/**
 * Help Home — Δωρεάν σύνδεση με Google Sheet (Ερωτήσεις χρηστών)
 *
 * Τρόπος χρήσης:
 * 1. Άνοιξε https://sheets.new (νέο Google Sheet).
 * 2. Μενού: Επεκτάσεις (Extensions) → Apps Script.
 * 3. Σβήσε ό,τι υπάρχει, επικόλλησε αυτόν τον κώδικα και πάτα Αποθήκευση (Save).
 * 4. Πάτα Ανάπτυξη (Deploy) → Νέα ανάπτυξη (New deployment) → Εφαρμογή web (Web app):
 *    - Εκτέλεση ως: Εγώ (Me)
 *    - Ποιος έχει πρόσβαση: Οποιοσδήποτε (Anyone)
 * 5. Αντέγραψε το URL (.../exec) και στείλ' το στο Help Home για σύνδεση!
 *
 * Δεν αποθηκεύονται ονόματα, τηλέφωνα ή διευθύνσεις IP — μόνο το κείμενο της ερώτησης.
 */

const SHEET_NAME = 'HelpHomeQuestions';
const HEADERS = [
  'createdAt',
  'id',
  'text',
  'issueId',
  'issueTitle',
  'wasUnknown',
  'isHighRisk',
];

function getOrCreateSheet_() {
  const ss = SpreadsheetApp.getActiveSpreadsheet();
  let sheet = ss.getSheetByName(SHEET_NAME);
  if (!sheet) {
    sheet = ss.insertSheet(SHEET_NAME);
    sheet.appendRow(HEADERS);
    sheet.setFrozenRows(1);
  } else if (sheet.getLastRow() === 0) {
    sheet.appendRow(HEADERS);
    sheet.setFrozenRows(1);
  }
  return sheet;
}

function doPost(e) {
  try {
    const raw = (e && e.postData && e.postData.contents) ? e.postData.contents : '{}';
    const data = JSON.parse(raw);
    const text = String(data.text || '').trim();
    if (!text) {
      return ContentService
        .createTextOutput(JSON.stringify({ ok: false, error: 'empty_text' }))
        .setMimeType(ContentService.MimeType.JSON);
    }

    const sheet = getOrCreateSheet_();
    sheet.appendRow([
      String(data.createdAt || new Date().toISOString()),
      String(data.id || Utilities.getUuid()),
      text.slice(0, 500),
      String(data.issueId || ''),
      String(data.issueTitle || ''),
      Boolean(data.wasUnknown),
      Boolean(data.isHighRisk),
    ]);

    return ContentService
      .createTextOutput(JSON.stringify({ ok: true }))
      .setMimeType(ContentService.MimeType.JSON);
  } catch (err) {
    return ContentService
      .createTextOutput(JSON.stringify({ ok: false, error: String(err) }))
      .setMimeType(ContentService.MimeType.JSON);
  }
}

function doGet() {
  const sheet = getOrCreateSheet_();
  const rows = sheet.getDataRange().getValues();
  if (rows.length <= 1) {
    return ContentService
      .createTextOutput('[]')
      .setMimeType(ContentService.MimeType.JSON);
  }

  const out = [];
  for (let i = 1; i < rows.length; i++) {
    const r = rows[i];
    const text = String(r[2] || '').trim();
    if (!text) continue;
    out.push({
      createdAt: String(r[0] || ''),
      id: String(r[1] || ''),
      text: text,
      issueId: String(r[3] || ''),
      issueTitle: String(r[4] || ''),
      wasUnknown: r[5] === true || String(r[5]).toLowerCase() === 'true',
      isHighRisk: r[6] === true || String(r[6]).toLowerCase() === 'true',
    });
  }

  return ContentService
    .createTextOutput(JSON.stringify(out))
    .setMimeType(ContentService.MimeType.JSON);
}
