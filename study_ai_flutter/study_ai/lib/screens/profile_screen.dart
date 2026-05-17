// lib/screens/profile_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../providers/app_provider.dart';
import '../widgets/common_widgets.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: GradientHeader(
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                  child: Column(children: [
                    Row(children: [
                      Text('Profile', style: GoogleFonts.syne(
                          color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                      const Spacer(),
                      if (provider.isPremium) const PremiumBadge(),
                    ]),
                    const SizedBox(height: 20),
                    // Avatar
                    Container(
                      width: 80, height: 80,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white.withOpacity(0.4), width: 2),
                      ),
                      child: const Icon(Icons.person_outline, color: Colors.white, size: 42),
                    ),
                    const SizedBox(height: 12),
                    Text('Student', style: GoogleFonts.syne(
                        color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(provider.xpLevel, style: GoogleFonts.dmSans(color: Colors.white70, fontSize: 13)),
                    const SizedBox(height: 14),
                    // XP bar
                    _XPBar(xp: provider.totalXP),
                  ]),
                ),
              ),
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
            sliver: SliverList(delegate: SliverChildListDelegate([

              // Stats
              SectionTitle('Your Stats'),
              GridView.count(
                crossAxisCount: 2, shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 10, mainAxisSpacing: 10,
                childAspectRatio: 1.4,
                children: [
                  StatCard(label: 'Day streak', value: '${provider.streakDays}',
                      icon: Icons.local_fire_department_outlined, color: AppColors.accent),
                  StatCard(label: 'Total XP', value: '${provider.totalXP}',
                      icon: Icons.bolt_outlined, color: AppColors.purple),
                  StatCard(label: 'Cards mastered', value: '${provider.knownCards}',
                      icon: Icons.check_circle_outline, color: AppColors.success),
                  StatCard(label: 'Sessions done', value: '${provider.completedSessions}',
                      icon: Icons.task_alt_outlined, color: AppColors.brand),
                ],
              ),

              const SizedBox(height: 24),

              // Premium card
              if (!provider.isPremium) _PremiumCard(
                onUpgrade: () {
                  provider.setPremium(true);
                  showSuccess(context, '🎉 Welcome to studyAI Premium!');
                },
              ),

              if (provider.isPremium) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFFFFB347), Color(0xFFFFD700)],
                        begin: Alignment.topLeft, end: Alignment.bottomRight),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(children: [
                    const Icon(Icons.workspace_premium, color: Colors.white, size: 28),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Premium Active', style: GoogleFonts.syne(
                          color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
                      Text('Unlimited AI queries · All features unlocked',
                          style: GoogleFonts.dmSans(color: Colors.white70, fontSize: 12)),
                    ])),
                  ]),
                ),
                const SizedBox(height: 24),
              ],

              // Settings
              SectionTitle('Settings'),
              _SettingsGroup(items: [
                _SettingsItem(
                  icon: Icons.dark_mode_outlined,
                  label: 'Dark Mode',
                  trailing: Switch(
                    value: Theme.of(context).brightness == Brightness.dark,
                    onChanged: (_) {},
                    activeColor: AppColors.brand,
                  ),
                ),
                _SettingsItem(
                  icon: Icons.notifications_outlined,
                  label: 'Study Reminders',
                  trailing: Switch(value: true, onChanged: (_) {}, activeColor: AppColors.brand),
                ),
                _SettingsItem(
                  icon: Icons.volume_up_outlined,
                  label: 'Voice Explanations',
                  trailing: Switch(value: true, onChanged: (_) {}, activeColor: AppColors.brand),
                ),
                _SettingsItem(
                  icon: Icons.wifi_off_outlined,
                  label: 'Offline Mode',
                  trailing: Switch(value: false, onChanged: (_) {}, activeColor: AppColors.brand),
                ),
              ]),

              const SizedBox(height: 16),

              _SettingsGroup(items: [
                _SettingsItem(
                  icon: Icons.help_outline,
                  label: 'Help & Support',
                  onTap: () {},
                ),
                _SettingsItem(
                  icon: Icons.privacy_tip_outlined,
                  label: 'Privacy Policy',
                  onTap: () {},
                ),
                _SettingsItem(
                  icon: Icons.star_outline,
                  label: 'Rate studyAI',
                  onTap: () {},
                ),
              ]),

              const SizedBox(height: 16),

              // App version
              Center(child: Text('studyAI v1.0.0 · Made with ❤️',
                  style: GoogleFonts.dmSans(fontSize: 12, color: AppColors.textHint))),
            ])),
          ),
        ],
      ),
    );
  }
}

// ─── XP Bar ───────────────────────────────────────────────────────────────────

class _XPBar extends StatelessWidget {
  final int xp;
  const _XPBar({required this.xp});

  @override
  Widget build(BuildContext context) {
    const levels = [0, 500, 1500, 3000, 6000, 10000];
    int levelIdx = 0;
    for (int i = 0; i < levels.length - 1; i++) {
      if (xp >= levels[i]) levelIdx = i;
    }
    final current = levels[levelIdx];
    final next = levelIdx < levels.length - 1 ? levels[levelIdx + 1] : levels.last;
    final progress = (xp - current) / (next - current);

    return Column(children: [
      Row(children: [
        Text('$xp XP', style: GoogleFonts.dmSans(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
        const Spacer(),
        Text('$next XP', style: GoogleFonts.dmSans(color: Colors.white60, fontSize: 12)),
      ]),
      const SizedBox(height: 6),
      ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: LinearProgressIndicator(
          value: progress.clamp(0.0, 1.0),
          backgroundColor: Colors.white.withOpacity(0.2),
          valueColor: const AlwaysStoppedAnimation(Color(0xFFFFD166)),
          minHeight: 6,
        ),
      ),
    ]);
  }
}

// ─── Premium Card ─────────────────────────────────────────────────────────────

class _PremiumCard extends StatelessWidget {
  final VoidCallback onUpgrade;
  const _PremiumCard({required this.onUpgrade});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1B4FD8), Color(0xFF534AB7)],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.workspace_premium, color: Color(0xFFFFD700), size: 24),
          const SizedBox(width: 8),
          Text('Upgrade to Premium',
              style: GoogleFonts.syne(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
        ]),
        const SizedBox(height: 12),
        ...['Unlimited AI queries daily', 'Advanced quiz modes', 'PDF batch summarization',
          'Priority AI response speed', 'Offline flashcards sync'].map((f) => Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(children: [
            const Icon(Icons.check_circle, color: Color(0xFF4ADE80), size: 16),
            const SizedBox(width: 8),
            Text(f, style: GoogleFonts.dmSans(color: Colors.white, fontSize: 13)),
          ]),
        )),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: onUpgrade,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFFD700),
              foregroundColor: const Color(0xFF1B4FD8),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: Text('Upgrade — \$4.99/month',
                style: GoogleFonts.syne(fontWeight: FontWeight.w800, fontSize: 15)),
          ),
        ),
      ]),
    );
  }
}

// ─── Settings Group ───────────────────────────────────────────────────────────

class _SettingsGroup extends StatelessWidget {
  final List<_SettingsItem> items;
  const _SettingsGroup({required this.items});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Column(
        children: items.asMap().entries.map((e) {
          final item = e.value;
          final isLast = e.key == items.length - 1;
          return Column(children: [
            ListTile(
              leading: Container(
                width: 36, height: 36,
                decoration: BoxDecoration(
                  color: AppColors.brandLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(item.icon, color: AppColors.brand, size: 18),
              ),
              title: Text(item.label, style: GoogleFonts.dmSans(fontSize: 14, fontWeight: FontWeight.w500)),
              trailing: item.trailing ?? (item.onTap != null
                  ? const Icon(Icons.chevron_right, color: AppColors.textHint, size: 20)
                  : null),
              onTap: item.onTap,
            ),
            if (!isLast) const Divider(height: 0, indent: 66),
          ]);
        }).toList(),
      ),
    );
  }
}

class _SettingsItem {
  final IconData icon;
  final String label;
  final Widget? trailing;
  final VoidCallback? onTap;

  const _SettingsItem({
    required this.icon, required this.label,
    this.trailing, this.onTap,
  });
}
