import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../tnut_api.dart';
import '../widgets.dart';
import 'link_tnut_screen.dart';

/// Tab điểm rèn luyện: chọn học kỳ, xem tổng điểm, xếp loại và chi tiết tiêu chí.
class ConductScreen extends StatefulWidget {
  final AppStore store;
  const ConductScreen({super.key, required this.store});

  @override
  State<ConductScreen> createState() => _ConductScreenState();
}

class _ConductScreenState extends State<ConductScreen> {
  AppStore get _store => widget.store;

  bool _wasLinked = false;
  bool _loadingSemesters = false;
  String? _semesterError;
  List<Semester> _semesters = [];
  int _semesterIndex = 0;

  bool _loadingResult = false;
  String? _resultError;
  ConductResult? _result;

  @override
  void initState() {
    super.initState();
    _wasLinked = _store.isTnutLinked;
    _store.addListener(_onStoreChanged);
    if (_wasLinked) _loadSemesters();
  }

  @override
  void dispose() {
    _store.removeListener(_onStoreChanged);
    super.dispose();
  }

  TnutApi _api() => TnutApi(
        session: _store.tnutSession,
        onSessionUpdated: _store.linkTnut,
      );

  void _onStoreChanged() {
    if (!mounted) return;
    final linked = _store.isTnutLinked;
    if (linked && !_wasLinked) {
      _wasLinked = true;
      _loadSemesters();
    } else if (!linked && _wasLinked) {
      _wasLinked = false;
      setState(() {
        _semesters = [];
        _semesterIndex = 0;
        _result = null;
        _loadingSemesters = false;
        _loadingResult = false;
        _semesterError = null;
        _resultError = null;
      });
    } else {
      setState(() {});
    }
  }

  String _messageFor(Object e) {
    if (e is TnutException) return e.message;
    return 'Đã có lỗi xảy ra. Vui lòng thử lại.';
  }

  void _expireSession(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
    _store.unlinkTnut();
  }

  void _openLink() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => LinkTnutScreen(store: _store)),
    );
  }

  Future<void> _loadSemesters() async {
    final api = _api();
    setState(() {
      _loadingSemesters = true;
      _semesterError = null;
      _resultError = null;
    });
    try {
      final list = await api.fetchConductSemesters();
      if (!mounted) return;
      if (list.isEmpty) {
        setState(() {
          _semesters = [];
          _loadingSemesters = false;
          _result = null;
        });
        return;
      }
      setState(() {
        _semesters = list;
        _semesterIndex = 0;
        _loadingSemesters = false;
        _result = null;
      });
      await _loadResult();
    } on TnutAuthException catch (e) {
      if (!mounted) return;
      setState(() => _loadingSemesters = false);
      _expireSession(e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingSemesters = false;
        _semesterError = _messageFor(e);
      });
    } finally {
      api.close();
    }
  }

  Future<void> _loadResult({bool showSpinner = true}) async {
    if (_semesters.isEmpty) return;
    final semester = _semesters[_semesterIndex];
    final maSinhVien = _store.tnutSession?.userName ?? '';
    final api = _api();
    if (showSpinner) {
      setState(() {
        _loadingResult = true;
        _resultError = null;
      });
    }
    try {
      final result = await api.fetchConduct(semester.rawHocKy, maSinhVien);
      if (!mounted) return;
      setState(() {
        _result = result;
        _loadingResult = false;
        _resultError = null;
      });
    } on TnutAuthException catch (e) {
      if (!mounted) return;
      setState(() => _loadingResult = false);
      _expireSession(e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingResult = false;
        _resultError = _messageFor(e);
      });
    } finally {
      api.close();
    }
  }

  void _selectSemester(int index) {
    if (index == _semesterIndex || index < 0 || index >= _semesters.length) {
      return;
    }
    setState(() {
      _semesterIndex = index;
      _result = null;
      _resultError = null;
    });
    _loadResult();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: appBackground,
        surfaceTintColor: Colors.transparent,
        title: Text(
          'Điểm rèn luyện',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: tnutNavy,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Tải lại',
            onPressed: (_wasLinked && !_loadingSemesters)
                ? () => _loadSemesters()
                : null,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _wasLinked
          ? _buildLinkedBody(context)
          : LinkTnutPrompt(onLink: _openLink),
    );
  }

  Widget _buildLinkedBody(BuildContext context) {
    if (_loadingSemesters && _semesters.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_semesterError != null && _semesters.isEmpty) {
      return MessageView(
        icon: Icons.cloud_off_rounded,
        title: 'Không tải được điểm rèn luyện',
        message: _semesterError,
        actionLabel: 'Thử lại',
        onAction: _loadSemesters,
      );
    }
    if (_semesters.isEmpty) {
      return MessageView(
        icon: Icons.fact_check_outlined,
        title: 'Chưa có học kỳ đánh giá',
        message: 'Tài khoản TNUT này chưa có dữ liệu điểm rèn luyện.',
        actionLabel: 'Tải lại',
        onAction: _loadSemesters,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: SemesterDropdown(
            labels: [for (final s in _semesters) s.displayName],
            selectedIndex: _semesterIndex,
            onChanged: _selectSemester,
          ),
        ),
        Expanded(child: _buildResultArea(context)),
      ],
    );
  }

  Widget _buildResultArea(BuildContext context) {
    if (_loadingResult) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_resultError != null) {
      return MessageView(
        icon: Icons.cloud_off_rounded,
        title: 'Không tải được phiếu đánh giá',
        message: _resultError,
        actionLabel: 'Thử lại',
        onAction: () => _loadResult(),
      );
    }
    final result = _result;
    if (result == null) return const SizedBox.shrink();
    return RefreshIndicator(
      onRefresh: () => _loadResult(showSpinner: false),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          _summaryCard(context, result),
          const SizedBox(height: 18),
          if (result.groups.isEmpty)
            AppCard(
              child: Row(
                children: [
                  Icon(
                    Icons.hourglass_empty_rounded,
                    color: Theme.of(context).colorScheme.outline,
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Học kỳ này chưa có tiêu chí đánh giá điểm rèn luyện.',
                      style: TextStyle(height: 1.4),
                    ),
                  ),
                ],
              ),
            )
          else ...[
            Padding(
              padding: const EdgeInsets.only(left: 2, bottom: 8),
              child: Text(
                'Chi tiết tiêu chí (${result.groups.length} nhóm)',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: tnutNavy,
                    ),
              ),
            ),
            for (final g in result.groups) _groupCard(context, g),
          ],
        ],
      ),
    );
  }

  Widget _summaryCard(BuildContext context, ConductResult result) {
    final score = result.diemRenLuyen;
    final progress = (score / 100).clamp(0.0, 1.0).toDouble();
    final noteLines = <String>[
      if (result.ghiChuCapNhat.isNotEmpty) 'Ghi chú cập nhật: ${result.ghiChuCapNhat}',
      if (result.ghiChuSv.isNotEmpty) 'Ghi chú sinh viên: ${result.ghiChuSv}',
    ];
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [tnutBlue, tnutNavy],
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: tnutBlue.withValues(alpha: 0.28),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'ĐIỂM RÈN LUYỆN',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                formatDecimal(score),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 48,
                  fontWeight: FontWeight.w800,
                  height: 1,
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(left: 6, bottom: 7),
                child: Text(
                  '/ 100',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const Spacer(),
              if (result.xepLoai.isNotEmpty)
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: Colors.white24),
                    ),
                    child: Text(
                      'Xếp loại: ${result.xepLoai}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: Colors.white.withValues(alpha: 0.22),
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
          if (noteLines.isNotEmpty) ...[
            const SizedBox(height: 14),
            for (final line in noteLines)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  line,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  double? _primaryGroupScore(ConductGroup g) {
    return g.tongTuDanhGia ?? g.tongCvht ?? g.tongKhoa ?? g.tongTruong;
  }

  Widget _groupCard(BuildContext context, ConductGroup group) {
    final theme = Theme.of(context);
    final score = _primaryGroupScore(group);
    final scoreColor = conductRatingColor('');
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black.withValues(alpha: 0.05)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: theme.copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          title: Row(
            children: [
              Expanded(
                child: Text(
                  group.title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (score != null)
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: formatDecimal(score),
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: scoreColor,
                          fontSize: 15,
                        ),
                      ),
                      if (group.tongToiDa != null)
                        TextSpan(
                          text: '/${formatDecimal(group.tongToiDa)}',
                          style: const TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
          children: [
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (group.tongTuDanhGia != null)
                  _scoreChip('Tự ĐG', group.tongTuDanhGia, primary: true),
                if (group.tongCvht != null)
                  _scoreChip('CVHT', group.tongCvht),
                if (group.tongKhoa != null) _scoreChip('Khoa', group.tongKhoa),
                if (group.tongTruong != null)
                  _scoreChip('Trường', group.tongTruong),
                if (group.tongToiDa != null)
                  _scoreChip('Tối đa', group.tongToiDa, neutral: true),
              ],
            ),
            if (group.cauHoi.isNotEmpty) ...[
              const SizedBox(height: 10),
              const Divider(height: 1, color: Color(0xFFEEF2F7)),
            ],
            for (var i = 0; i < group.cauHoi.length; i++) ...[
              _criterionRow(context, group.cauHoi[i]),
              if (i < group.cauHoi.length - 1)
                const Divider(height: 1, color: Color(0xFFEEF2F7)),
            ],
            if (group.cauHoi.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 10),
                child: Text(
                  'Nhóm này chưa có tiêu chí chi tiết.',
                  style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _criterionRow(BuildContext context, ConductCriterion c) {
    final content = c.noiDungSach;
    final chips = <Widget>[
      _scoreChip('Tự ĐG', c.diemTuDanhGia, primary: true),
      if (c.diemCvht != null) _scoreChip('CVHT', c.diemCvht),
      if (c.diemKhoa != null) _scoreChip('Khoa', c.diemKhoa),
      if (c.diemTruong != null) _scoreChip('Trường', c.diemTruong),
      if (c.diemToiDa != null) _scoreChip('Tối đa', c.diemToiDa, neutral: true),
      if (c.isViPham) _scoreChip('Vi phạm', null, danger: true),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 26,
                child: Text(
                  c.soThuTu.isEmpty ? '•' : c.soThuTu,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: tnutBlue,
                    fontSize: 13,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  content.isEmpty ? '(Không có nội dung)' : content,
                  style: const TextStyle(fontSize: 13.5, height: 1.4),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Padding(
            padding: const EdgeInsets.only(left: 26),
            child: Wrap(spacing: 6, runSpacing: 6, children: chips),
          ),
        ],
      ),
    );
  }

  Widget _scoreChip(
    String label,
    double? value, {
    bool primary = false,
    bool neutral = false,
    bool danger = false,
  }) {
    final color = danger
        ? const Color(0xFFB91C1C)
        : neutral
            ? const Color(0xFF64748B)
            : primary
                ? tnutBlue
                : const Color(0xFF0F766E);
    final text = value == null
        ? label
        : '$label: ${formatDecimal(value)}';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.18)),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
