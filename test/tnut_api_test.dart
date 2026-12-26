import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tnut_portal_app/tnut_api.dart';

const _jsonHeaders = {'content-type': 'application/json; charset=utf-8'};

http.Response jsonResponse(Object body, [int status = 200]) {
  return http.Response(jsonEncode(body), status, headers: _jsonHeaders);
}

String? headerOf(http.Request req, String name) {
  for (final e in req.headers.entries) {
    if (e.key.toLowerCase() == name.toLowerCase()) return e.value;
  }
  return null;
}

void main() {
  group('TnutApi.login', () {
    test('gửi đúng form đăng nhập và đọc phiên', () async {
      late http.Request captured;
      final client = MockClient((req) async {
        captured = req;
        return jsonResponse({
          'code': 200,
          'access_token': 'acc1',
          'refresh_token': 'ref1',
          'userName': 'sv001',
          'FullName': 'Nguyễn Văn A',
          'name': 'Nguyễn Văn A',
        });
      });
      final api = TnutApi(client: client);
      final session = await api.login(username: 'sv001', password: 'secret');

      expect(session.accessToken, 'acc1');
      expect(session.refreshToken, 'ref1');
      expect(session.userName, 'sv001');
      expect(session.fullName, 'Nguyễn Văn A');

      expect(captured.method, 'POST');
      expect(captured.url.toString(), 'https://portal.tnut.edu.vn/api/auth/login');
      expect(headerOf(captured, 'content-type'), startsWith('application/x-www-form-urlencoded'));
      expect(headerOf(captured, 'origin'), 'https://portal.tnut.edu.vn');
      expect(headerOf(captured, 'referer'), 'https://portal.tnut.edu.vn/');
      expect(headerOf(captured, 'user-agent'), contains('Mozilla/5.0'));
      final form = Uri.splitQueryString(captured.body);
      expect(form['grant_type'], 'password');
      expect(form['username'], 'sv001');
      expect(form['password'], 'secret');
      expect(form['uri'], 'https://portal.tnut.edu.vn/#/');
      expect(form['vaitro'], '');
      expect(form['mgr'], '0');
    });

    test('HTTP 400 kèm JSON code 403 trả về thông báo tiếng Việt', () async {
      final client = MockClient((req) async {
        return jsonResponse({
          'code': 403,
          'message': 'Đăng nhập không thành công. Vui lòng kiểm tra tên đăng nhập và mật khẩu.',
        }, 400);
      });
      final api = TnutApi(client: client);
      await expectLater(
        api.login(username: 'sv001', password: 'sai'),
        throwsA(
          isA<TnutException>().having(
            (e) => e.message,
            'message',
            contains('Đăng nhập không thành công'),
          ),
        ),
      );
    });

    test('phản hồi không phải JSON báo lỗi hợp lệ', () async {
      final client = MockClient((req) async => http.Response('<html>Bad gateway</html>', 502));
      final api = TnutApi(client: client);
      await expectLater(
        api.login(username: 'sv001', password: 'x'),
        throwsA(isA<TnutException>()),
      );
    });
  });

  group('TnutApi dữ liệu', () {
    test('chưa có phiên thì báo cần liên kết', () async {
      final client = MockClient((req) async => jsonResponse({'code': 200}));
      final api = TnutApi(client: client);
      await expectLater(
        api.fetchScheduleSemesters(),
        throwsA(isA<TnutAuthException>()),
      );
    });

    test('tự refresh token khi gặp 401 rồi thử lại', () async {
      var scheduleCalls = 0;
      var refreshCalls = 0;
      final client = MockClient((req) async {
        if (req.url.path.endsWith('auth/login')) {
          refreshCalls++;
          final form = Uri.splitQueryString(req.body);
          expect(form['grant_type'], 'refresh_token');
          expect(form['refresh_token'], 'ref1');
          return jsonResponse({
            'code': 200,
            'access_token': 'acc2',
            'refresh_token': 'ref2',
          });
        }
        scheduleCalls++;
        if (scheduleCalls == 1) {
          expect(headerOf(req, 'authorization'), 'Bearer acc1');
          return jsonResponse({'code': 401, 'message': 'Unauthorized'}, 401);
        }
        expect(headerOf(req, 'authorization'), 'Bearer acc2');
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        expect(body['filter']['hoc_ky'], 20241);
        return jsonResponse({
          'code': 200,
          'data': {
            'thong_bao': '',
            'ds_tiet_trong_ngay': [
              {'tiet': 1, 'gio_bat_dau': '06:45', 'gio_ket_thuc': '07:30'},
            ],
            'ds_tuan_tkb': [
              {
                'tuan_hoc_ky': 1,
                'ngay_bat_dau': '09/09/2024',
                'ngay_ket_thuc': '15/09/2024',
                'ds_thoi_khoa_bieu': [
                  {
                    'ma_mon': 'MAT101',
                    'ten_mon': 'Giải tích 1',
                    'thu_kieu_so': 2,
                    'tiet_bat_dau': 1,
                    'so_tiet': 3,
                    'ngay_hoc': '2024-09-09',
                  },
                ],
              },
            ],
          },
        });
      });

      final updates = <TnutSession>[];
      final api = TnutApi(
        client: client,
        session: const TnutSession(
          accessToken: 'acc1',
          refreshToken: 'ref1',
          userName: 'sv001',
          fullName: 'Nguyễn Văn A',
        ),
        onSessionUpdated: (s) async => updates.add(s),
      );
      final data = await api.fetchSchedule(20241);
      expect(scheduleCalls, 2);
      expect(refreshCalls, 1);
      expect(updates.length, 1);
      expect(updates.single.accessToken, 'acc2');
      expect(updates.single.refreshToken, 'ref2');
      expect(data.weeks.single.items.single.monHoc, 'Giải tích 1');
    });

    test('refresh thất bại thì ném TnutAuthException', () async {
      final client = MockClient((req) async {
        if (req.url.path.endsWith('auth/login')) {
          return jsonResponse({'code': 403, 'message': 'refresh token hết hạn'}, 400);
        }
        return jsonResponse({'code': 401, 'message': 'Unauthorized'}, 401);
      });
      final api = TnutApi(
        client: client,
        session: const TnutSession(
          accessToken: 'acc1',
          refreshToken: 'ref1',
          userName: 'sv001',
          fullName: 'A',
        ),
      );
      await expectLater(
        api.fetchConductSemesters(),
        throwsA(isA<TnutAuthException>()),
      );
    });

    test('lỗi nghiệp vụ trong envelope được chuyển thành TnutException', () async {
      final client = MockClient((req) async {
        return jsonResponse({'code': 500, 'message': 'Không tìm thấy dữ liệu'});
      });
      final api = TnutApi(
        client: client,
        session: const TnutSession(
          accessToken: 'acc1',
          refreshToken: 'ref1',
          userName: 'sv001',
          fullName: 'A',
        ),
      );
      await expectLater(
        api.fetchConduct(20241, 'sv001'),
        throwsA(
          isA<TnutException>().having(
            (e) => e.message,
            'message',
            'Không tìm thấy dữ liệu',
          ),
        ),
      );
    });

    test('lấy danh sách học kỳ điểm rèn luyện và chi tiết', () async {
      final client = MockClient((req) async {
        expect(headerOf(req, 'authorization'), 'Bearer acc1');
        if (req.url.path.endsWith('report/w-locdanhsachhockydgrl')) {
          return jsonResponse({
            'code': 200,
            'data': {
              'ds_hoc_ky': [
                {
                  'hoc_ky': 20232,
                  'ten_hoc_ky': 'Học kỳ 2 năm 2023-2024',
                  'hiendiensv': 0,
                },
                {
                  'hoc_ky': 20241,
                  'ten_hoc_ky': 'Học kỳ 1 năm 2024-2025',
                  'hiendiensv': 1,
                },
              ],
            },
          });
        }
        if (req.url.path.endsWith('sms/w-locdanhsachcauhoidgrl')) {
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          expect(body['nhhk'], 20241);
          expect(body['ma_sinh_vien'], 'sv001');
          expect(body['is_sinh_vien'], true);
          expect(body['is_cvht'], false);
          expect(body['is_can_bo_khoa'], false);
          return jsonResponse({
            'code': 200,
            'data': {
              'diem_ren_luyen': 85,
              'xep_loai_ren_luyen': 'Tốt',
              'ds_nhom_cau_hoi': [
                {
                  'stt_group_nhom': 1,
                  'tong_diem_tu_danh_gia': 85,
                  'tong_diem_toi_da': 100,
                  'ds_cau_hoi': <dynamic>[],
                },
              ],
            },
          });
        }
        return jsonResponse({'code': 404, 'message': 'not found'}, 404);
      });
      final api = TnutApi(
        client: client,
        session: const TnutSession(
          accessToken: 'acc1',
          refreshToken: 'ref1',
          userName: 'sv001',
          fullName: 'A',
        ),
      );
      final semesters = await api.fetchConductSemesters();
      expect(semesters.length, 2);
      // Học kỳ có hiendiensv cao hơn (học kỳ hiện tại) đứng đầu.
      expect(semesters.first.rawHocKy, 20241);
      final result = await api.fetchConduct(semesters.first.rawHocKy, 'sv001');
      expect(result.diemRenLuyen, 85);
      expect(result.xepLoai, 'Tốt');
      expect(result.groups.single.title, 'Nhóm 1');
    });
  });
}
