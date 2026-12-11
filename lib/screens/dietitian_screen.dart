import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/ai_gateway.dart';
import '../services/ai_service.dart';
import '../services/offline_db_service.dart';
import '../services/rate_limiter.dart';
import '../services/storage_service.dart';
import '../providers/theme_provider.dart';
import '../providers/user_provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../services/translation_service.dart';
import 'paywall_screen.dart';

class DietitianScreen extends ConsumerStatefulWidget {
  final String? initialPrompt;
  final Future<void> Function(String)? onSendOverride;
  const DietitianScreen({
    super.key,
    this.initialPrompt,
    this.onSendOverride,
  });

  @override
  ConsumerState<DietitianScreen> createState() => _DietitianScreenState();
}

class _DietitianScreenState extends ConsumerState<DietitianScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ClientRateLimiter _sendLimiter = ClientRateLimiter(
    cooldown: const Duration(seconds: 3),
    maxPerWindow: 10,
    window: const Duration(minutes: 1),
  );
  List<Map<String, dynamic>> _messages = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadMessages();
  }

  Future<void> _loadMessages() async {
    final msgs = await OfflineDBService.getDietitianMessages();
    if (mounted) {
      setState(() {
        _messages = List<Map<String, dynamic>>.from(msgs);
      });
      _scrollToBottom();

      if (widget.initialPrompt != null &&
          widget.initialPrompt!.trim().isNotEmpty &&
          ref.read(userPlanProvider) != UserPlan.free) {
        final prompt = widget.initialPrompt!.trim();
        _controller.text = prompt;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _sendMessage();
        });
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage() async {
    if (_isLoading) return;
    if (ref.read(userPlanProvider) == UserPlan.free &&
        widget.onSendOverride == null) {
      return;
    }
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    if (widget.onSendOverride != null) {
      _controller.clear();
      setState(() {
        _messages.add({'role': 'user', 'content': text});
      });
      _scrollToBottom();
      await widget.onSendOverride!(text);
      return;
    }

    final lang = ref.read(languageProvider);
    if (!_sendLimiter.tryAcquire()) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(TranslationService.tr(lang, 'rate_limit_cooldown')),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    _controller.clear();

    // Optimistic UI update
    final userMsg = {'role': 'user', 'content': text};
    setState(() {
      _messages.add(userMsg);
      _isLoading = true;
    });
    _scrollToBottom();

    // Save to SQLite
    await OfflineDBService.saveDietitianMessage('user', text);

    // Prepare context
    final history = ref.read(storageProvider);
    final scanContext = history.map((e) => {
      'name': e.productName,
      'score': e.healthScore,
      'date': e.timestamp.toIso8601String().split('T')[0],
    }).toList();

    // The chat history (excluding the one we just added to the end for optimistic UI)
    final aiChatHistory = _messages.take(_messages.length - 1).toList();

    final profile = ref.read(healthProfileProvider);
    final plan = ref.read(userPlanProvider);

    try {
      final response = await AIService.chatWithGeneralDietitian(
        text,
        scanContext,
        aiChatHistory,
        healthGoal: profile.name,
        userPlan: plan.name,
        language: lang,
      );

      // Save AI response
      await OfflineDBService.saveDietitianMessage('assistant', response);

      if (mounted) {
        setState(() {
          _messages.add({'role': 'assistant', 'content': response});
          _isLoading = false;
        });
        _scrollToBottom();
      }
    } on AiLimitReachedException catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      final msg = e.isBurst
          ? TranslationService.tr(lang, 'rate_limit_burst')
              .replaceAll('{sec}', '${e.retryAfterSeconds ?? 30}')
          : TranslationService.tr(lang, 'rate_limit_daily');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppTheme.coralAction,
        ),
      );
    } catch (e) {
      debugPrint('DietitianScreen send error: $e');
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(TranslationService.tr(lang, 'rate_limit_cooldown')),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backgroundColor = AppTheme.getBackgroundColor(context);
    final textColor = Theme.of(context).textTheme.bodyLarge?.color ?? (Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black);
    final accent = ref.watch(accentThemeProvider).color;
    final lang = ref.watch(languageProvider);
    final hasPro = ref.watch(userPlanProvider) != UserPlan.free;
    final history = ref.watch(storageProvider);
    String? worstProductName;
    if (history.isNotEmpty) {
      final worstItem = history.reduce((a, b) {
        final scoreA = a.score100 > 0 ? a.score100 : (a.healthScore * 10).round();
        final scoreB = b.score100 > 0 ? b.score100 : (b.healthScore * 10).round();
        return scoreA <= scoreB ? a : b;
      });
      if (worstItem.productName.trim().isNotEmpty) {
        worstProductName = worstItem.productName.trim();
      }
    }

    return Directionality(
      textDirection: TranslationService.isRtl(lang) ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: backgroundColor,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.psychology_rounded, color: accent, size: 24),
              ),
              const SizedBox(width: 12),
              Text(
                TranslationService.tr(lang, 'ai_dietitian_title'),
                style: GoogleFonts.outfit(
                  color: textColor,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
            ],
          ),
          actions: hasPro ? [
            IconButton(
              icon: Icon(Icons.delete_sweep_rounded, color: textColor.withValues(alpha: 0.6)),
              onPressed: () async {
                await OfflineDBService.clearDietitianMessages();
                setState(() {
                  _messages.clear();
                });
              },
            )
          ] : null,
        ),
        body: hasPro
          ? Column(
              children: [
                Expanded(
                  child: _messages.isEmpty
                      ? _buildEmptyState(accent, textColor, lang, isDark, worstProductName)
                      : ListView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.all(20),
                          itemCount: _messages.length,
                          itemBuilder: (context, index) {
                            final msg = _messages[index];
                            final isUser = msg['role'] == 'user';
                            return _buildChatBubble(msg['content'] as String, isUser, accent, isDark);
                          },
                        ),
                ),
                if (_isLoading)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                    child: CircularProgressIndicator(color: accent),
                  ),
                _buildInputArea(accent, isDark, lang),
              ],
            )
          : Center(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 110),
                child: Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1B1B1F) : Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AppTheme.getDividerColor(context)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Editorial sample Q&A preview instead of sterile lock icon
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppTheme.scoreExcellent.withValues(alpha: isDark ? 0.14 : 0.08),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppTheme.scoreExcellent.withValues(alpha: 0.3)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '“Why is BHT (E321) flagged red?”',
                              style: GoogleFonts.outfit(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: textColor,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Synthetic preservative linked to endocrine concern in high doses — look for Vitamin E (tocopherols) instead.',
                              style: GoogleFonts.outfit(
                                fontSize: 12.5,
                                color: textColor.withValues(alpha: 0.78),
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        TranslationService.tr(lang, 'dietitian_pro_preview_title'),
                        textAlign: TextAlign.center,
                        style: AppTheme.editorialDisplayStyle(context, fontSize: 23, color: textColor),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        TranslationService.tr(lang, 'dietitian_pro_preview_sub'),
                        textAlign: TextAlign.center,
                        style: GoogleFonts.outfit(color: textColor.withValues(alpha: 0.72), fontSize: 14, height: 1.45),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        height: 52,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.scoreExcellentTextLight,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          icon: const Icon(Icons.star_rounded),
                          label: Text(
                            TranslationService.tr(lang, 'dietitian_pro_unlock_cta'),
                            style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w800),
                          ),
                          onPressed: () {
                            Navigator.push(context, MaterialPageRoute(builder: (_) => const PaywallScreen()));
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
      ),
    );
  }

  Widget _buildEmptyState(
    Color accent,
    Color textColor,
    String lang,
    bool isDark,
    String? worstProductName,
  ) {
    final starterPrompts = <String>[
      if (worstProductName != null)
        TranslationService.tr(lang, 'dietitian_chip_swap')
            .replaceAll('{name}', worstProductName),
      TranslationService.tr(lang, 'dietitian_chip_pantry'),
      TranslationService.tr(lang, 'dietitian_chip_skincare'),
    ];

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.forum_rounded, size: 64, color: accent.withValues(alpha: 0.3)),
            const SizedBox(height: 16),
            Text(
              TranslationService.tr(lang, 'ask_me_anything'),
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                color: textColor,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              TranslationService.tr(lang, 'full_access_history'),
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                color: textColor.withValues(alpha: 0.65),
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 24),
            Column(
              key: const Key('dietitian_starter_chips'),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (int i = 0; i < starterPrompts.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  _buildStarterChip(
                    key: Key('dietitian_chip_$i'),
                    promptText: starterPrompts[i],
                    accent: accent,
                    textColor: textColor,
                    isDark: isDark,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStarterChip({
    required Key key,
    required String promptText,
    required Color accent,
    required Color textColor,
    required bool isDark,
  }) {
    final surface = isDark ? const Color(0xFF1B1B1F) : Colors.white;
    return Material(
      color: surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        key: key,
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          _controller.text = promptText;
          _sendMessage();
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: accent.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.auto_awesome_rounded, size: 18, color: accent),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    promptText,
                    style: GoogleFonts.outfit(
                      color: textColor,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildChatBubble(String text, bool isUser, Color accent, bool isDark) {
    return Align(
      alignment: isUser ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
        decoration: BoxDecoration(
          color: isUser 
              ? (isDark ? const Color(0xFF27272A) : const Color(0xFFEBE7DE))
              : (isDark ? const Color(0xFF1B3B2B) : const Color(0xFFDCFCE7)),
          borderRadius: BorderRadiusDirectional.only(
            topStart: const Radius.circular(24),
            topEnd: const Radius.circular(24),
            bottomStart: Radius.circular(isUser ? 24 : 6),
            bottomEnd: Radius.circular(isUser ? 6 : 24),
          ),
          border: isUser ? null : Border.all(color: accent.withValues(alpha: 0.3)),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: Theme.of(context).textTheme.bodyLarge!.color,
            fontSize: 15,
            height: 1.4,
          ),
        ),
      ),
    );
  }

  Widget _buildInputArea(Color accent, bool isDark, String lang) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final bottomPadding = bottomInset > 0
        ? 12.0
        : 84.0 + MediaQuery.of(context).padding.bottom;

    return Container(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 14,
        bottom: bottomPadding,
      ),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF242428) : Colors.white,
        border: Border(
          top: BorderSide(
            color: isDark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFECE7DE),
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(30), // Squircle pill shape
              ),
              child: TextField(
                controller: _controller,
                maxLength: 500,
                buildCounter: (_,
                        {required currentLength,
                        required isFocused,
                        maxLength}) =>
                    null,
                style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color ?? (isDark ? Colors.white : Colors.black)),
                decoration: InputDecoration(
                  hintText: TranslationService.tr(lang, 'ask_about_scans'),
                  hintStyle: TextStyle(color: (Theme.of(context).textTheme.bodyMedium?.color ?? (isDark ? Colors.white70 : Colors.black87)).withValues(alpha: 0.5)),
                  border: InputBorder.none,
                ),
                onSubmitted: (_) => _sendMessage(),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Semantics(
            button: true,
            label: 'Send',
            child: Material(
              color: _isLoading ? accent.withValues(alpha: 0.45) : accent,
              shape: const CircleBorder(),
              elevation: _isLoading ? 0 : 4,
              shadowColor: accent.withValues(alpha: 0.4),
              child: InkWell(
                key: const Key('dietitian_send_btn'),
                customBorder: const CircleBorder(),
                onTap: _isLoading ? null : _sendMessage,
                child: const SizedBox(
                  width: 48,
                  height: 48,
                  child: Icon(Icons.send_rounded, color: Colors.white, size: 20),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
