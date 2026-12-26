import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../tnut_api.dart';
import '../widgets.dart';
import 'link_tnut_screen.dart';

/// Tab thời khóa biểu: chọn học kỳ, chọn tuần, xem lịch theo ngày.
class ScheduleScreen extends StatefulWidget {
  final AppStore store;
  const ScheduleScreen({super.key, required this.store});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  AppStore get _store => widget.store;

  bool _wasLinked = false;
  bool _loadingSemesters = false;
  String? _semesterError;
  List<Semester> _semesters = [];
  int _semesterIndex = 0;

  bool _loadingWeeks = false;
  String? _weekError;
  ScheduleData? _data;
  List<WeekSchedule> _weeks = [];
  int _weekIndex = 0;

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
        _data = null;
        _weeks = [];
        _weekIndex = 0;
        _loadingSemesters = false;
        _loadingWeeks = false;
        _semesterError = null;
        _weekError = null;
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

  bool _containsToday(DateTime? start, DateTime? end) {
    if (start == null || end == null) return false;
    final now = dateOnly(DateTime.now());
    return !now.isBefore(dateOnly(start)) && !now.isAfter(dateOnly(end));
  }

  Future<void> _loadSemesters() async {
    final api = _api();
    setState(() {
      _loadingSemesters = true;
      _semesterError = null;
      _weekError = null;
    });
    try {
      final list = await api.fetchScheduleSemesters();
      if (!mounted) return;
      if (list.isEmpty) {
        setState(() {
          _semesters = [];
          _loadingSemesters = false;
          _data = null;
          _weeks = [];
        });
        return;
      }
      var idx = list.indexWhere((s) => _containsToday(s.start, s.end));
      if (idx < 0) idx = 0;
      setState(() {
        _semesters = list;
        _semesterIndex = idx;
        _loadingSemesters = false;
        _data = null;
        _weeks = [];
        _weekIndex = 0;
      });
      await _loadWeeks();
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

  int _pickWeekIndex(List<WeekSchedule> weeks) {
    if (weeks.isEmpty) return 0;
    for (var i = 0; i < weeks.length; i++) {
      if (_containsToday(weeks[i].start, weeks[i].end)) return i;
    }
    for (var i = 0; i < weeks.length; i++) {
      if (weeks[i].items.isNotEmpty) return i;
    }
    return 0;
  }

  Future<void> _loadWeeks({bool showSpinner = true}) async {
    if (_semesters.isEmpty) return;
    final semester = _semesters[_semesterIndex];
    final api = _api();
    if (showSpinner) {
      setState(() {
        _loadingWeeks = true;
        _weekError = null;
      });
    }
    try {
      final data = await api.fetchSchedule(semester.rawHocKy);
      if (!mounted) return;
      final weeks = List<WeekSchedule>.from(data.weeks);
      setState(() {
        _data = data;
        _weeks = weeks;
        _weekIndex = _pickWeekIndex(weeks);
        _loadingWeeks = false;
        _weekError = null;
      });
    } on TnutAuthException catch (e) {
      if (!mounted) return;
      setState(() => _loadingWeeks = false);
      _expireSession(e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingWeeks = false;
        _weekError = _messageFor(e);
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
      _data = null;
      _weeks = [];
      _weekIndex = 0;
      _weekError = null;
    });
    _loadWeeks();
  }

  void _changeWeek(int delta) {
    final next = _weekIndex + delta;
    if (next < 0 || next >= _weeks.length) return;
    setState(() => _weekIndex = next);
  }

  String _shortTime(String value) {
    final s = value.trim();
    final m = RegExp(r'^(\d{1,2}:\d{2})').firstMatch(s);
    return m?.group(1) ?? s;
  }

  int _dayKey(ClassItem item) {
    final d = item.ngayHoc;
    if (d != null) return d.weekday + 1;
    final thu = item.thu;
    if (thu == 1) return 8;
    return thu;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: appBackground,
        surfaceTintColor: Colors.transparent,
        title: Text(
          'Thời khóa biểu',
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
        title: 'Không tải được thời khóa biểu',
        message: _semesterError,
        actionLabel: 'Thử lại',
        onAction: _loadSemesters,
      );
    }
    if (_semesters.isEmpty) {
      return MessageView(
        icon: Icons.event_busy_rounded,
        title: 'Chưa có học kỳ nào',
        message: 'Tài khoản TNUT này chưa có dữ liệu thời khóa biểu.',
        actionLabel: 'Tải lại',
        onAction: _loadSemesters,
      );
    }

    final notice = _data?.thongBao ?? '';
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
        if (notice.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF7E6),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFF2D08A)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.campaign_outlined,
                    size: 20,
                    color: Color(0xFF9A6700),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      stripHtml(notice),
                      style: const TextStyle(
                        color: Color(0xFF7A5200),
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        Expanded(child: _buildContent(context)),
      ],
    );
  }

  Widget _buildContent(BuildContext context) {
    if (_loadingWeeks) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_weekError != null) {
      return MessageView(
        icon: Icons.cloud_off_rounded,
        title: 'Không tải được lịch tuần',
        message: _weekError,
        actionLabel: 'Thử lại',
        onAction: () => _loadWeeks(),
      );
    }
    if (_weeks.isEmpty) {
      return MessageView(
        icon: Icons.event_busy_rounded,
        title: 'Học kỳ này chưa có lịch',
        message: 'Chưa có tuần học nào được công bố cho học kỳ đã chọn.',
        actionLabel: 'Tải lại',
        onAction: () => _loadWeeks(),
      );
    }
    final week = _weeks[_weekIndex];
    return Column(
      children: [
        _weekNavigator(context, week),
        Expanded(child: _weekList(context, week)),
      ],
    );
  }

  Widget _weekNavigator(BuildContext context, WeekSchedule week) {
    final theme = Theme.of(context);
    final isCurrent = _containsToday(week.start, week.end);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
      child: Row(
        children: [
          IconButton.filledTonal(
            tooltip: 'Tuần trước',
            onPressed: _weekIndex > 0 ? () => _changeWeek(-1) : null,
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Expanded(
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      week.tuanHocKy > 0
                          ? 'Tuần ${week.tuanHocKy}'
                          : 'Tuần ${_weekIndex + 1}',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: tnutNavy,
                      ),
                    ),
                    if (isCurrent) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: tnutBlue.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          'Tuần này',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: tnutBlue,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                if (week.dateRangeLabel.isNotEmpty)
                  Text(
                    week.dateRangeLabel,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          IconButton.filledTonal(
            tooltip: 'Tuần sau',
            onPressed:
                _weekIndex < _weeks.length - 1 ? () => _changeWeek(1) : null,
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }

  Widget _weekList(BuildContext context, WeekSchedule week) {
    final items = week.items;
    return RefreshIndicator(
      onRefresh: () => _loadWeeks(showSpinner: false),
      child: items.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(24, 64, 24, 24),
              children: [
                Icon(
                  Icons.beach_access_rounded,
                  size: 52,
                  color: Theme.of(context).colorScheme.outline,
                ),
                const SizedBox(height: 12),
                Text(
                  'Tuần này không có lịch học',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Kéo xuống để tải lại hoặc chọn tuần khác.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              ],
            )
          : ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
              children: _buildDaySections(context, items),
            ),
    );
  }

  List<Widget> _buildDaySections(BuildContext context, List<ClassItem> items) {
    final groups = <int, List<ClassItem>>{};
    for (final it in items) {
      groups.putIfAbsent(_dayKey(it), () => []).add(it);
    }
    final days = groups.keys.toList()..sort();
    final widgets = <Widget>[];
    for (final day in days) {
      final dayItems = groups[day]!
        ..sort((a, b) => a.tietBatDau.compareTo(b.tietBatDau));
      final date = dayItems
          .map((e) => e.ngayHoc)
          .firstWhere((d) => d != null, orElse: () => null);
      widgets.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 12, 2, 8),
          child: Row(
            children: [
              Container(
                width: 4,
                height: 18,
                decoration: BoxDecoration(
                  color: tnutBlue,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                weekdayName(day),
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: tnutNavy,
                    ),
              ),
              if (date != null) ...[
                const SizedBox(width: 6),
                Text(
                  '· ${formatDdMm(date)}',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              ],
              const Spacer(),
              Text(
                '${dayItems.length} môn',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
            ],
          ),
        ),
      );
      for (final item in dayItems) {
        widgets.add(_classCard(context, item));
      }
    }
    return widgets;
  }

  Widget _meta(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: const Color(0xFF64748B)),
        const SizedBox(width: 4),
        Text(
          text,
          style: const TextStyle(fontSize: 13, color: Color(0xFF475569)),
        ),
      ],
    );
  }

  Widget _badge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }

  Widget _classCard(BuildContext context, ClassItem item) {
    final color = courseColor(item.maMon);
    final start = _shortTime(item.gioBatDau);
    final end = _shortTime(item.gioKetThuc);
    final timeRange = start.isNotEmpty && end.isNotEmpty
        ? '$start - $end'
        : (start.isNotEmpty ? start : '');
    final badges = <Widget>[
      if (item.isNghiDay) _badge('Nghỉ', const Color(0xFFB91C1C)),
      if (item.isDayBu) _badge('Học bù', const Color(0xFF15803D)),
      if (item.isDangDuyetNghiDay)
        _badge('Chờ duyệt nghỉ', const Color(0xFFB45309)),
      if (item.isHkLienTruoc) _badge('HK trước', const Color(0xFF64748B)),
    ];
    final maInfo = [
      if (item.maMon.isNotEmpty) item.maMon,
      if (item.maNhom.isNotEmpty) 'Nhóm ${item.maNhom}',
      if (item.maToTh.isNotEmpty) 'Tổ ${item.maToTh}',
    ].join(' · ');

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
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 5, color: color),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 11, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              item.tietLabel,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: color,
                              ),
                            ),
                          ),
                          if (timeRange.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            Text(
                              timeRange,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF475569),
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (badges.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Wrap(spacing: 6, runSpacing: 4, children: badges),
                      ],
                      const SizedBox(height: 8),
                      Text(
                        item.monHoc,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              height: 1.25,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 14,
                        runSpacing: 5,
                        children: [
                          if (item.maPhong.isNotEmpty)
                            _meta(Icons.meeting_room_outlined, item.maPhong),
                          if (item.tenGiangVien.isNotEmpty)
                            _meta(
                              Icons.person_outline_rounded,
                              item.tenGiangVien,
                            ),
                          if (item.diaChiCoSo.isNotEmpty)
                            _meta(
                              Icons.location_on_outlined,
                              item.diaChiCoSo,
                            )
                          else if (item.tenDvpc.isNotEmpty)
                            _meta(
                              Icons.location_on_outlined,
                              item.tenDvpc,
                            ),
                          if (maInfo.isNotEmpty)
                            _meta(Icons.tag_rounded, maInfo),
                        ],
                      ),
                      if (item.isNghiDay && item.lyDoNghiDay.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Lý do nghỉ: ${item.lyDoNghiDay}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFFB91C1C),
                            height: 1.35,
                          ),
                        ),
                      ],
                      if (item.ghiChu.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          item.ghiChu,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF64748B),
                            height: 1.35,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
