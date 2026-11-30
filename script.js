// ╔══════════════════════════════════════════════════════════════╗
// ║  PaySim — ISO 8583 Payment Simulator JavaScript             ║
// ║  Handles: Luhn, ISO 8583 fields, API calls, UI updates      ║
// ╚══════════════════════════════════════════════════════════════╝

// ── GLOBAL STATE ──────────────────────────────────────────────
var selectedProcCode = "000000";
var selectedTxnName  = "Purchase";

// ══════════════════════════════════════════════════════════════
// 1. LUHN ALGORITHM — Card Number Validation
// ══════════════════════════════════════════════════════════════
function luhnCheck(cardNumber) {
  var card = cardNumber.replace(/\s+/g, '');
  if (!/^\d+$/.test(card)) return false;
  if (card.length < 13 || card.length > 19) return false;

  var total   = 0;
  var reverse = card.split('').reverse();

  for (var i = 0; i < reverse.length; i++) {
    var n = parseInt(reverse[i]);
    if (i % 2 === 1) {
      n *= 2;
      if (n > 9) n -= 9;
    }
    total += n;
  }
  return total % 10 === 0;
}

// ── GET CARD TYPE ──────────────────────────────────────────────
function getCardType(cardNumber) {
  var card = cardNumber.replace(/\s+/g, '');
  if (card.startsWith('4'))              return 'VISA';
  if (/^5[1-5]/.test(card))             return 'MASTERCARD';
  if (card.startsWith('34') ||
      card.startsWith('37'))            return 'AMEX';
  if (card.startsWith('6011'))          return 'DISCOVER';
  if (card.startsWith('35'))            return 'JCB';
  return 'UNKNOWN';
}

// ══════════════════════════════════════════════════════════════
// 2. ISO 8583 MESSAGE BUILDER
// ══════════════════════════════════════════════════════════════
function buildISO8583Display(cardNumber, procCode, amount,
                              terminalId, trace) {
  var now     = new Date();
  var month   = String(now.getMonth()+1).padStart(2,'0');
  var day     = String(now.getDate()).padStart(2,'0');
  var hours   = String(now.getHours()).padStart(2,'0');
  var mins    = String(now.getMinutes()).padStart(2,'0');
  var secs    = String(now.getSeconds()).padStart(2,'0');

  var dateTime = month + day + hours + mins + secs;
  var amtStr   = String(amount).padStart(12, '0');
  var masked   = cardNumber.substring(0,6) +
                 '****' + cardNumber.slice(-4);

  // Update ISO fields on screen
  setText('f_mti',  '0200');
  setText('f_de2',  masked);
  setText('f_de3',  procCode + ' (' + getTxnName(procCode) + ')');
  setText('f_de4',  amtStr + ' = ₹' + Number(amount).toLocaleString('en-IN'));
  setText('f_de7',  dateTime);
  setText('f_de11', trace);
  setText('f_de41', terminalId);
  setText('f_de49', '356 (INR)');
  setText('f_de39', 'Processing...');

  setClass('f_de39', 'iso-val gray');
}

// ── GET TRANSACTION NAME ───────────────────────────────────────
function getTxnName(procCode) {
  var names = {
    '000000': 'Purchase',
    '010000': 'Withdrawal',
    '310000': 'Balance Inquiry',
    '400000': 'Reversal'
  };
  return names[procCode] || 'Unknown';
}

// ── GET RESPONSE MESSAGE ───────────────────────────────────────
function getResponseMsg(code) {
  var msgs = {
    '00': 'Approved',
    '05': 'Do Not Honor',
    '14': 'Invalid Card',
    '51': 'Insufficient Funds',
    '54': 'Expired Card',
    '55': 'Wrong PIN',
    '57': 'Not Permitted',
    '91': 'Issuer Unavailable',
    '96': 'System Error'
  };
  return msgs[code] || 'Unknown Response';
}

// ══════════════════════════════════════════════════════════════
// 3. INPUT HANDLERS
// ══════════════════════════════════════════════════════════════

// ── CARD NUMBER INPUT ──────────────────────────────────────────
function onCardInput(input) {
  // Remove non-digits
  var val = input.value.replace(/\D/g, '').substring(0, 16);
  // Add spaces every 4 digits
  var parts = val.match(/.{1,4}/g);
  input.value = parts ? parts.join(' ') : val;

  // Update card preview
  updateCardPreview(val);

  // Luhn hint
  var hint = document.getElementById('cardHint');
  if (val.length >= 13) {
    if (luhnCheck(val)) {
      hint.textContent  = '✅ Valid — ' + getCardType(val);
      hint.style.color  = '#00C853';
    } else {
      hint.textContent  = '❌ Invalid card number';
      hint.style.color  = '#FF1744';
    }
  } else {
    hint.textContent = '';
  }
}

// ── AMOUNT INPUT ───────────────────────────────────────────────
function onAmountInput(input) {
  var raw = input.value.replace(/[^\d]/g, '');
  if (raw) {
    input.value = parseInt(raw).toLocaleString('en-IN');
  }
}

// ── UPDATE CARD PREVIEW ────────────────────────────────────────
function updateCardPreview(digits) {
  var display = document.getElementById('cardDisplay');
  if (!display) return;
  var padded  = (digits + '################').substring(0,16);
  var parts   = padded.match(/.{1,4}/g);
  display.innerHTML = parts ? parts.join('&nbsp; ') : padded;
}

// ── SELECT TRANSACTION TYPE ────────────────────────────────────
function setTxn(procCode, name, btn) {
  selectedProcCode = procCode;
  selectedTxnName  = name;

  // Update button styles
  document.querySelectorAll('.txn-btn').forEach(function(b) {
    b.classList.remove('active');
  });
  btn.classList.add('active');

  // Show/hide amount field
  var amtRow = document.getElementById('amountRow');
  if (amtRow) {
    amtRow.style.display =
      (procCode === '310000') ? 'none' : 'block';
  }

  // Update ISO DE-3 field
  setText('f_de3', procCode + ' (' + name + ')');
  setClass('f_de3', 'iso-val blue');
}

// ── FILL CARD (Test Card Shortcut) ────────────────────────────
function fillCard(cardNum, pin) {
  var cardInput = document.getElementById('cardNumber');
  var pinInput  = document.getElementById('pin');
  if (!cardInput || !pinInput) return;

  // Format card with spaces
  var parts = cardNum.match(/.{1,4}/g);
  cardInput.value = parts ? parts.join(' ') : cardNum;
  pinInput.value  = pin;

  // Trigger card preview and hint
  onCardInput(cardInput);
}

// ══════════════════════════════════════════════════════════════
// 4. PROCESS TRANSACTION
// ══════════════════════════════════════════════════════════════
function processTransaction() {
  var cardInput  = document.getElementById('cardNumber');
  var pinInput   = document.getElementById('pin');
  var amtInput   = document.getElementById('amount');
  var termInput  = document.getElementById('terminal');

  var cardRaw   = cardInput.value.replace(/\s/g, '');
  var pin       = pinInput.value.trim();
  var amtStr    = amtInput ? amtInput.value.replace(/,/g,'') : '0';
  var amount    = parseInt(amtStr) || 0;
  var terminal  = termInput.value;

  // ── CLIENT-SIDE VALIDATIONS ──────────────────────────────
  if (cardRaw.length < 13) {
    showError('Please enter a valid card number!'); return;
  }
  if (!luhnCheck(cardRaw)) {
    showError('Invalid card number — Luhn check failed!'); return;
  }
  if (pin.length !== 4 || !/^\d{4}$/.test(pin)) {
    showError('Please enter a 4-digit PIN!'); return;
  }
  if (selectedProcCode !== '310000' && amount <= 0) {
    showError('Please enter a valid amount!'); return;
  }

  // ── GENERATE TRACE NUMBER ────────────────────────────────
  var trace = String(Math.floor(100000 + Math.random() * 900000));

  // ── UPDATE ISO 8583 DISPLAY ──────────────────────────────
  buildISO8583Display(cardRaw, selectedProcCode,
                       amount, terminal, trace);

  // ── SHOW PROCESSING ──────────────────────────────────────
  showProcessing();

  // ── CALL FLASK API ────────────────────────────────────────
  fetch('/api/transaction', {
    method:  'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      card_number: cardRaw,
      pin:         pin,
      amount:      amount,
      proc_code:   selectedProcCode,
      terminal_id: terminal
    })
  })
  .then(function(res) { return res.json(); })
  .then(function(data) {
    showResult(data);
    loadRecentTxns();
  })
  .catch(function(err) {
    showError('Connection error! Is Flask running?');
  });
}

// ══════════════════════════════════════════════════════════════
// 5. UI DISPLAY FUNCTIONS
// ══════════════════════════════════════════════════════════════

// ── SHOW PROCESSING ────────────────────────────────────────────
function showProcessing() {
  hide('resultBox');
  show('processing');
  disable('processBtn');

  var msgs = [
    'Validating card (Luhn check)...',
    'Sending ISO 8583 0200 request...',
    'Checking account balance...',
    'Building 0210 response...',
    'Transaction complete!'
  ];
  var i = 0;
  var iv = setInterval(function() {
    if (i < msgs.length) {
      setText('procMsg', msgs[i++]);
    } else {
      clearInterval(iv);
    }
  }, 500);
}

// ── SHOW RESULT ────────────────────────────────────────────────
function showResult(data) {
  hide('processing');
  enable('processBtn');

  var approved = data.response_code === '00';
  var box      = document.getElementById('resultBox');

  box.className    = 'result-box ' + (approved ? 'approved' : 'declined');
  box.style.display = 'block';

  setText('resultIcon',  approved ? '✅' : '❌');
  setText('resultTitle', approved ? 'APPROVED' : 'DECLINED');
  setText('resultSub',
    'Code: ' + data.response_code +
    ' — ' + data.response_msg);

  document.getElementById('resultTitle').style.color =
    approved ? '#00C853' : '#FF1744';

  // ── UPDATE ISO FIELDS ────────────────────────────────────
  setText('f_mti',  '0210');
  setText('f_de39', data.response_code + ' — ' + data.response_msg);
  setClass('f_de39', 'iso-val ' + (approved ? 'green' : 'red'));

  // ── UPDATE TRANSACTION DETAILS ────────────────────────────
  if (data.card_holder) {
    setText('d_holder',
      data.card_holder || '—');
    setText('d_card',
      data.card_number || '—');
    setText('d_amount',
      data.amount ? '₹' +
      Number(data.amount).toLocaleString('en-IN') : '—');
    setText('d_balance',
      data.balance !== undefined ?
      '₹' + Number(data.balance).toLocaleString('en-IN') : '—');
    setText('d_trace',
      data.trace_no   || '—');
    setText('d_terminal',
      data.terminal_id || '—');
    setText('d_date',
      data.txn_date   || '—');

    // Update card preview holder name
    var holder = document.getElementById('holderDisplay');
    if (holder) holder.textContent = data.card_holder;
  }
}

// ── SHOW ERROR ─────────────────────────────────────────────────
function showError(msg) {
  hide('processing');
  enable('processBtn');

  var box       = document.getElementById('resultBox');
  box.className = 'result-box declined';
  box.style.display = 'block';

  setText('resultIcon',  '⚠️');
  setText('resultTitle', 'ERROR');
  setText('resultSub',    msg);
  document.getElementById('resultTitle').style.color = '#FF1744';
}

// ── CLEAR ALL ──────────────────────────────────────────────────
function clearAll() {
  var fields = ['cardNumber','pin','amount'];
  fields.forEach(function(id) {
    var el = document.getElementById(id);
    if (el) el.value = '';
  });

  hide('resultBox');
  hide('processing');
  enable('processBtn');

  var hint = document.getElementById('cardHint');
  if (hint) hint.textContent = '';

  updateCardPreview('');

  var holder = document.getElementById('holderDisplay');
  if (holder) holder.textContent = '— — —';

  // Reset ISO fields
  var isoIds = ['f_mti','f_de2','f_de3','f_de4',
                 'f_de7','f_de11','f_de39','f_de41'];
  isoIds.forEach(function(id) { setText(id, '—'); });

  var detIds = ['d_holder','d_card','d_amount',
                'd_balance','d_trace','d_terminal','d_date'];
  detIds.forEach(function(id) { setText(id, '—'); });
}

// ══════════════════════════════════════════════════════════════
// 6. RECENT TRANSACTIONS LOADER
// ══════════════════════════════════════════════════════════════
function loadRecentTxns() {
  fetch('/api/recent')
  .then(function(res) { return res.json(); })
  .then(function(data) {
    var tbody = document.getElementById('recentBody');
    if (!tbody) return;

    if (data.length === 0) {
      tbody.innerHTML =
        '<tr><td colspan="4" class="no-data">' +
        'No transactions yet</td></tr>';
      return;
    }

    tbody.innerHTML = '';
    data.forEach(function(txn) {
      var approved = txn.code === '00';
      var color    = approved ? '#00C853' : '#FF1744';
      tbody.innerHTML +=
        '<tr>' +
        '<td style="color:#FFD600;">'  + txn.trace + '</td>' +
        '<td>****' + txn.card + '</td>' +
        '<td>₹' + Number(txn.amount).toLocaleString('en-IN') + '</td>' +
        '<td><span style="color:' + color + ';font-weight:700;">' +
          txn.code + '</span></td>' +
        '</tr>';
    });
  })
  .catch(function() {});
}

// ══════════════════════════════════════════════════════════════
// 7. HELPER UTILITIES
// ══════════════════════════════════════════════════════════════
function setText(id, text) {
  var el = document.getElementById(id);
  if (el) el.textContent = text;
}

function setClass(id, cls) {
  var el = document.getElementById(id);
  if (el) el.className = cls;
}

function show(id) {
  var el = document.getElementById(id);
  if (el) el.style.display = 'block';
}

function hide(id) {
  var el = document.getElementById(id);
  if (el) el.style.display = 'none';
}

function disable(id) {
  var el = document.getElementById(id);
  if (el) el.disabled = true;
}

function enable(id) {
  var el = document.getElementById(id);
  if (el) el.disabled = false;
}

// ══════════════════════════════════════════════════════════════
// 8. INIT ON PAGE LOAD
// ══════════════════════════════════════════════════════════════
document.addEventListener('DOMContentLoaded', function() {
  loadRecentTxns();
  // Auto-refresh every 15 seconds
  setInterval(loadRecentTxns, 15000);
});