// Các model dữ liệu dùng trong ứng dụng, bám theo JSON thật của cổng TNUT.

int? asInt(dynamic v) {
  if (v == null) return null;
  if (v is int) return v;
  if (v is double) return v.round();
  if (v is bool) return v ? 1 : 0;
  final s = v.toString().trim();
  if (s.isEmpty) return null;
  return int.tryParse(s) ?? double.tryParse(s)?.round();
}

double? asDouble(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  if (v is bool) return v ? 1 : 0;
  final s = v.toString().trim().replaceAll(',', '.');
  if (s.isEmpty) return null;
  return double.tryParse(s);
}

String asString(dynamic v) {
  if (v == null) return '';
  return v.toString().trim();
}

bool asBool(dynamic v) {
  if (v is bool) return v;
  if (v is num) return v != 0;
  final s = asString(v).toLowerCase();
  return s == 'true' || s == '1';
}

/// Đọc ngày theo nhiều định dạng: dd/MM/yyyy, dd/MM/yyyy HH:mm:ss,
/// yyyy-MM-dd, yyyy-MM-ddTHH:mm:ss.
DateTime? parseFlexibleDate(dynamic v) {
  final s = asString(v);
  if (s.isEmpty) return null;
  final dmy = RegExp(r'^(\d{1,2})[/-](\d{1,2})[/-](\d{4})').firstMatch(s);
  if (dmy != null) {
    return DateTime(
      int.parse(dmy.group(3)!),
      int.parse(dmy.group(2)!),
      int.parse(dmy.group(1)!),
    );
  }
  final ymd = RegExp(r'^(\d{4})[/-](\d{1,2})[/-](\d{1,2})').firstMatch(s);
  if (ymd != null) {
    return DateTime(
      int.parse(ymd.group(1)!),
      int.parse(ymd.group(2)!),
      int.parse(ymd.group(3)!),
    );
  }
  return DateTime.tryParse(s);
}

/// Bỏ thẻ HTML và giải mã một số thực thể thường gặp.
String stripHtml(String input) {
  if (input.isEmpty) return '';
  var s = input;
  s = s.replaceAll(RegExp(r'<\s*br\s*/?>', caseSensitive: false), '\n');
  s = s.replaceAll(RegExp(r'<\s*/\s*(p|div|li|tr)\s*>', caseSensitive: false), '\n');
  s = s.replaceAll(RegExp(r'<[^>]*>'), ' ');
  s = s
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&apos;', "'");
  s = s.replaceAll(RegExp(r'[ \t]+'), ' ');
  s = s.replaceAll(RegExp(r'\s*\n\s*'), '\n');
  return s.trim();
}

String formatDecimal(num? v) {
  if (v == null) return '—';
  final d = v.toDouble();
  if (d == d.roundToDouble()) return d.round().toString();
  return d.toStringAsFixed(1).replaceAll('.', ',');
}

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

String two(int n) => n.toString().padLeft(2, '0');

String formatDdMm(DateTime? d) => d == null ? '' : '${two(d.day)}/${two(d.month)}';

String formatDdMmYyyy(DateTime? d) =>
    d == null ? '' : '${two(d.day)}/${two(d.month)}/${d.year}';

const weekdayNames = <int, String>{
  2: 'Thứ 2',
  3: 'Thứ 3',
  4: 'Thứ 4',
  5: 'Thứ 5',
  6: 'Thứ 6',
  7: 'Thứ 7',
  8: 'Chủ nhật',
};

String weekdayName(int? thu) => weekdayNames[thu] ?? 'Khác';

/// Học kỳ (dùng cho cả TKB và điểm rèn luyện).
class Semester {
  final dynamic rawHocKy;
  final String tenHocKy;
  final DateTime? start;
  final DateTime? end;
  final double? hienDienSv;

  const Semester({
    required this.rawHocKy,
    required this.tenHocKy,
    this.start,
    this.end,
    this.hienDienSv,
  });

  String get key => '$rawHocKy';

  String get displayName =>
      tenHocKy.isNotEmpty ? tenHocKy : 'Học kỳ $rawHocKy';

  factory Semester.fromJson(Map<String, dynamic> json) {
    return Semester(
      rawHocKy: json['hoc_ky'] ?? json['nhhk'] ?? json['id_hoc_ky'] ?? '',
      tenHocKy: asString(
        json['ten_hoc_ky'] ?? json['ten_hk'] ?? json['ten'] ?? '',
      ),
      start: parseFlexibleDate(
        json['ngay_bat_dau_hk'] ?? json['ngay_bat_dau'] ?? json['tu_ngay'],
      ),
      end: parseFlexibleDate(
        json['ngay_ket_thuc_hk'] ?? json['ngay_ket_thuc'] ?? json['den_ngay'],
      ),
      hienDienSv: asDouble(json['hiendiensv']),
    );
  }
}

/// Một tiết trong ngày (khung giờ do nhà trường trả về).
class TietInfo {
  final int tiet;
  final String gioBatDau;
  final String gioKetThuc;

  const TietInfo({
    required this.tiet,
    required this.gioBatDau,
    required this.gioKetThuc,
  });

  factory TietInfo.fromJson(Map<String, dynamic> json) => TietInfo(
        tiet: asInt(json['tiet']) ?? 0,
        gioBatDau: asString(json['gio_bat_dau']),
        gioKetThuc: asString(json['gio_ket_thuc']),
      );
}

/// Một môn học trong thời khóa biểu tuần.
class ClassItem {
  final String idTkb;
  final DateTime? ngayHoc;
  final int thu;
  final int tietBatDau;
  final int soTiet;
  final String gioBatDau;
  final String gioKetThuc;
  final String maMon;
  final String tenMon;
  final String maNhom;
  final String maToTh;
  final String maPhong;
  final String diaChiCoSo;
  final String tenGiangVien;
  final String maLop;
  final String tenDvpc;
  final String ghiChu;
  final bool isHkLienTruoc;
  final bool isNghiDay;
  final bool isDayBu;
  final bool isDangDuyetNghiDay;
  final String lyDoNghiDay;

  const ClassItem({
    required this.idTkb,
    required this.ngayHoc,
    required this.thu,
    required this.tietBatDau,
    required this.soTiet,
    required this.gioBatDau,
    required this.gioKetThuc,
    required this.maMon,
    required this.tenMon,
    required this.maNhom,
    required this.maToTh,
    required this.maPhong,
    required this.diaChiCoSo,
    required this.tenGiangVien,
    required this.maLop,
    required this.tenDvpc,
    required this.ghiChu,
    required this.isHkLienTruoc,
    required this.isNghiDay,
    required this.isDayBu,
    required this.isDangDuyetNghiDay,
    required this.lyDoNghiDay,
  });

  int get tietKetThuc => soTiet > 0 ? tietBatDau + soTiet - 1 : tietBatDau;

  String get tietLabel =>
      soTiet > 1 ? 'Tiết $tietBatDau-$tietKetThuc' : 'Tiết $tietBatDau';

  String get monHoc => tenMon.isNotEmpty ? tenMon : maMon;

  factory ClassItem.fromJson(Map<String, dynamic> json) {
    return ClassItem(
      idTkb: asString(json['id_tkb']),
      ngayHoc: parseFlexibleDate(json['ngay_hoc']),
      thu: asInt(json['thu_kieu_so']) ?? 0,
      tietBatDau: asInt(json['tiet_bat_dau']) ?? 0,
      soTiet: asInt(json['so_tiet']) ?? 0,
      gioBatDau: asString(json['gio_bat_dau']),
      gioKetThuc: asString(json['gio_ket_thuc']),
      maMon: asString(json['ma_mon']),
      tenMon: asString(json['ten_mon']),
      maNhom: asString(json['ma_nhom']),
      maToTh: asString(json['ma_to_th']),
      maPhong: asString(json['ma_phong']),
      diaChiCoSo: asString(json['dia_chi_co_so']),
      tenGiangVien: asString(json['ten_giang_vien']),
      maLop: asString(json['ma_lop']),
      tenDvpc: asString(json['ten_dvpc']),
      ghiChu: asString(json['gc_kqdk']),
      isHkLienTruoc: asBool(json['is_hk_lien_truoc']),
      isNghiDay: asBool(json['is_nghi_day']),
      isDayBu: asBool(json['is_day_bu']),
      isDangDuyetNghiDay: asBool(json['is_dang_duyet_nghi_day']),
      lyDoNghiDay: asString(json['ly_do_nghi_day']),
    );
  }
}

/// Thời khóa biểu của một tuần.
class WeekSchedule {
  final int tuanHocKy;
  final DateTime? start;
  final DateTime? end;
  final List<ClassItem> items;

  const WeekSchedule({
    required this.tuanHocKy,
    required this.start,
    required this.end,
    required this.items,
  });

  String get dateRangeLabel {
    if (start == null && end == null) return '';
    if (start != null && end != null) {
      final sameMonth = start!.month == end!.month && start!.year == end!.year;
      if (sameMonth) {
        return '${two(start!.day)} - ${two(end!.day)}/${two(end!.month)}/${end!.year}';
      }
      return '${formatDdMm(start)} - ${formatDdMmYyyy(end)}';
    }
    return formatDdMmYyyy(start ?? end);
  }

  factory WeekSchedule.fromJson(Map<String, dynamic> json) {
    final rawItems = json['ds_thoi_khoa_bieu'];
    final items = <ClassItem>[];
    if (rawItems is List) {
      for (final it in rawItems) {
        if (it is Map) {
          items.add(ClassItem.fromJson(Map<String, dynamic>.from(it)));
        }
      }
    }
    items.sort((a, b) {
      final c = a.thu.compareTo(b.thu);
      if (c != 0) return c;
      return a.tietBatDau.compareTo(b.tietBatDau);
    });
    return WeekSchedule(
      tuanHocKy: asInt(json['tuan_hoc_ky']) ?? 0,
      start: parseFlexibleDate(json['ngay_bat_dau']),
      end: parseFlexibleDate(json['ngay_ket_thuc']),
      items: items,
    );
  }
}

/// Toàn bộ dữ liệu TKB tuần của một học kỳ.
class ScheduleData {
  final List<TietInfo> tietTrongNgay;
  final List<WeekSchedule> weeks;
  final String thongBao;
  final bool isShowTiet;
  final bool isShowGioKetThuc;

  const ScheduleData({
    required this.tietTrongNgay,
    required this.weeks,
    required this.thongBao,
    required this.isShowTiet,
    required this.isShowGioKetThuc,
  });

  factory ScheduleData.fromJson(Map<String, dynamic> json) {
    final tiet = <TietInfo>[];
    final rawTiet = json['ds_tiet_trong_ngay'];
    if (rawTiet is List) {
      for (final it in rawTiet) {
        if (it is Map) {
          tiet.add(TietInfo.fromJson(Map<String, dynamic>.from(it)));
        }
      }
    }
    tiet.sort((a, b) => a.tiet.compareTo(b.tiet));

    final weeks = <WeekSchedule>[];
    final rawWeeks = json['ds_tuan_tkb'];
    if (rawWeeks is List) {
      for (final it in rawWeeks) {
        if (it is Map) {
          weeks.add(WeekSchedule.fromJson(Map<String, dynamic>.from(it)));
        }
      }
    }
    return ScheduleData(
      tietTrongNgay: tiet,
      weeks: weeks,
      thongBao: asString(json['thong_bao']),
      isShowTiet: json['is_show_tiet'] == null ? true : asBool(json['is_show_tiet']),
      isShowGioKetThuc: json['is_show_gio_ket_thuc'] == null
          ? true
          : asBool(json['is_show_gio_ket_thuc']),
    );
  }
}

/// Một tiêu chí trong phiếu điểm rèn luyện.
class ConductCriterion {
  final String idCauHoi;
  final String soThuTu;
  final String noiDung;
  final double? diemToiDa;
  final double? diemTuDanhGia;
  final double? diemCvht;
  final double? diemKhoa;
  final double? diemTruong;
  final bool isViPham;

  const ConductCriterion({
    required this.idCauHoi,
    required this.soThuTu,
    required this.noiDung,
    required this.diemToiDa,
    required this.diemTuDanhGia,
    required this.diemCvht,
    required this.diemKhoa,
    required this.diemTruong,
    required this.isViPham,
  });

  String get noiDungSach => stripHtml(noiDung);

  factory ConductCriterion.fromJson(Map<String, dynamic> json) {
    return ConductCriterion(
      idCauHoi: asString(json['id_cau_hoi']),
      soThuTu: asString(json['so_thu_tu']),
      noiDung: asString(json['noi_dung']),
      diemToiDa: asDouble(json['diem_toi_da']),
      diemTuDanhGia: asDouble(json['diem_tu_danh_gia']),
      diemCvht: asDouble(json['diem_cvht']),
      diemKhoa: asDouble(json['diem_khoa']),
      diemTruong: asDouble(json['diem_truong']),
      isViPham: asBool(json['is_vi_pham']),
    );
  }
}

/// Một nhóm tiêu chí đánh giá điểm rèn luyện.
class ConductGroup {
  final int stt;
  final String tenNhom;
  final double? tongTuDanhGia;
  final double? tongCvht;
  final double? tongKhoa;
  final double? tongTruong;
  final double? tongToiDa;
  final List<ConductCriterion> cauHoi;

  const ConductGroup({
    required this.stt,
    required this.tenNhom,
    required this.tongTuDanhGia,
    required this.tongCvht,
    required this.tongKhoa,
    required this.tongTruong,
    required this.tongToiDa,
    required this.cauHoi,
  });

  String get title => tenNhom.isNotEmpty ? tenNhom : 'Nhóm $stt';

  factory ConductGroup.fromJson(Map<String, dynamic> json) {
    String pickTitle() {
      const keys = [
        'ten_nhom',
        'ten_nhom_cau_hoi',
        'ten_tieu_chi',
        'ten_danh_muc',
        'ten_muc',
        'ten',
        'title',
        'group_name',
        'noi_dung',
      ];
      for (final k in keys) {
        final v = asString(json[k]);
        if (v.isNotEmpty) return stripHtml(v);
      }
      return '';
    }

    final list = <ConductCriterion>[];
    final raw = json['ds_cau_hoi'];
    if (raw is List) {
      for (final it in raw) {
        if (it is Map) {
          list.add(ConductCriterion.fromJson(Map<String, dynamic>.from(it)));
        }
      }
    }
    return ConductGroup(
      stt: asInt(json['stt_group_nhom']) ?? 0,
      tenNhom: pickTitle(),
      tongTuDanhGia: asDouble(json['tong_diem_tu_danh_gia']),
      tongCvht: asDouble(json['tong_diem_cvht']),
      tongKhoa: asDouble(json['tong_diem_khoa']),
      tongTruong: asDouble(json['tong_diem_truong']),
      tongToiDa: asDouble(json['tong_diem_toi_da']),
      cauHoi: list,
    );
  }
}

/// Kết quả điểm rèn luyện của một học kỳ.
class ConductResult {
  final double diemRenLuyen;
  final String xepLoai;
  final String ghiChuSv;
  final String ghiChuCapNhat;
  final bool isReadOnly;
  final bool hasData;
  final List<ConductGroup> groups;

  const ConductResult({
    required this.diemRenLuyen,
    required this.xepLoai,
    required this.ghiChuSv,
    required this.ghiChuCapNhat,
    required this.isReadOnly,
    required this.hasData,
    required this.groups,
  });

  factory ConductResult.fromJson(Map<String, dynamic>? json) {
    if (json == null || json.isEmpty) {
      return const ConductResult(
        diemRenLuyen: 0,
        xepLoai: '',
        ghiChuSv: '',
        ghiChuCapNhat: '',
        isReadOnly: true,
        hasData: false,
        groups: [],
      );
    }
    final groups = <ConductGroup>[];
    final raw = json['ds_nhom_cau_hoi'];
    if (raw is List) {
      for (final it in raw) {
        if (it is Map) {
          groups.add(ConductGroup.fromJson(Map<String, dynamic>.from(it)));
        }
      }
    }
    groups.sort((a, b) => a.stt.compareTo(b.stt));
    return ConductResult(
      diemRenLuyen: asDouble(json['diem_ren_luyen']) ?? 0,
      xepLoai: asString(json['xep_loai_ren_luyen']),
      ghiChuSv: stripHtml(asString(json['ghi_chu_sv'])),
      ghiChuCapNhat: stripHtml(asString(json['ghi_chu_cap_nhat'])),
      isReadOnly: json['is_ReadOnly'] == null ? true : asBool(json['is_ReadOnly']),
      hasData: true,
      groups: groups,
    );
  }
}
