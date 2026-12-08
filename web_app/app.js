(() => {
  'use strict';

  const STORAGE_KEYS = {
    items: 'dcc_pwa_items_v1',
    records: 'dcc_pwa_records_v1',
    settings: 'dcc_pwa_settings_v1',
  };

  const DEMO_ITEMS = [
    {
      sku: 'SKU-001',
      barcode: '8991002101011',
      itemName: 'Baut Hex M8 x 30mm',
      category: 'Fastener',
      zone: 'Zone A',
      binLocation: 'A-01-01',
      uom: 'PCS',
      systemQty: 150,
    },
    {
      sku: 'SKU-002',
      barcode: '8991002101028',
      itemName: 'Mur M8 Stainless',
      category: 'Fastener',
      zone: 'Zone A',
      binLocation: 'A-01-02',
      uom: 'PCS',
      systemQty: 200,
    },
    {
      sku: 'SKU-003',
      barcode: '8991002102018',
      itemName: 'Kardus Packing 40x30x20',
      category: 'Packaging',
      zone: 'Zone B',
      binLocation: 'B-02-01',
      uom: 'PCS',
      systemQty: 75,
    },
    {
      sku: 'SKU-004',
      barcode: '8991002102025',
      itemName: 'Lakban Bening 48mm',
      category: 'Packaging',
      zone: 'Zone B',
      binLocation: 'B-02-03',
      uom: 'ROLL',
      systemQty: 48,
    },
    {
      sku: 'SKU-005',
      barcode: '8991002103015',
      itemName: 'Sarung Tangan Safety',
      category: 'Safety',
      zone: 'Zone C',
      binLocation: 'C-01-04',
      uom: 'PAIR',
      systemQty: 30,
    },
    {
      sku: 'SKU-006',
      barcode: '8991002103022',
      itemName: 'Helm Proyek Putih',
      category: 'Safety',
      zone: 'Zone C',
      binLocation: 'C-01-05',
      uom: 'PCS',
      systemQty: 12,
    },
  ];

  const state = {
    items: loadJson(STORAGE_KEYS.items, []),
    records: loadJson(STORAGE_KEYS.records, []),
    settings: Object.assign(
      {
        webAppUrl: '',
        apiKey: '',
        counterName: '',
        autoSync: true,
        lastPullAt: null,
      },
      loadJson(STORAGE_KEYS.settings, {})
    ),
    isOnline: navigator.onLine,
    isSyncing: false,
    isPulling: false,
    activeTab: 'tasks',
    selectedZone: 'Semua Zona',
    statusFilter: 'all',
    searchQuery: '',
    currentCountItem: null,
    scannerStream: null,
    scannerTimer: null,
  };

  // DOM refs
  const els = {
    topbarSubtitle: document.getElementById('topbar-subtitle'),
    networkPill: document.getElementById('network-pill'),
    networkLabel: document.getElementById('network-label'),
    offlineBanner: document.getElementById('offline-banner'),
    setupBanner: document.getElementById('setup-banner'),
    progressPct: document.getElementById('progress-pct'),
    progressFill: document.getElementById('progress-fill'),
    statTotal: document.getElementById('stat-total'),
    statCounted: document.getElementById('stat-counted'),
    statPending: document.getElementById('stat-pending'),
    statVariance: document.getElementById('stat-variance'),
    searchInput: document.getElementById('search-input'),
    btnPullItems: document.getElementById('btn-pull-items'),
    zoneChips: document.getElementById('zone-chips'),
    statusChips: document.getElementById('status-chips'),
    itemsList: document.getElementById('items-list'),
    syncStatusCard: document.getElementById('sync-status-card'),
    syncCardTitle: document.getElementById('sync-card-title'),
    syncConnInfo: document.getElementById('sync-conn-info'),
    btnSyncNow: document.getElementById('btn-sync-now'),
    historyHeading: document.getElementById('history-heading'),
    btnClearSynced: document.getElementById('btn-clear-synced'),
    recordsList: document.getElementById('records-list'),
    pendingBadge: document.getElementById('pending-badge'),
    inputWebAppUrl: document.getElementById('input-webapp-url'),
    inputApiKey: document.getElementById('input-api-key'),
    inputCounterName: document.getElementById('input-counter-name'),
    inputAutoSync: document.getElementById('input-auto-sync'),
    btnTestConn: document.getElementById('btn-test-conn'),
    btnSaveSettings: document.getElementById('btn-save-settings'),
    testResult: document.getElementById('test-result'),
    lastPullLabel: document.getElementById('last-pull-label'),
    btnSettingsPull: document.getElementById('btn-settings-pull'),
    btnLoadDemo: document.getElementById('btn-load-demo'),
    btnGoSettings: document.getElementById('btn-go-settings'),
    fabScan: document.getElementById('fab-scan'),
    modalScanner: document.getElementById('modal-scanner'),
    btnCloseScanner: document.getElementById('btn-close-scanner'),
    scannerVideo: document.getElementById('scanner-video'),
    scannerStatus: document.getElementById('scanner-status'),
    manualCodeInput: document.getElementById('manual-code-input'),
    btnManualFind: document.getElementById('btn-manual-find'),
    modalCount: document.getElementById('modal-count'),
    btnCloseCount: document.getElementById('btn-close-count'),
    countForm: document.getElementById('count-form'),
    countSku: document.getElementById('count-sku'),
    countLoc: document.getElementById('count-loc'),
    countName: document.getElementById('count-name'),
    countMeta: document.getElementById('count-meta'),
    countSysQty: document.getElementById('count-sys-qty'),
    countUom: document.getElementById('count-uom'),
    inputPhysicalQty: document.getElementById('input-physical-qty'),
    btnQtyMinus: document.getElementById('btn-qty-minus'),
    btnQtyPlus: document.getElementById('btn-qty-plus'),
    btnMatchSys: document.getElementById('btn-match-sys'),
    liveVarianceBox: document.getElementById('live-variance-box'),
    reasonGroup: document.getElementById('reason-group'),
    selectReason: document.getElementById('select-variance-reason'),
    inputNotes: document.getElementById('input-notes'),
    inputOperator: document.getElementById('input-operator'),
    btnSaveCount: document.getElementById('btn-save-count'),
    toast: document.getElementById('toast'),
  };

  function loadJson(key, fallback) {
    try {
      const raw = localStorage.getItem(key);
      return raw ? JSON.parse(raw) : fallback;
    } catch (_) {
      return fallback;
    }
  }

  function saveJson(key, value) {
    localStorage.setItem(key, JSON.stringify(value));
  }

  function escapeHtml(str) {
    return String(str ?? '')
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;')
      .replace(/'/g, '&#39;');
  }

  function todayDateStr() {
    const now = new Date();
    const y = now.getFullYear();
    const m = String(now.getMonth() + 1).padStart(2, '0');
    const d = String(now.getDate()).padStart(2, '0');
    return `${y}-${m}-${d}`;
  }

  function formatQty(val) {
    const n = Number(val || 0);
    if (Math.abs(n - Math.round(n)) < 1e-9) return String(Math.round(n));
    return n.toFixed(2).replace(/\.?0+$/, '');
  }

  function formatSigned(val) {
    const n = Number(val || 0);
    if (n === 0) return '0';
    return n > 0 ? `+${formatQty(n)}` : `-${formatQty(Math.abs(n))}`;
  }

  let toastTimer = null;
  function showToast(msg, type = 'info') {
    els.toast.textContent = msg;
    els.toast.className = `toast ${type}`;
    if (toastTimer) clearTimeout(toastTimer);
    toastTimer = setTimeout(() => {
      els.toast.classList.add('hidden');
    }, 3200);
  }

  function isEchoRedirectUrl(url) {
    return url.includes('script.googleusercontent.com/macros/echo');
  }

  function isValidExecUrl(url) {
    return /^https:\/\/script\.google\.com\/macros\/s\/[^/]+\/exec/i.test(url.trim());
  }

  function validateWebAppUrl(url) {
    const trimmed = url.trim();
    if (!trimmed) {
      throw new Error('Web App URL belum diisi di Settings.');
    }
    if (isEchoRedirectUrl(trimmed)) {
      throw new Error(
        'URL ini adalah link redirect hasil output (script.googleusercontent.com/macros/echo), bukan URL Web App. ' +
          'Silakan salin Web App URL asli yang berakhiran "/exec" dari Apps Script → Deploy → Manage deployments.'
      );
    }
    let parsed;
    try {
      parsed = new URL(trimmed);
    } catch (_) {
      throw new Error('Format Web App URL tidak valid.');
    }
    if (!parsed.protocol.startsWith('http')) {
      throw new Error('Web App URL harus diawali https://');
    }
    return parsed;
  }

  function buildGetUrl(baseUrl, params) {
    const parsed = validateWebAppUrl(baseUrl);
    Object.entries(params).forEach(([k, v]) => {
      if (v !== undefined && v !== null && String(v).trim() !== '') {
        parsed.searchParams.set(k, String(v).trim());
      }
    });
    return parsed.toString();
  }

  async function parseAppsScriptResponse(res) {
    const text = (await res.text()).trim();
    if (!text) {
      throw new Error(`Respons kosong dari server (HTTP ${res.status}).`);
    }
    if (text.startsWith('<')) {
      throw new Error(
        'Respons berupa HTML (bukan JSON). Pastikan di Apps Script Deployment memilih "Who has access: Anyone".'
      );
    }
    let data;
    try {
      data = JSON.parse(text);
    } catch (e) {
      throw new Error(`Respons JSON tidak valid: ${e.message}`);
    }
    if (!data.ok) {
      throw new Error(data.error || 'Terjadi kesalahan pada Google Apps Script.');
    }
    return data;
  }

  async function testConnection() {
    const url = els.inputWebAppUrl.value.trim();
    const apiKey = els.inputApiKey.value.trim();
    els.testResult.className = 'alert-banner info';
    els.testResult.textContent = 'Menguji koneksi ke Google Sheets...';

    try {
      // Jika user menempelkan echo URL, tetap bantu cek apakah berisi data items
      if (isEchoRedirectUrl(url)) {
        const res = await fetch(url, { redirect: 'follow' });
        const data = await parseAppsScriptResponse(res);
        if (Array.isArray(data.items)) {
          state.items = data.items;
          state.settings.lastPullAt = new Date().toISOString();
          saveJson(STORAGE_KEYS.items, state.items);
          saveJson(STORAGE_KEYS.settings, state.settings);
          renderAll();
        }
        throw new Error(
          `Echo URL terbaca (${(data.items || []).length} item berhasil diimpor sementara), ` +
            'TAPI Echo URL tidak bisa dipakai untuk sync/simpan hasil hitungan. ' +
            'Ganti dengan URL berakhiran "/exec" dari Apps Script → Deploy → Manage deployments.'
        );
      }

      const target = buildGetUrl(url, { action: 'ping', key: apiKey });
      const res = await fetch(target, { redirect: 'follow' });
      const data = await parseAppsScriptResponse(res);
      els.testResult.className = 'alert-banner success';
      els.testResult.textContent = `Terhubung ke "${data.spreadsheetName || 'Google Sheet'}" (${data.itemCount ?? 0} item di Master_Items).`;
    } catch (err) {
      els.testResult.className = 'alert-banner error';
      els.testResult.textContent = err.message;
    }
  }

  async function pullItemsFromSheet() {
    const url = state.settings.webAppUrl.trim();
    if (!url) {
      showToast('Atur Web App URL di Settings terlebih dahulu.', 'error');
      switchTab('settings');
      return;
    }
    if (!state.isOnline) {
      showToast('Sedang offline — menampilkan data cache lokal.', 'error');
      return;
    }
    if (state.isPulling) return;

    state.isPulling = true;
    els.btnPullItems.disabled = true;
    els.btnSettingsPull.disabled = true;

    try {
      let data;
      if (isEchoRedirectUrl(url)) {
        const res = await fetch(url, { redirect: 'follow' });
        data = await parseAppsScriptResponse(res);
      } else {
        const target = buildGetUrl(url, {
          action: 'getItems',
          key: state.settings.apiKey,
        });
        const res = await fetch(target, { redirect: 'follow' });
        data = await parseAppsScriptResponse(res);
      }

      state.items = Array.isArray(data.items) ? data.items : [];
      state.settings.lastPullAt = new Date().toISOString();
      saveJson(STORAGE_KEYS.items, state.items);
      saveJson(STORAGE_KEYS.settings, state.settings);
      renderAll();
      showToast(`Berhasil menarik ${state.items.length} item dari Google Sheets.`, 'success');
    } catch (err) {
      showToast(err.message, 'error');
    } finally {
      state.isPulling = false;
      els.btnPullItems.disabled = false;
      els.btnSettingsPull.disabled = false;
    }
  }

  async function syncPendingRecords() {
    const pending = state.records.filter((r) => !r.isSynced);
    if (pending.length === 0) {
      showToast('Semua data sudah tersinkronisasi.', 'success');
      return true;
    }
    const url = state.settings.webAppUrl.trim();
    if (!url) {
      showToast('Disimpan offline. Atur Web App URL (/exec) di Settings untuk sync.', 'error');
      return false;
    }
    if (!isValidExecUrl(url) && isEchoRedirectUrl(url)) {
      showToast('Sync gagal: URL harus berakhiran /exec (bukan macros/echo).', 'error');
      return false;
    }
    if (!state.isOnline) {
      showToast(`Offline — ${pending.length} data aman di antrean lokal.`, 'error');
      return false;
    }
    if (state.isSyncing) return false;

    state.isSyncing = true;
    renderSyncTab();

    try {
      const target = validateWebAppUrl(url).toString();
      const payload = {
        action: 'submitCounts',
        records: pending.map((r) => ({
          syncId: r.syncId,
          countedAt: r.countedAt,
          countDate: r.countDate,
          sku: r.sku,
          barcode: r.barcode,
          itemName: r.itemName,
          zone: r.zone,
          binLocation: r.binLocation,
          uom: r.uom,
          systemQty: r.systemQty,
          physicalQty: r.physicalQty,
          variance: r.variance,
          status: r.status,
          varianceReason: r.varianceReason,
          notes: r.notes,
          counterName: r.counterName,
        })),
      };
      if (state.settings.apiKey.trim()) {
        payload.key = state.settings.apiKey.trim();
      }

      // Pakai text/plain agar tidak memicu CORS preflight OPTIONS yang tidak didukung Apps Script
      const res = await fetch(target, {
        method: 'POST',
        headers: { 'Content-Type': 'text/plain;charset=utf-8' },
        body: JSON.stringify(payload),
        redirect: 'follow',
      });

      const data = await parseAppsScriptResponse(res);
      const syncedSet = new Set(data.syncedIds || []);
      const nowIso = new Date().toISOString();

      state.records = state.records.map((r) =>
        syncedSet.has(r.syncId)
          ? { ...r, isSynced: true, syncedAt: nowIso, syncError: null }
          : r
      );
      saveJson(STORAGE_KEYS.records, state.records);
      renderAll();

      showToast(
        `Sync berhasil: ${data.insertedCount ?? syncedSet.size} baris masuk ke Google Sheets.`,
        'success'
      );
      return true;
    } catch (err) {
      state.records = state.records.map((r) =>
        !r.isSynced ? { ...r, syncError: err.message } : r
      );
      saveJson(STORAGE_KEYS.records, state.records);
      renderAll();
      showToast(err.message, 'error');
      return false;
    } finally {
      state.isSyncing = false;
      renderSyncTab();
    }
  }

  function getTodayRecordMap() {
    const today = todayDateStr();
    const map = new Map();
    for (const r of state.records) {
      if (r.countDate === today) {
        const key = (r.sku || '').toUpperCase();
        const prev = map.get(key);
        if (!prev || r.countedAt > prev.countedAt) {
          map.set(key, r);
        }
      }
    }
    return map;
  }

  function switchTab(tabName) {
    state.activeTab = tabName;
    document.querySelectorAll('.tab-panel').forEach((p) => {
      p.classList.toggle('active', p.id === `tab-${tabName}`);
    });
    document.querySelectorAll('.nav-btn').forEach((b) => {
      b.classList.toggle('active', b.dataset.tab === tabName);
    });
    els.fabScan.classList.toggle('hidden', tabName !== 'tasks');
  }

  function renderNetwork() {
    els.networkPill.className = `network-pill ${state.isOnline ? 'online' : 'offline'}`;
    els.networkLabel.textContent = state.isOnline ? 'Online' : 'Offline';
    els.offlineBanner.classList.toggle('hidden', state.isOnline);
    const hasExec = isValidExecUrl(state.settings.webAppUrl);
    els.setupBanner.classList.toggle('hidden', hasExec);
  }

  function renderTasksTab() {
    const todayMap = getTodayRecordMap();
    const total = state.items.length;
    let counted = 0;
    let varianceCount = 0;

    for (const item of state.items) {
      const rec = todayMap.get((item.sku || '').toUpperCase());
      if (rec) {
        counted++;
        if (rec.variance !== 0) varianceCount++;
      }
    }

    const pending = Math.max(0, total - counted);
    const pct = total === 0 ? 0 : Math.round((counted / total) * 100);

    els.progressPct.textContent = `${pct}%`;
    els.progressFill.style.width = `${pct}%`;
    els.statTotal.textContent = String(total);
    els.statCounted.textContent = String(counted);
    els.statPending.textContent = String(pending);
    els.statVariance.textContent = String(varianceCount);
    els.topbarSubtitle.textContent = `${counted}/${total} selesai hari ini`;

    // Zones
    const zoneSet = new Set();
    state.items.forEach((i) => {
      if (i.zone && i.zone.trim()) zoneSet.add(i.zone.trim());
    });
    const zones = ['Semua Zona', ...Array.from(zoneSet).sort()];
    if (!zones.includes(state.selectedZone)) state.selectedZone = 'Semua Zona';

    els.zoneChips.innerHTML = zones
      .map(
        (z) =>
          `<button type="button" class="chip ${state.selectedZone === z ? 'active' : ''}" data-zone="${escapeHtml(z)}">${escapeHtml(z)}</button>`
      )
      .join('');

    els.zoneChips.querySelectorAll('.chip').forEach((btn) => {
      btn.addEventListener('click', () => {
        state.selectedZone = btn.dataset.zone;
        renderTasksTab();
      });
    });

    // Filter items
    const q = state.searchQuery.trim().toLowerCase();
    const filtered = state.items.filter((item) => {
      if (state.selectedZone !== 'Semua Zona' && item.zone !== state.selectedZone) {
        return false;
      }
      if (q) {
        const hay = [
          item.sku,
          item.barcode,
          item.itemName,
          item.binLocation,
          item.zone,
          item.category,
        ]
          .join(' ')
          .toLowerCase();
        if (!hay.includes(q)) return false;
      }
      const rec = todayMap.get((item.sku || '').toUpperCase());
      if (state.statusFilter === 'pending') return !rec;
      if (state.statusFilter === 'counted') return !!rec;
      if (state.statusFilter === 'variance') return !!rec && rec.variance !== 0;
      return true;
    });

    if (state.items.length === 0) {
      els.itemsList.innerHTML = `
        <div class="empty-state">
          <h3>Belum Ada Master Item</h3>
          <p class="muted small">Tarik item dari Google Sheets di menu Settings atau muat 6 item contoh untuk uji coba.</p>
          <div class="btn-stack">
            <button type="button" class="btn-primary" id="empty-go-settings">Buka Settings GSheet</button>
            <button type="button" class="btn-secondary" id="empty-load-demo">Muat Data Contoh (6 Item)</button>
          </div>
        </div>
      `;
      document.getElementById('empty-go-settings')?.addEventListener('click', () => switchTab('settings'));
      document.getElementById('empty-load-demo')?.addEventListener('click', loadDemoItems);
      return;
    }

    if (filtered.length === 0) {
      els.itemsList.innerHTML = `
        <div class="empty-state">
          <p class="muted">Tidak ada item yang cocok dengan filter atau pencarian.</p>
        </div>
      `;
      return;
    }

    els.itemsList.innerHTML = filtered
      .map((item) => {
        const rec = todayMap.get((item.sku || '').toUpperCase());
        let pillClass = 'status-pending';
        let pillLabel = 'BELUM DIHITUNG';
        if (rec) {
          if (rec.variance === 0) {
            pillClass = 'status-match';
            pillLabel = 'MATCH';
          } else if (rec.variance > 0) {
            pillClass = 'status-surplus';
            pillLabel = `SURPLUS ${formatSigned(rec.variance)}`;
          } else {
            pillClass = 'status-shortage';
            pillLabel = `SHORTAGE ${formatSigned(rec.variance)}`;
          }
        }

        const rightInfo = rec
          ? `<strong>Fisik: ${formatQty(rec.physicalQty)} ${escapeHtml(item.uom)}</strong> ${rec.isSynced ? '☁️✓' : '⏳'}`
          : '<span class="tap-cta">Tap untuk hitung →</span>';

        return `
          <div class="item-card" data-sku="${escapeHtml(item.sku)}">
            <div class="item-card-top">
              <span class="item-sku">${escapeHtml(item.sku)}</span>
              <span class="item-loc">${escapeHtml(item.zone)} · ${escapeHtml(item.binLocation)}</span>
              <span class="status-pill ${pillClass}">${pillLabel}</span>
            </div>
            <div class="item-name">${escapeHtml(item.itemName)}</div>
            <div class="item-bottom">
              <span>System: ${formatQty(item.systemQty)} ${escapeHtml(item.uom)}</span>
              <span>${rightInfo}</span>
            </div>
          </div>
        `;
      })
      .join('');

    els.itemsList.querySelectorAll('.item-card').forEach((card) => {
      card.addEventListener('click', () => {
        const sku = card.dataset.sku;
        const found = state.items.find((i) => i.sku === sku);
        if (found) openCountModal(found);
      });
    });
  }

  function renderSyncTab() {
    const pending = state.records.filter((r) => !r.isSynced);
    els.pendingBadge.textContent = String(pending.length);
    els.pendingBadge.classList.toggle('hidden', pending.length === 0);

    els.syncStatusCard.className = `sync-card ${pending.length === 0 ? 'synced' : 'pending'}`;
    els.syncCardTitle.textContent =
      pending.length === 0
        ? 'Semua Hitungan Sudah Tersinkron'
        : `${pending.length} Hitungan Menunggu Sync ke Google Sheets`;
    els.syncConnInfo.textContent = state.isOnline
      ? 'Status koneksi: Online'
      : 'Status koneksi: Offline — data aman tersimpan di HP';

    els.btnSyncNow.classList.toggle('hidden', pending.length === 0);
    els.btnSyncNow.disabled = state.isSyncing;
    els.btnSyncNow.textContent = state.isSyncing
      ? 'Mengirim ke Google Sheets...'
      : `Sync ${pending.length} Data Sekarang`;

    els.historyHeading.textContent = `Riwayat Hitungan (${state.records.length})`;
    els.btnClearSynced.classList.toggle(
      'hidden',
      !state.records.some((r) => r.isSynced)
    );

    if (state.records.length === 0) {
      els.recordsList.innerHTML =
        '<div class="empty-state"><p class="muted">Belum ada riwayat cycle count.</p></div>';
      return;
    }

    els.recordsList.innerHTML = state.records
      .map((r) => {
        const varClass =
          r.variance === 0
            ? 'status-match'
            : r.variance > 0
              ? 'status-surplus'
              : 'status-shortage';
        const timeStr = new Date(r.countedAt).toLocaleString('id-ID', {
          day: '2-digit',
          month: 'short',
          hour: '2-digit',
          minute: '2-digit',
        });

        return `
          <div class="record-card">
            <div class="item-card-top">
              <span class="item-sku">${escapeHtml(r.sku)}</span>
              <span class="item-loc">${escapeHtml(timeStr)}</span>
              <span class="status-pill ${r.isSynced ? 'status-match' : 'status-pending'}">
                ${r.isSynced ? 'Synced ✓' : 'Pending ⏳'}
              </span>
            </div>
            <div class="item-name">${escapeHtml(r.itemName)}</div>
            <div class="item-bottom">
              <span class="muted small">Sys: ${formatQty(r.systemQty)} • Fisik: ${formatQty(r.physicalQty)} ${escapeHtml(r.uom)}</span>
              <span class="status-pill ${varClass}">Selisih: ${formatSigned(r.variance)}</span>
            </div>
            ${
              r.variance !== 0
                ? `<div class="muted small" style="margin-top:6px;">Alasan: ${escapeHtml(r.varianceReason)}${r.notes ? ` (${escapeHtml(r.notes)})` : ''}</div>`
                : ''
            }
            ${
              !r.isSynced && r.syncError
                ? `<div class="small" style="margin-top:6px;color:#b91c1c;">Info: ${escapeHtml(r.syncError)}</div>`
                : ''
            }
          </div>
        `;
      })
      .join('');
  }

  function renderSettingsTab() {
    els.inputWebAppUrl.value = state.settings.webAppUrl || '';
    els.inputApiKey.value = state.settings.apiKey || '';
    els.inputCounterName.value = state.settings.counterName || '';
    els.inputAutoSync.checked = state.settings.autoSync !== false;

    if (state.settings.lastPullAt) {
      const dt = new Date(state.settings.lastPullAt).toLocaleString('id-ID');
      els.lastPullLabel.textContent = `Terakhir tarik data: ${dt}`;
    } else {
      els.lastPullLabel.textContent = 'Terakhir tarik data: Belum pernah';
    }
  }

  function renderAll() {
    renderNetwork();
    renderTasksTab();
    renderSyncTab();
  }

  function loadDemoItems() {
    state.items = DEMO_ITEMS.map((x) => ({ ...x }));
    saveJson(STORAGE_KEYS.items, state.items);
    renderAll();
    showToast('6 item contoh berhasil dimuat.', 'success');
  }

  // Count Entry Modal
  function openCountModal(item) {
    state.currentCountItem = item;
    const existing = getTodayRecordMap().get((item.sku || '').toUpperCase());

    els.countSku.textContent = item.sku;
    els.countLoc.textContent = `${item.zone || '-'} · ${item.binLocation || '-'}`;
    els.countName.textContent = item.itemName;
    els.countMeta.textContent = `Barcode: ${item.barcode || '-'} • Kategori: ${item.category || '-'}`;
    els.countSysQty.textContent = `${formatQty(item.systemQty)} ${item.uom}`;
    els.countUom.textContent = item.uom;

    els.inputPhysicalQty.value = existing ? formatQty(existing.physicalQty) : '';
    els.inputNotes.value = existing?.notes || '';
    els.inputOperator.value = state.settings.counterName || existing?.counterName || '';
    if (existing?.varianceReason) {
      els.selectReason.value = existing.varianceReason;
    }

    updateLiveVariance();
    els.modalCount.classList.remove('hidden');
    setTimeout(() => els.inputPhysicalQty.focus(), 120);
  }

  function closeCountModal() {
    els.modalCount.classList.add('hidden');
    state.currentCountItem = null;
  }

  function updateLiveVariance() {
    const item = state.currentCountItem;
    if (!item) return;
    const raw = els.inputPhysicalQty.value.trim();
    if (raw === '' || Number.isNaN(Number(raw))) {
      els.liveVarianceBox.classList.add('hidden');
      els.reasonGroup.classList.add('hidden');
      return;
    }

    const physical = Number(raw);
    const variance = physical - Number(item.systemQty || 0);
    els.liveVarianceBox.classList.remove('hidden');

    if (variance === 0) {
      els.liveVarianceBox.className = 'variance-banner status-match';
      els.liveVarianceBox.textContent = '✓ MATCH — Jumlah fisik sesuai dengan sistem';
      els.reasonGroup.classList.add('hidden');
    } else if (variance > 0) {
      els.liveVarianceBox.className = 'variance-banner status-surplus';
      els.liveVarianceBox.textContent = `▲ SURPLUS ${formatSigned(variance)} ${item.uom}`;
      els.reasonGroup.classList.remove('hidden');
    } else {
      els.liveVarianceBox.className = 'variance-banner status-shortage';
      els.liveVarianceBox.textContent = `▼ SHORTAGE ${formatSigned(variance)} ${item.uom}`;
      els.reasonGroup.classList.remove('hidden');
    }
  }

  async function handleSaveCount(e) {
    e.preventDefault();
    const item = state.currentCountItem;
    if (!item) return;

    const physical = Number(els.inputPhysicalQty.value);
    if (Number.isNaN(physical) || physical < 0) {
      showToast('Masukkan jumlah fisik yang valid.', 'error');
      return;
    }

    const counterName = els.inputOperator.value.trim() || 'Operator';
    const systemQty = Number(item.systemQty || 0);
    const variance = physical - systemQty;
    const status = variance === 0 ? 'MATCH' : variance > 0 ? 'SURPLUS' : 'SHORTAGE';
    const now = new Date();

    const record = {
      syncId: `${item.sku}-${Date.now()}-${Math.random().toString(36).slice(2, 7)}`,
      countedAt: now.toISOString(),
      countDate: todayDateStr(),
      sku: item.sku,
      barcode: item.barcode || '',
      itemName: item.itemName,
      zone: item.zone || '',
      binLocation: item.binLocation || '',
      uom: item.uom || 'PCS',
      systemQty,
      physicalQty: physical,
      variance,
      status,
      varianceReason: variance === 0 ? '-' : els.selectReason.value,
      notes: els.inputNotes.value.trim(),
      counterName,
      isSynced: false,
      syncedAt: null,
      syncError: null,
    };

    state.records.unshift(record);
    saveJson(STORAGE_KEYS.records, state.records);

    if (state.settings.counterName !== counterName) {
      state.settings.counterName = counterName;
      saveJson(STORAGE_KEYS.settings, state.settings);
      renderSettingsTab();
    }

    closeCountModal();
    renderAll();

    if (state.isOnline && state.settings.autoSync && isValidExecUrl(state.settings.webAppUrl)) {
      await syncPendingRecords();
    } else {
      showToast('Disimpan di antrean offline HP.', 'info');
    }
  }

  // Barcode / QR Scanner
  function findItemByCode(code) {
    const clean = code.trim().toLowerCase();
    if (!clean) return null;
    return (
      state.items.find(
        (i) =>
          (i.barcode || '').trim().toLowerCase() === clean ||
          (i.sku || '').trim().toLowerCase() === clean
      ) || null
    );
  }

  function handleFoundCode(code) {
    const item = findItemByCode(code);
    if (item) {
      closeScannerModal();
      openCountModal(item);
      return;
    }
    showToast(`Kode "${code}" tidak ditemukan di Master Item.`, 'error');
  }

  async function openScannerModal() {
    els.modalScanner.classList.remove('hidden');
    els.manualCodeInput.value = '';
    els.scannerStatus.textContent = 'Mengaktifkan kamera...';

    if (!navigator.mediaDevices || !navigator.mediaDevices.getUserMedia) {
      els.scannerStatus.textContent =
        'Kamera memerlukan HTTPS atau localhost. Gunakan input manual SKU/Barcode di bawah.';
      return;
    }

    try {
      const stream = await navigator.mediaDevices.getUserMedia({
        video: { facingMode: { ideal: 'environment' } },
        audio: false,
      });
      state.scannerStream = stream;
      els.scannerVideo.srcObject = stream;
      await els.scannerVideo.play();

      if ('BarcodeDetector' in window) {
        const detector = new window.BarcodeDetector({
          formats: ['ean_13', 'ean_8', 'code_128', 'code_39', 'qr_code', 'upc_a', 'upc_e'],
        });
        els.scannerStatus.textContent = 'Arahkan kamera ke Barcode atau QR Code barang';
        state.scannerTimer = setInterval(async () => {
          if (!state.scannerStream || els.scannerVideo.readyState < 2) return;
          try {
            const codes = await detector.detect(els.scannerVideo);
            if (codes && codes.length > 0 && codes[0].rawValue) {
              handleFoundCode(codes[0].rawValue);
            }
          } catch (_) {
            // abaikan frame error
          }
        }, 280);
      } else {
        els.scannerStatus.textContent =
          'Kamera aktif. Auto-scan BarcodeDetector tidak didukung browser ini — ketik SKU/Barcode di bawah.';
      }
    } catch (err) {
      els.scannerStatus.textContent = `Kamera tidak dapat diakses (${err.message}). Gunakan input manual di bawah.`;
    }
  }

  function closeScannerModal() {
    if (state.scannerTimer) {
      clearInterval(state.scannerTimer);
      state.scannerTimer = null;
    }
    if (state.scannerStream) {
      state.scannerStream.getTracks().forEach((t) => t.stop());
      state.scannerStream = null;
    }
    els.scannerVideo.srcObject = null;
    els.modalScanner.classList.add('hidden');
  }

  function saveSettingsFromForm() {
    state.settings.webAppUrl = els.inputWebAppUrl.value.trim();
    state.settings.apiKey = els.inputApiKey.value.trim();
    state.settings.counterName = els.inputCounterName.value.trim();
    state.settings.autoSync = els.inputAutoSync.checked;
    saveJson(STORAGE_KEYS.settings, state.settings);
    renderAll();
    showToast('Pengaturan disimpan.', 'success');
  }

  function bindEvents() {
    document.querySelectorAll('.nav-btn').forEach((btn) => {
      btn.addEventListener('click', () => switchTab(btn.dataset.tab));
    });

    els.btnGoSettings.addEventListener('click', () => switchTab('settings'));

    els.searchInput.addEventListener('input', (e) => {
      state.searchQuery = e.target.value;
      renderTasksTab();
    });

    els.statusChips.querySelectorAll('.chip').forEach((btn) => {
      btn.addEventListener('click', () => {
        els.statusChips.querySelectorAll('.chip').forEach((c) => c.classList.remove('active'));
        btn.classList.add('active');
        state.statusFilter = btn.dataset.status;
        renderTasksTab();
      });
    });

    els.btnPullItems.addEventListener('click', pullItemsFromSheet);
    els.btnSettingsPull.addEventListener('click', () => {
      saveSettingsFromForm();
      pullItemsFromSheet();
    });
    els.btnLoadDemo.addEventListener('click', loadDemoItems);
    els.btnSaveSettings.addEventListener('click', saveSettingsFromForm);
    els.btnTestConn.addEventListener('click', () => {
      saveSettingsFromForm();
      testConnection();
    });

    els.btnSyncNow.addEventListener('click', syncPendingRecords);
    els.btnClearSynced.addEventListener('click', () => {
      state.records = state.records.filter((r) => !r.isSynced);
      saveJson(STORAGE_KEYS.records, state.records);
      renderAll();
    });

    els.fabScan.addEventListener('click', openScannerModal);
    els.btnCloseScanner.addEventListener('click', closeScannerModal);
    els.btnManualFind.addEventListener('click', () => {
      handleFoundCode(els.manualCodeInput.value);
    });
    els.manualCodeInput.addEventListener('keydown', (e) => {
      if (e.key === 'Enter') {
        e.preventDefault();
        handleFoundCode(els.manualCodeInput.value);
      }
    });

    els.btnCloseCount.addEventListener('click', closeCountModal);
    els.inputPhysicalQty.addEventListener('input', updateLiveVariance);
    els.btnQtyMinus.addEventListener('click', () => {
      const cur =
        els.inputPhysicalQty.value === ''
          ? Number(state.currentCountItem?.systemQty || 0)
          : Number(els.inputPhysicalQty.value);
      els.inputPhysicalQty.value = formatQty(Math.max(0, cur - 1));
      updateLiveVariance();
    });
    els.btnQtyPlus.addEventListener('click', () => {
      const cur =
        els.inputPhysicalQty.value === ''
          ? Number(state.currentCountItem?.systemQty || 0)
          : Number(els.inputPhysicalQty.value);
      els.inputPhysicalQty.value = formatQty(cur + 1);
      updateLiveVariance();
    });
    els.btnMatchSys.addEventListener('click', () => {
      if (!state.currentCountItem) return;
      els.inputPhysicalQty.value = formatQty(state.currentCountItem.systemQty);
      updateLiveVariance();
    });
    els.countForm.addEventListener('submit', handleSaveCount);

    window.addEventListener('online', () => {
      state.isOnline = true;
      renderAll();
      if (
        state.settings.autoSync &&
        isValidExecUrl(state.settings.webAppUrl) &&
        state.records.some((r) => !r.isSynced)
      ) {
        syncPendingRecords();
      }
    });

    window.addEventListener('offline', () => {
      state.isOnline = false;
      renderAll();
    });
  }

  function init() {
    if ('serviceWorker' in navigator) {
      navigator.serviceWorker.register('./sw.js').catch(() => {});
    }
    bindEvents();
    renderSettingsTab();
    renderAll();
  }

  init();
})();
