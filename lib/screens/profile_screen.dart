import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ember/core/theme/app_theme.dart';
import 'package:ember/models/user_profile.dart';
import 'package:ember/services/auth_service.dart';
import 'package:ember/services/notification_service.dart';
import 'package:ember/services/supabase_service.dart';
import 'package:ember/widgets/theme_toggle_widget.dart';
import 'package:ember/widgets/quit_plan_selector_sheet.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _authService = AuthService();
  final _supabaseService = SupabaseService();

  final _baselinePuffsController = TextEditingController();
  final _yearsSmokedController = TextEditingController();
  final _dailyGoalController = TextEditingController();

  String? _productType;
  String? _preferredStrategy;
  String? _primaryTrigger;

  UserProfile? _profile;
  bool _loading = true;
  bool _saving = false;

  final List<String> _productOptions = [
    'Vape / Pod System',
    'E-Cigarette',
    'Combustible Cigarette',
    'Nicotine Pouch / Oral',
  ];

  final List<String> _strategyOptions = [
    'Deep Breathing Exercises',
    'Drink Glass of Water',
    '5-Minute Delay Rule',
    'Physical Movement / Walk',
    'Distraction / Gaming',
  ];

  final List<String> _triggerOptions = [
    'Work / Daily Stress',
    'After Meals',
    'Morning Routine',
    'Socializing / Drinking',
    'Boredom / Inactivity',
  ];

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _baselinePuffsController.dispose();
    _yearsSmokedController.dispose();
    _dailyGoalController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    setState(() => _loading = true);
    final profile = await _supabaseService.getUserProfile();

    if (profile != null) {
      _profile = profile;
      _baselinePuffsController.text = profile.baselinePuffsPerDay?.toString() ?? '';
      _yearsSmokedController.text = profile.yearsSmokedOrVaped?.toString() ?? '';
      _dailyGoalController.text = profile.dailyPuffGoal?.toString() ?? '';
      _productType = profile.productType;
      _preferredStrategy = profile.preferredStrategy;
      _primaryTrigger = profile.primaryTrigger;
    }

    if (mounted) {
      setState(() => _loading = false);
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    final userId = _authService.userId;
    if (userId == null) return;

    setState(() => _saving = true);

    try {
      final updatedProfile = UserProfile(
        id: userId,
        createdAt: _profile?.createdAt ?? DateTime.now(),
        baselinePuffsPerDay: int.tryParse(_baselinePuffsController.text),
        yearsSmokedOrVaped: int.tryParse(_yearsSmokedController.text),
        dailyPuffGoal: int.tryParse(_dailyGoalController.text),
        productType: _productType,
        preferredStrategy: _preferredStrategy,
        primaryTrigger: _primaryTrigger,
        quitStrategy: _profile?.quitStrategy,
        planStartDate: _profile?.planStartDate,
        targetQuitDate: _profile?.targetQuitDate,
        weeklyReductionRate: _profile?.weeklyReductionRate,
      );

      final success = await _supabaseService.upsertUserProfile(updatedProfile);

      if (mounted) {
        if (success) {
          _profile = updatedProfile;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Profile updated successfully!'),
              backgroundColor: AppTheme.lowRiskColor,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to update profile.'),
              backgroundColor: AppTheme.highRiskColor,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: AppTheme.highRiskColor,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _confirmAndSignOut() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    final navigator = Navigator.of(context);
    await _authService.signOut();
    if (navigator.mounted && navigator.canPop()) {
      navigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _authService.currentUser;
    final email = user?.email ?? 'User';
    final initial = email.isNotEmpty ? email[0].toUpperCase() : 'U';
    final rawId = user?.id ?? '';
    final shortId = rawId.isEmpty
        ? 'N/A'
        : (rawId.length > 8 ? '${rawId.substring(0, 8)}...' : rawId);
    final completion = _profile?.profileCompletionPercentage ?? 0.5;
    final completionPct = (completion * 100).round();

    return Scaffold(
      appBar: AppBar(
        title: const Text('User Profile'),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: CuteThemeToggleWidget(),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            CircleAvatar(
                              radius: 36,
                              backgroundColor: AppTheme.primaryColor,
                              child: Text(
                                initial,
                                style: const TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              email,
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Account ID: $shortId',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: Colors.grey[600],
                                  ),
                            ),
                            const SizedBox(height: 16),
                            const Divider(),
                            const SizedBox(height: 12),

                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Profile Completeness',
                                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                                ),
                                Text(
                                  '$completionPct%',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: completionPct == 100
                                        ? AppTheme.lowRiskColor
                                        : AppTheme.primaryColor,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: completion,
                                minHeight: 8,
                                backgroundColor: Colors.grey[200],
                                color: completionPct == 100
                                    ? AppTheme.lowRiskColor
                                    : AppTheme.primaryColor,
                              ),
                            ),
                            if (completionPct < 100) ...[
                              const SizedBox(height: 8),
                              Text(
                                'Fill in missing details below to unlock personalized recommendations.',
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: Colors.grey[600],
                                    ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Active Quit Strategy & Plan Card
                    Card(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(
                          color: AppTheme.primaryColor.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: AppTheme.primaryColor.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(Icons.track_changes, color: AppTheme.primaryColor, size: 20),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Quit Strategy & Tapering Plan',
                                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                      ),
                                      Text(
                                        _profile?.quitPlan.strategyType.title ?? 'Gradual 10% Weekly Step-Down',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppTheme.primaryColor,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Daily Ceiling', style: TextStyle(fontSize: 11, color: Colors.grey[600])),
                                    Text(
                                      '${_profile?.effectiveDailyGoal ?? _profile?.dailyPuffGoal ?? 20} puffs/day',
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                    ),
                                  ],
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Target Session Gap', style: TextStyle(fontSize: 11, color: Colors.grey[600])),
                                    Text(
                                      '${_profile?.targetIntervalMinutes ?? 45} mins',
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                    ),
                                  ],
                                ),
                                OutlinedButton(
                                  onPressed: () async {
                                    if (_profile != null) {
                                      final updated = await QuitPlanSelectorSheet.show(
                                        context,
                                        profile: _profile!,
                                      );
                                      if (updated != null && mounted) {
                                        setState(() {
                                          _profile = updated;
                                          _dailyGoalController.text = updated.effectiveDailyGoal.toString();
                                          _baselinePuffsController.text = updated.baselinePuffsPerDay?.toString() ?? '';
                                        });
                                      }
                                    }
                                  },
                                  style: OutlinedButton.styleFrom(
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  child: const Text('Change Plan'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    Text(
                      'Usage & Goal Baseline',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 12),

                    TextFormField(
                      controller: _baselinePuffsController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Baseline Puffs Per Day',
                        prefixIcon: Icon(Icons.local_fire_department),
                        border: OutlineInputBorder(),
                        helperText: 'Your estimated daily usage before using EMBER',
                      ),
                      validator: (val) {
                        if (val == null || val.isEmpty) return 'Please enter baseline usage';
                        final parsed = int.tryParse(val);
                        if (parsed == null || parsed <= 0) return 'Enter a valid positive number';
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _yearsSmokedController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Years Vaping / Smoking',
                        prefixIcon: Icon(Icons.history),
                        border: OutlineInputBorder(),
                      ),
                      validator: (val) {
                        if (val == null || val.isEmpty) return 'Please enter years';
                        final parsed = int.tryParse(val);
                        if (parsed == null || parsed < 0 || parsed > 100) {
                          return 'Enter a valid number (0-100)';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _dailyGoalController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Daily Puff Reduction Goal',
                        prefixIcon: Icon(Icons.flag),
                        border: OutlineInputBorder(),
                        helperText: 'Target daily max puffs (optional)',
                      ),
                      validator: (val) {
                        if (val == null || val.isEmpty) return null;
                        final parsed = int.tryParse(val);
                        if (parsed == null || parsed < 0) return 'Enter a valid number';
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),

                    Text(
                      'Additional Profile Details',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 12),

                    DropdownButtonFormField<String>(
                      initialValue: _productOptions.contains(_productType) ? _productType : null,
                      decoration: const InputDecoration(
                        labelText: 'Product / Device Type',
                        prefixIcon: Icon(Icons.devices),
                        border: OutlineInputBorder(),
                      ),
                      items: _productOptions
                          .map((opt) => DropdownMenuItem(value: opt, child: Text(opt)))
                          .toList(),
                      onChanged: (val) => setState(() => _productType = val),
                    ),
                    const SizedBox(height: 16),

                    DropdownButtonFormField<String>(
                      initialValue: _strategyOptions.contains(_preferredStrategy) ? _preferredStrategy : null,
                      decoration: const InputDecoration(
                        labelText: 'Preferred Coping Strategy',
                        prefixIcon: Icon(Icons.health_and_safety),
                        border: OutlineInputBorder(),
                      ),
                      items: _strategyOptions
                          .map((opt) => DropdownMenuItem(value: opt, child: Text(opt)))
                          .toList(),
                      onChanged: (val) => setState(() => _preferredStrategy = val),
                    ),
                    const SizedBox(height: 16),

                    DropdownButtonFormField<String>(
                      initialValue: _triggerOptions.contains(_primaryTrigger) ? _primaryTrigger : null,
                      decoration: const InputDecoration(
                        labelText: 'Primary Craving Trigger',
                        prefixIcon: Icon(Icons.psychology),
                        border: OutlineInputBorder(),
                      ),
                      items: _triggerOptions
                          .map((opt) => DropdownMenuItem(value: opt, child: Text(opt)))
                          .toList(),
                      onChanged: (val) => setState(() => _primaryTrigger = val),
                    ),
                    const SizedBox(height: 28),

                    ElevatedButton.icon(
                      onPressed: _saving ? null : _saveProfile,
                      icon: const Icon(Icons.save),
                      label: const Text(
                        'Save Profile Changes',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        backgroundColor: AppTheme.primaryColor,
                        foregroundColor: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 12),

                    OutlinedButton.icon(
                      onPressed: () async {
                        await NotificationService().requestPermissions();
                        final sent = await NotificationService().showCravingAlert(
                          predictedMinutes: 10,
                          bypassCooldown: true,
                        );
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              sent
                                  ? 'Test craving alert sent!'
                                  : 'Notifications require Android/iOS device support.',
                            ),
                            backgroundColor: sent ? AppTheme.lowRiskColor : AppTheme.moderateRiskColor,
                          ),
                        );
                      },
                      icon: const Icon(Icons.notifications_active_outlined),
                      label: const Text('Enable & Test Craving Alerts'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                    const SizedBox(height: 12),

                    OutlinedButton.icon(
                      onPressed: _confirmAndSignOut,
                      icon: const Icon(Icons.logout, color: Colors.red),
                      label: const Text('Logout Account', style: TextStyle(color: Colors.red)),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.red),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
