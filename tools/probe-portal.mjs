// Script kiểm tra API portal TNUT bằng tài khoản thật (chỉ lưu dữ liệu vào probe-out/, không lưu mật khẩu).
// Chạy: node tools/probe-portal.mjs   (hoặc double-click run-probe.cmd)
import fs from 'node:fs';
import path from 'node:path';
import readline from 'node:readline';

const BASE = 'https://portal.tnut.edu.vn/api/';
const ORIGIN = 'https://portal.tnut.edu.vn';
const UA =
  'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36';
const OUT = path.resolve(process.cwd(), 'probe-out');
fs.mkdirSync(OUT, { recursive: true });

const summary = [];
function log(line) {
  console.log(line);
  summary.push(line);
}

function ask(query) {
  return new Promise((resolve) => {
    const rl = readline.createInterface({ input: process.stdin, output: process.stdout });
    rl.question(query, (a) => {
      rl.close();
      resolve(a.trim());
    });
  });
}

function askHidden(query) {
  return new Promise((resolve) => {
    const stdin = process.stdin;
    const stdout = process.stdout;
    if (!stdin.isTTY) {
      resolve('');
      return;
    }
    stdout.write(query);
    stdin.setRawMode(true);
    stdin.resume();
    stdin.setEncoding('utf8');
    let pw = '';
    const onData = (ch) => {
      ch = ch.toString();
      if (ch === '\r' || ch === '\n') {
        stdin.setRawMode(false);
        stdin.pause();
        stdin.removeListener('data', onData);
        stdout.write('\n');
        resolve(pw);
      } else if (ch === '\u0003') {
        process.exit(0);
      } else if (ch === '\u0008' || ch === '\u007f') {
        if (pw.length) {
          pw = pw.slice(0, -1);
          stdout.write('\b \b');
        }
      } else {
        pw += ch;
        stdout.write('*');
      }
    };
    stdin.on('data', onData);
  });
}

function redactLogin(obj) {
  const copy = { ...obj };
  for (const k of ['access_token', 'refresh_token']) {
    if (copy[k]) copy[k] = `<<redacted ${String(copy[k]).length} chars>>`;
  }
  return copy;
}

function describe(data) {
  if (data === null || typeof data !== 'object') return String(data).slice(0, 80);
  const parts = [];
  for (const [k, v] of Object.entries(data)) {
    if (Array.isArray(v)) parts.push(`${k}[${v.length}]`);
    else if (v && typeof v === 'object') parts.push(`${k}{${Object.keys(v).slice(0, 12).join(',')}}`);
    else parts.push(`${k}=${String(v).slice(0, 40)}`);
  }
  return parts.join('; ').slice(0, 700);
}

async function call(name, method, urlPath, opts = {}) {
  const headers = {
    'User-Agent': UA,
    Accept: 'application/json, text/plain, */*',
    Origin: ORIGIN,
    Referer: ORIGIN + '/',
  };
  let body;
  if (opts.form) {
    headers['Content-Type'] = 'application/x-www-form-urlencoded';
    body = new URLSearchParams(opts.form).toString();
  } else if (opts.json !== undefined) {
    headers['Content-Type'] = 'application/json';
    body = JSON.stringify(opts.json);
  } else if (opts.rawBody !== undefined) {
    headers['Content-Type'] = 'application/json';
    body = opts.rawBody;
  }
  if (opts.token) headers.Authorization = 'Bearer ' + opts.token;
  const started = Date.now();
  try {
    const res = await fetch(BASE + urlPath, { method, headers, body });
    const text = await res.text();
    let data;
    try {
      data = JSON.parse(text);
    } catch {
      data = { _nonJson: text.slice(0, 2000) };
    }
    fs.writeFileSync(
      path.join(OUT, name + '.json'),
      JSON.stringify(opts.redact ? redactLogin(data) : data, null, 1)
    );
    const code = data && data.code !== undefined ? ` code=${data.code}` : '';
    const msg = data && data.message ? ` msg="${String(data.message).slice(0, 90)}"` : '';
    log(`[OK] ${name}: HTTP ${res.status}${code} (${Date.now() - started}ms)${msg}`);
    if (data && data.data !== undefined) log(`     data: ${describe(data.data)}`);
    else log(`     body: ${describe(data)}`);
    return data;
  } catch (e) {
    log(`[ERR] ${name}: ${e.message}`);
    return null;
  }
}

async function main() {
  console.log('=== Kiểm tra API portal TNUT (du lieu luu vao ' + OUT + ') ===\n');
  const username = await ask('Nhap tai khoan portal TNUT (MSSV/ten dang nhap): ');
  const password = await askHidden('Nhap mat khau portal (khong hien thi): ');
  if (!username || !password) {
    console.log('Thieu tai khoan/mat khau.');
    process.exit(1);
  }

  // 1. Dang nhap
  const login = await call('login', 'POST', 'auth/login', {
    form: {
      grant_type: 'password',
      username,
      password,
      uri: ORIGIN + '/#/',
      vaitro: '',
      mgr: '0',
    },
    redact: true,
  });
  // File login.json bi redact token; lay token that tu response goc
  const token = login && login.access_token;
  if (!token) {
    console.log('\nDang nhap that bai. Xem chi tiet trong probe-out/login.json');
    fs.writeFileSync(path.join(OUT, '_summary.txt'), summary.join('\n'));
    return;
  }
  log(`Dang nhap OK: userName=${login.userName}, name=${login.name}, roles=${login.roles}, logtime=${login.logtime}`);

  // 2. Thong tin sinh vien
  const profile = await call('profile-sinhvien', 'POST', 'dkmh/w-locsinhvieninfo', { rawBody: '""', token });
  await call('profile-thongtin', 'POST', 'web/w-locthongtin', { rawBody: '""', token });

  // 3. Hoc ky + TKB
  const hk = await call('tkb-hocky-list', 'POST', 'sch/w-locdshockytkbuser', {
    json: {
      filter: { is_tieng_anh: null },
      additional: { paging: { limit: 100, page: 1 }, ordering: [{ name: 'hoc_ky', order_type: 1 }] },
    },
    token,
  });
  const doituong = await call('tkb-doituong', 'POST', 'sch/w-locdsdoituongthoikhoabieu', { rawBody: '""', token });

  const dsHK = hk && hk.data && Array.isArray(hk.data.ds_hoc_ky) ? hk.data.ds_hoc_ky : [];
  let current = null;
  const now = new Date();
  const parseVn = (s) => {
    const m = String(s || '').match(/^(\d{1,2})\/(\d{1,2})\/(\d{4})/);
    return m ? new Date(Number(m[3]), Number(m[2]) - 1, Number(m[1]), 23, 59, 59) : null;
  };
  for (const s of dsHK) {
    const a = parseVn(s.ngay_bat_dau_hk);
    const b = parseVn(s.ngay_ket_thuc_hk);
    if (a && b && now >= a && now <= b) {
      current = s;
      break;
    }
  }
  if (!current) current = dsHK[0] || null;
  log(`Hoc ky hien tai: ${current ? JSON.stringify({ hoc_ky: current.hoc_ky, ten_hoc_ky: current.ten_hoc_ky }) : 'khong co'}`);

  if (current) {
    const hocKy = current.hoc_ky;
    await call('tkb-tuan', 'POST', 'sch/w-locdstkbtuanusertheohocky', {
      json: {
        filter: { hoc_ky: hocKy, ten_hoc_ky: '', is_xem_tkb_chung: false },
        additional: { paging: { limit: 100, page: 1 }, ordering: [{ name: null, order_type: null }] },
      },
      token,
    });
    // Thu TKB hoc ky voi cac loai doi tuong kha di
    const dsDT = doituong && doituong.data && Array.isArray(doituong.data.ds_doi_tuong_tkb) ? doituong.data.ds_doi_tuong_tkb : [];
    const loais = [...new Set(dsDT.map((d) => d.loai_doi_tuong))].slice(0, 4);
    if (!loais.length) loais.push(1, 2);
    for (const loai of loais) {
      await call(`tkb-hocky-loai-${loai}`, 'POST', 'sch/w-locdstkbhockytheodoituong', {
        json: { hoc_ky: hocKy, loai_doi_tuong: loai, id_du_lieu: null },
        token,
      });
    }
  }

  // 4. Diem ren luyen
  const hkDgrl = await call('dgrl-hocky', 'POST', 'srm/w-lochockydanhgia', { rawBody: '""', token });
  await call('dgrl-setting', 'POST', 'srm/w-locsettingxemdiemdg', { rawBody: '""', token });
  await call('bang-diem', 'POST', 'srm/w-locdsdiemsinhvien?hien_thi_mon_theo_hkdk=false', { rawBody: '""', token });
  await call('dgrl-danhsach-hk', 'POST', 'report/w-locdanhsachhockydgrl', {
    json: {
      filter: { is_tieng_anh: null },
      additional: { paging: { limit: 100, page: 1 }, ordering: [{ name: 'hoc_ky', order_type: 1 }] },
    },
    token,
  });
  await call('dgrl-hoanthanh', 'POST', 'srm/w-kiemtrahoanthanhdg', { json: { ma_sinh_vien: username }, token });

  const hocKyDgrl =
    hkDgrl && hkDgrl.data && hkDgrl.data.hoc_ky_dgrl ? hkDgrl.data.hoc_ky_dgrl.hoc_ky : null;
  if (hocKyDgrl !== null && hocKyDgrl !== undefined) {
    await call('dgrl-chitiet', 'POST', 'sms/w-locdanhsachcauhoidgrl', {
      json: {
        nhhk: hocKyDgrl,
        ma_sinh_vien: username,
        is_sinh_vien: true,
        is_cvht: false,
        is_can_bo_khoa: false,
      },
      token,
    });
  }

  fs.writeFileSync(path.join(OUT, '_summary.txt'), summary.join('\n'));
  console.log('\n=== XONG. Du lieu da luu trong thu muc probe-out ===');
}

main().catch((e) => {
  console.error('Loi khong mong doi:', e);
  process.exit(1);
});
