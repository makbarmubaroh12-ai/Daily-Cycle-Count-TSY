/**
 * Google Apps Script Backend for Daily Cycle Count Mobile App
 *
 * Cara Setup:
 * 1. Buka Google Sheets baru (atau yang sudah ada).
 * 2. Klik menu: Extensions > Apps Script.
 * 3. Hapus kode default, lalu paste seluruh kode ini.
 * 4. Simpan (Ctrl+S / Cmd+S).
 * 5. Jalankan fungsi `setupTemplateSheets` sekali dari editor Apps Script
 *    untuk membuat sheet `Master_Items` dan `Cycle_Count_Logs` beserta contoh data.
 * 6. Klik Deploy > New deployment > Type: Web app.
 *    - Execute as: Me
 *    - Who has access: Anyone (atau Anyone with Google account jika pakai auth khusus)
 * 7. Copy Web App URL dan tempelkan ke menu Settings di aplikasi Flutter.
 */

const SHEET_MASTER = 'Master_Items';
const SHEET_LOGS = 'Cycle_Count_Logs';

// Opsional: isi dengan token rahasia jika ingin membatasi akses API.
// Harus sama dengan API Key di menu Settings aplikasi mobile (kosongkan jika tidak dipakai).
const API_SECRET = '';

/**
 * Jalankan fungsi ini SEKALI secara manual di Apps Script Editor
 * untuk membuat struktur kolom dan data sampel awal.
 */
function setupTemplateSheets() {
  const ss = SpreadsheetApp.getActiveSpreadsheet();

  // 1. Setup Master_Items
  let masterSheet = ss.getSheetByName(SHEET_MASTER);
  if (!masterSheet) {
    masterSheet = ss.insertSheet(SHEET_MASTER);
  }

  const masterHeaders = [
    'SKU',
    'Barcode',
    'Item Name',
    'Category',
    'Zone',
    'Bin / Rack',
    'UoM',
    'System Qty',
    'Cycle Schedule',
    'Last Counted At',
    'Last Count Qty',
    'Last Variance',
    'Last Counter'
  ];

  if (masterSheet.getLastRow() === 0) {
    masterSheet.getRange(1, 1, 1, masterHeaders.length).setValues([masterHeaders]);
    masterSheet.getRange(1, 1, 1, masterHeaders.length)
      .setBackground('#0F766E')
      .setFontColor('#FFFFFF')
      .setFontWeight('bold');
    masterSheet.setFrozenRows(1);

    const sampleRows = [
      ['SKU-001', '8991002101011', 'Baut Hex M8 x 30mm', 'Fastener', 'Zone A', 'A-01-01', 'PCS', 150, 'Daily', '', '', '', ''],
      ['SKU-002', '8991002101028', 'Mur M8 Stainless', 'Fastener', 'Zone A', 'A-01-02', 'PCS', 200, 'Daily', '', '', '', ''],
      ['SKU-003', '8991002102018', 'Kardus Packing 40x30x20', 'Packaging', 'Zone B', 'B-02-01', 'PCS', 75, 'Daily', '', '', '', ''],
      ['SKU-004', '8991002102025', 'Lakban Bening 48mm', 'Packaging', 'Zone B', 'B-02-03', 'ROLL', 48, 'Daily', '', '', '', ''],
      ['SKU-005', '8991002103015', 'Sarung Tangan Safety', 'Safety', 'Zone C', 'C-01-04', 'PAIR', 30, 'Daily', '', '', '', ''],
      ['SKU-006', '8991002103022', 'Helm Proyek Putih', 'Safety', 'Zone C', 'C-01-05', 'PCS', 12, 'Daily', '', '', '', '']
    ];
    masterSheet.getRange(2, 1, sampleRows.length, masterHeaders.length).setValues(sampleRows);
    masterSheet.autoResizeColumns(1, masterHeaders.length);
  }

  // 2. Setup Cycle_Count_Logs
  let logSheet = ss.getSheetByName(SHEET_LOGS);
  if (!logSheet) {
    logSheet = ss.insertSheet(SHEET_LOGS);
  }

  const logHeaders = [
    'Sync ID',
    'Counted At',
    'Count Date',
    'SKU',
    'Barcode',
    'Item Name',
    'Zone',
    'Bin / Rack',
    'UoM',
    'System Qty',
    'Physical Qty',
    'Variance',
    'Status',
    'Variance Reason',
    'Notes',
    'Counter Name',
    'Synced At'
  ];

  if (logSheet.getLastRow() === 0) {
    logSheet.getRange(1, 1, 1, logHeaders.length).setValues([logHeaders]);
    logSheet.getRange(1, 1, 1, logHeaders.length)
      .setBackground('#1E293B')
      .setFontColor('#FFFFFF')
      .setFontWeight('bold');
    logSheet.setFrozenRows(1);
    logSheet.autoResizeColumns(1, logHeaders.length);
  }
}

/**
 * HTTP GET Handler:
 * - ?action=ping
 * - ?action=getItems
 * - ?action=getLogs&limit=100
 */
function doGet(e) {
  try {
    const params = (e && e.parameter) || {};
    if (!isAuthorized(params.key)) {
      return jsonResponse({ ok: false, error: 'Unauthorized: invalid API key' });
    }

    const action = params.action || 'getItems';

    if (action === 'ping') {
      const ss = SpreadsheetApp.getActiveSpreadsheet();
      const master = ss.getSheetByName(SHEET_MASTER);
      const count = master ? Math.max(0, master.getLastRow() - 1) : 0;
      return jsonResponse({
        ok: true,
        spreadsheetName: ss.getName(),
        itemCount: count,
        serverTime: new Date().toISOString()
      });
    }

    if (action === 'getItems') {
      return jsonResponse(getMasterItems());
    }

    if (action === 'getLogs') {
      const limit = parseInt(params.limit || '100', 10);
      return jsonResponse(getCycleLogs(limit));
    }

    return jsonResponse({ ok: false, error: 'Unknown action: ' + action });
  } catch (err) {
    return jsonResponse({ ok: false, error: err.toString() });
  }
}

/**
 * HTTP POST Handler:
 * Payload JSON:
 * {
 *   "key": "...",
 *   "action": "submitCounts",
 *   "records": [
 *     {
 *       "syncId": "uuid-...",
 *       "countedAt": "2026-12-07T10:15:00.000Z",
 *       "countDate": "2026-12-07",
 *       "sku": "SKU-001",
 *       "barcode": "8991002101011",
 *       "itemName": "Baut Hex M8 x 30mm",
 *       "zone": "Zone A",
 *       "binLocation": "A-01-01",
 *       "uom": "PCS",
 *       "systemQty": 150,
 *       "physicalQty": 148,
 *       "variance": -2,
 *       "status": "SHORTAGE",
 *       "varianceReason": "Barang Rusak / Expired",
 *       "notes": "2 pcs berkarat",
 *       "counterName": "Budi"
 *     }
 *   ]
 * }
 */
function doPost(e) {
  const lock = LockService.getScriptLock();
  lock.waitLock(20000);

  try {
    const rawBody = e && e.postData && e.postData.contents ? e.postData.contents : '{}';
    const body = JSON.parse(rawBody);

    if (!isAuthorized(body.key)) {
      return jsonResponse({ ok: false, error: 'Unauthorized: invalid API key' });
    }

    const action = body.action || 'submitCounts';
    if (action === 'submitCounts') {
      const records = Array.isArray(body.records) ? body.records : [];
      return jsonResponse(appendCycleCounts(records));
    }

    return jsonResponse({ ok: false, error: 'Unknown action: ' + action });
  } catch (err) {
    return jsonResponse({ ok: false, error: err.toString() });
  } finally {
    lock.releaseLock();
  }
}

function getMasterItems() {
  const ss = SpreadsheetApp.getActiveSpreadsheet();
  const sheet = ss.getSheetByName(SHEET_MASTER);
  if (!sheet) {
    return {
      ok: false,
      error: 'Sheet "' + SHEET_MASTER + '" belum ada. Jalankan setupTemplateSheets() terlebih dahulu.'
    };
  }

  const lastRow = sheet.getLastRow();
  if (lastRow < 2) {
    return { ok: true, items: [], updatedAt: new Date().toISOString() };
  }

  const values = sheet.getRange(2, 1, lastRow - 1, 13).getValues();
  const items = [];

  for (let i = 0; i < values.length; i++) {
    const row = values[i];
    const sku = String(row[0] || '').trim();
    const name = String(row[2] || '').trim();
    if (!sku && !name) continue;

    items.push({
      sku: sku,
      barcode: String(row[1] || '').trim(),
      itemName: name,
      category: String(row[3] || '').trim(),
      zone: String(row[4] || '').trim(),
      binLocation: String(row[5] || '').trim(),
      uom: String(row[6] || 'PCS').trim(),
      systemQty: Number(row[7] || 0),
      cycleSchedule: String(row[8] || 'Daily').trim(),
      lastCountedAt: formatCellDate(row[9]),
      lastCountQty: row[10] === '' || row[10] === null ? null : Number(row[10]),
      lastVariance: row[11] === '' || row[11] === null ? null : Number(row[11]),
      lastCounter: String(row[12] || '').trim()
    });
  }

  return {
    ok: true,
    items: items,
    updatedAt: new Date().toISOString()
  };
}

function getCycleLogs(limit) {
  const ss = SpreadsheetApp.getActiveSpreadsheet();
  const sheet = ss.getSheetByName(SHEET_LOGS);
  if (!sheet || sheet.getLastRow() < 2) {
    return { ok: true, logs: [] };
  }

  const lastRow = sheet.getLastRow();
  const total = lastRow - 1;
  const take = Math.min(total, Math.max(1, limit || 100));
  const startRow = lastRow - take + 1;

  const values = sheet.getRange(startRow, 1, take, 17).getValues();
  const logs = [];
  for (let i = values.length - 1; i >= 0; i--) {
    const r = values[i];
    logs.push({
      syncId: String(r[0] || ''),
      countedAt: formatCellDate(r[1]),
      countDate: formatCellDate(r[2]),
      sku: String(r[3] || ''),
      barcode: String(r[4] || ''),
      itemName: String(r[5] || ''),
      zone: String(r[6] || ''),
      binLocation: String(r[7] || ''),
      uom: String(r[8] || ''),
      systemQty: Number(r[9] || 0),
      physicalQty: Number(r[10] || 0),
      variance: Number(r[11] || 0),
      status: String(r[12] || ''),
      varianceReason: String(r[13] || ''),
      notes: String(r[14] || ''),
      counterName: String(r[15] || ''),
      syncedAt: formatCellDate(r[16])
    });
  }

  return { ok: true, logs: logs };
}

function appendCycleCounts(records) {
  const ss = SpreadsheetApp.getActiveSpreadsheet();
  const logSheet = ss.getSheetByName(SHEET_LOGS);
  const masterSheet = ss.getSheetByName(SHEET_MASTER);

  if (!logSheet || !masterSheet) {
    return {
      ok: false,
      error: 'Sheet Master_Items atau Cycle_Count_Logs belum ada. Jalankan setupTemplateSheets().'
    };
  }

  if (!records.length) {
    return { ok: true, syncedIds: [], insertedCount: 0, skippedDuplicates: 0 };
  }

  // Kumpulkan Sync ID yang sudah ada untuk mencegah duplikasi saat retry offline
  const existingSyncIds = new Set();
  const logLastRow = logSheet.getLastRow();
  if (logLastRow >= 2) {
    const idValues = logSheet.getRange(2, 1, logLastRow - 1, 1).getValues();
    for (let i = 0; i < idValues.length; i++) {
      const id = String(idValues[i][0] || '').trim();
      if (id) existingSyncIds.add(id);
    }
  }

  // Petakan SKU -> row index di Master_Items
  const skuRowMap = {};
  const masterLastRow = masterSheet.getLastRow();
  if (masterLastRow >= 2) {
    const skuValues = masterSheet.getRange(2, 1, masterLastRow - 1, 1).getValues();
    for (let i = 0; i < skuValues.length; i++) {
      const sku = String(skuValues[i][0] || '').trim().toUpperCase();
      if (sku) skuRowMap[sku] = i + 2;
    }
  }

  const nowIso = new Date().toISOString();
  const rowsToAppend = [];
  const syncedIds = [];
  let skippedDuplicates = 0;

  for (let i = 0; i < records.length; i++) {
    const rec = records[i];
    const syncId = String(rec.syncId || '').trim();
    if (!syncId) continue;

    syncedIds.push(syncId);
    if (existingSyncIds.has(syncId)) {
      skippedDuplicates++;
      continue;
    }
    existingSyncIds.add(syncId);

    const systemQty = Number(rec.systemQty || 0);
    const physicalQty = Number(rec.physicalQty || 0);
    const variance = physicalQty - systemQty;
    const status = variance === 0 ? 'MATCH' : (variance > 0 ? 'SURPLUS' : 'SHORTAGE');

    rowsToAppend.push([
      syncId,
      rec.countedAt || nowIso,
      rec.countDate || nowIso.slice(0, 10),
      rec.sku || '',
      rec.barcode || '',
      rec.itemName || '',
      rec.zone || '',
      rec.binLocation || '',
      rec.uom || 'PCS',
      systemQty,
      physicalQty,
      variance,
      status,
      rec.varianceReason || '-',
      rec.notes || '',
      rec.counterName || '',
      nowIso
    ]);

    // Update ringkasan terakhir pada Master_Items (kolom J..M)
    const skuKey = String(rec.sku || '').trim().toUpperCase();
    const targetRow = skuRowMap[skuKey];
    if (targetRow) {
      masterSheet.getRange(targetRow, 10, 1, 4).setValues([[
        rec.countedAt || nowIso,
        physicalQty,
        variance,
        rec.counterName || ''
      ]]);
    }
  }

  if (rowsToAppend.length > 0) {
    const startRow = logSheet.getLastRow() + 1;
    logSheet.getRange(startRow, 1, rowsToAppend.length, 17).setValues(rowsToAppend);
  }

  return {
    ok: true,
    syncedIds: syncedIds,
    insertedCount: rowsToAppend.length,
    skippedDuplicates: skippedDuplicates,
    serverTime: nowIso
  };
}

function isAuthorized(key) {
  if (!API_SECRET) return true;
  return String(key || '') === API_SECRET;
}

function formatCellDate(val) {
  if (!val) return '';
  if (val instanceof Date) return val.toISOString();
  return String(val);
}

function jsonResponse(obj) {
  return ContentService
    .createTextOutput(JSON.stringify(obj))
    .setMimeType(ContentService.MimeType.JSON);
}
