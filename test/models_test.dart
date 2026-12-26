import 'package:flutter_test/flutter_test.dart';
import 'package:tnut_portal_app/models.dart';

void main() {
  group('parseFlexibleDate', () {
    test('dd/MM/yyyy', () {
      expect(parseFlexibleDate('09/09/2024'), DateTime(2024, 9, 9));
    });
    test('dd/MM/yyyy HH:mm:ss', () {
      expect(parseFlexibleDate('09/09/2024 06:45:00'), DateTime(2024, 9, 9));
    });
    test('ISO yyyy-MM-ddTHH:mm:ss', () {
      expect(parseFlexibleDate('2024-09-09T00:00:00'), DateTime(2024, 9, 9));
    });
    test('ISO yyyy-MM-dd', () {
      expect(parseFlexibleDate('2024-12-31'), DateTime(2024, 12, 31));
    });
    test('không hợp lệ trả về null', () {
      expect(parseFlexibleDate(''), isNull);
      expect(parseFlexibleDate(null), isNull);
      expect(parseFlexibleDate('abc'), isNull);
    });
  });

  group('stripHtml', () {
    test('bỏ thẻ và giải mã thực thể', () {
      expect(
        stripHtml('<p>Điểm <b>rèn luyện</b>&nbsp;tốt &amp; đầy đủ</p>'),
        'Điểm rèn luyện tốt & đầy đủ',
      );
    });
    test('br thành xuống dòng', () {
      expect(stripHtml('Dòng 1<br/>Dòng 2'), 'Dòng 1\nDòng 2');
    });
  });

  group('ScheduleData.fromJson', () {
    final json = <String, dynamic>{
      'is_show_tiet': true,
      'is_show_gio_ket_thuc': true,
      'thong_bao': 'Nghỉ lễ 02/09',
      'ds_tiet_trong_ngay': [
        {'tiet': 1, 'gio_bat_dau': '06:45', 'gio_ket_thuc': '07:30'},
        {'tiet': 2, 'gio_bat_dau': '07:30', 'gio_ket_thuc': '08:15'},
      ],
      'ds_tuan_tkb': [
        {
          'tuan_hoc_ky': 1,
          'ngay_bat_dau': '09/09/2024',
          'ngay_ket_thuc': '15/09/2024',
          'ds_thoi_khoa_bieu': [
            {
              'id_tkb': 'a1',
              'ngay_hoc': '2024-09-09T00:00:00',
              'thu_kieu_so': '2',
              'tiet_bat_dau': 1,
              'so_tiet': 3,
              'gio_bat_dau': '06:45',
              'gio_ket_thuc': '09:15',
              'ma_mon': 'MAT101',
              'ten_mon': 'Giải tích 1',
              'ma_nhom': '01',
              'ma_to_th': '1',
              'ma_phong': 'A301',
              'dia_chi_co_so': 'Cơ sở Thái Nguyên',
              'ten_giang_vien': 'Nguyễn Văn B',
              'is_nghi_day': false,
              'is_day_bu': false,
            },
            {
              'id_tkb': 'a2',
              'ngay_hoc': '2024-09-10',
              'thu_kieu_so': 3,
              'tiet_bat_dau': 4,
              'so_tiet': 2,
              'gio_bat_dau': '09:30',
              'gio_ket_thuc': '11:15',
              'ma_mon': 'PHY101',
              'ten_mon': 'Vật lý đại cương',
              'ma_phong': 'B202',
              'is_nghi_day': true,
              'ly_do_nghi_day': 'Giảng viên bận',
            },
          ],
        },
        {
          'tuan_hoc_ky': 2,
          'ngay_bat_dau': '16/09/2024',
          'ngay_ket_thuc': '22/09/2024',
          'ds_thoi_khoa_bieu': [],
        },
      ],
    };

    test('đọc tiết, tuần, thông báo', () {
      final data = ScheduleData.fromJson(json);
      expect(data.tietTrongNgay.length, 2);
      expect(data.tietTrongNgay.first.gioBatDau, '06:45');
      expect(data.weeks.length, 2);
      expect(data.thongBao, 'Nghỉ lễ 02/09');
      expect(data.weeks.first.tuanHocKy, 1);
      expect(data.weeks.first.start, DateTime(2024, 9, 9));
      expect(data.weeks.first.items.length, 2);
    });

    test('đọc môn học và sắp xếp theo thứ, tiết', () {
      final data = ScheduleData.fromJson(json);
      final first = data.weeks.first.items.first;
      expect(first.monHoc, 'Giải tích 1');
      expect(first.thu, 2);
      expect(first.tietBatDau, 1);
      expect(first.soTiet, 3);
      expect(first.tietKetThuc, 3);
      expect(first.tietLabel, 'Tiết 1-3');
      expect(first.maPhong, 'A301');
      expect(first.ngayHoc, DateTime(2024, 9, 9));
      final second = data.weeks.first.items[1];
      expect(second.isNghiDay, isTrue);
      expect(second.lyDoNghiDay, 'Giảng viên bận');
    });

    test('nhãn khoảng ngày tuần', () {
      final data = ScheduleData.fromJson(json);
      expect(data.weeks[0].dateRangeLabel, '09 - 15/09/2024');
      expect(data.weeks[1].dateRangeLabel, '16 - 22/09/2024');
    });
  });

  group('ConductResult.fromJson', () {
    final json = <String, dynamic>{
      'diem_ren_luyen': '88.5',
      'xep_loai_ren_luyen': 'Tốt',
      'ghi_chu_sv': '<p>Đã hoàn thành</p>',
      'ghi_chu_cap_nhat': '',
      'is_ReadOnly': true,
      'ds_nhom_cau_hoi': [
        {
          'stt_group_nhom': 2,
          'ten_nhom': 'Học tập',
          'tong_diem_tu_danh_gia': 30,
          'tong_diem_toi_da': 35,
          'ds_cau_hoi': [
            {
              'id_cau_hoi': 'c1',
              'so_thu_tu': '1.1',
              'noi_dung': '<p>Chấp hành <b>nội quy</b></p>',
              'diem_toi_da': 10,
              'diem_tu_danh_gia': 10,
              'is_vi_pham': false,
            },
          ],
        },
        {
          'stt_group_nhom': 1,
          'tong_diem_tu_danh_gia': 20,
          'tong_diem_toi_da': 25,
          'ds_cau_hoi': <dynamic>[],
        },
      ],
    };

    test('đọc điểm, xếp loại, nhóm và tiêu chí', () {
      final r = ConductResult.fromJson(json);
      expect(r.hasData, isTrue);
      expect(r.diemRenLuyen, 88.5);
      expect(r.xepLoai, 'Tốt');
      expect(r.ghiChuSv, 'Đã hoàn thành');
      expect(r.groups.length, 2);
      expect(r.groups.first.stt, 1);
      expect(r.groups.first.title, 'Nhóm 1');
      expect(r.groups.last.title, 'Học tập');
      expect(r.groups.last.cauHoi.first.noiDungSach, 'Chấp hành nội quy');
      expect(r.groups.last.cauHoi.first.diemTuDanhGia, 10);
    });

    test('dữ liệu rỗng', () {
      final r = ConductResult.fromJson(null);
      expect(r.hasData, isFalse);
      expect(r.groups, isEmpty);
      expect(r.diemRenLuyen, 0);
    });
  });

  test('Semester.fromJson', () {
    final s = Semester.fromJson({
      'hoc_ky': 20241,
      'ten_hoc_ky': 'Học kỳ 1 năm học 2024-2025',
      'ngay_bat_dau_hk': '09/09/2024',
      'ngay_ket_thuc_hk': '12/01/2025',
    });
    expect(s.rawHocKy, 20241);
    expect(s.displayName, 'Học kỳ 1 năm học 2024-2025');
    expect(s.start, DateTime(2024, 9, 9));
    expect(s.end, DateTime(2025, 1, 12));
  });

  test('formatDecimal', () {
    expect(formatDecimal(88), '88');
    expect(formatDecimal(88.5), '88,5');
    expect(formatDecimal(null), '—');
  });
}
