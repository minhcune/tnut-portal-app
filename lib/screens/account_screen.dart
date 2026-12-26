import 'package:material_ui/material_ui.dart';

import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'link_tnut_screen.dart';

/// Tab tài khoản: thông tin tài khoản ứng dụng, liên kết TNUT, đăng xuất.
class AccountScreen extends StatelessWidget {
  final AppStore store;
  const AccountScreen({super.key, required this.store});

  Future<bool> _confirm(
    BuildContext context, {
    required String title,
    required String message,
    required String action,
    bool destructive = false,
  }) async {
    final res = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            style: destructive
                ? FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFB91C1C),
                    foregroundColor: Colors.white,
                  )
                : null,
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(action),
          ),
        ],
      ),
    );
    return res ?? false;
  }

  Future<void> _unlink(BuildContext context) async {
    final ok = await _confirm(
      context,
      title: 'Hủy liên kết TNUT?',
      message:
          'Ứng dụng sẽ xóa phiên đăng nhập TNUT đã lưu trên thiết bị. Bạn có thể liên kết lại bất cứ lúc nào.',
      action: 'Hủy liên kết',
      destructive: true,
    );
    if (!ok) return;
    await store.unlinkTnut();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đã hủy liên kết tài khoản TNUT.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _logout(BuildContext context) async {
    final ok = await _confirm(
      context,
      title: 'Đăng xuất?',
      message:
          'Bạn sẽ cần đăng nhập lại tài khoản ứng dụng để xem thời khóa biểu và điểm rèn luyện.',
      action: 'Đăng xuất',
      destructive: true,
    );
    if (!ok) return;
    await store.logout();
  }

  void _openLink(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => LinkTnutScreen(store: store)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: appBackground,
        surfaceTintColor: Colors.transparent,
        title: Text(
          'Tài khoản',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: tnutNavy,
          ),
        ),
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final account = store.currentAccount;
          final tnut = store.tnutSession;
          if (account == null) return const SizedBox.shrink();
          final source = account.displayName.isNotEmpty
              ? account.displayName
              : account.username;
          final initial = source.isEmpty ? '?' : source.substring(0, 1).toUpperCase();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
            children: [
              AppCard(
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: theme.colorScheme.primaryContainer,
                      child: Text(
                        initial,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: theme.colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            account.displayName,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '@${account.username}',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Tài khoản ứng dụng (lưu trên thiết bị)',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              _sectionTitle(context, 'TÀI KHOẢN TNUT'),
              const SizedBox(height: 8),
              if (tnut == null)
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.link_off_rounded,
                            color: theme.colorScheme.outline,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Chưa liên kết tài khoản TNUT. Liên kết để xem thời khóa biểu và điểm rèn luyện.',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        onPressed: () => _openLink(context),
                        icon: const Icon(Icons.login_rounded),
                        label: const Text('Liên kết TNUT'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CircleAvatar(
                            radius: 22,
                            backgroundColor:
                                const Color(0xFF15803D).withValues(alpha: 0.12),
                            child: const Icon(
                              Icons.verified_user_rounded,
                              color: Color(0xFF15803D),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  tnut.fullName.isNotEmpty
                                      ? tnut.fullName
                                      : tnut.userName,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (tnut.userName.isNotEmpty &&
                                    tnut.fullName.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 2),
                                    child: Text(
                                      tnut.userName,
                                      style: theme.textTheme.bodyMedium?.copyWith(
                                        color: theme.colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF15803D)
                                        .withValues(alpha: 0.10),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: const Text(
                                    'Đã liên kết',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF15803D),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _openLink(context),
                              icon: const Icon(Icons.sync_rounded, size: 18),
                              label: const Text('Liên kết lại'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _unlink(context),
                              icon: const Icon(Icons.link_off_rounded, size: 18),
                              label: const Text('Hủy liên kết'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFFB91C1C),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 20),
              _sectionTitle(context, 'THÔNG TIN ỨNG DỤNG'),
              const SizedBox(height: 8),
              AppCard(
                child: Column(
                  children: [
                    _infoRow(
                      context,
                      icon: Icons.cloud_outlined,
                      title: 'Nguồn dữ liệu',
                      text:
                          'Thời khóa biểu và điểm rèn luyện được tải trực tiếp từ cổng TNUT (portal.tnut.edu.vn).',
                    ),
                    const Divider(height: 22, color: Color(0xFFEEF2F7)),
                    _infoRow(
                      context,
                      icon: Icons.shield_outlined,
                      title: 'Bảo mật',
                      text:
                          'Mật khẩu ứng dụng được băm có muối trước khi lưu. Mật khẩu TNUT chỉ dùng để đăng nhập và không được lưu lại.',
                    ),
                    const Divider(height: 22, color: Color(0xFFEEF2F7)),
                    _infoRow(
                      context,
                      icon: Icons.info_outline_rounded,
                      title: 'Phiên bản',
                      text: '1.0.0',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              OutlinedButton.icon(
                onPressed: () => _logout(context),
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Đăng xuất tài khoản ứng dụng'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  foregroundColor: const Color(0xFFB91C1C),
                  side: const BorderSide(color: Color(0xFFF0B4B4)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
              color: const Color(0xFF64748B),
            ),
      ),
    );
  }

  Widget _infoRow(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String text,
  }) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: tnutBlue),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                text,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
