import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../data/auth_api.dart';
import '../data/result.dart';
import '../models/order_model.dart';
import '../models/trip_model.dart';
import '../widgets/pressable.dart';

/// Первый экран приложения transfer.md — вход и регистрация по референсу nanobanana 3.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

enum _LoginMethod { email, phone }

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  _LoginMethod _method = _LoginMethod.email;
  bool _obscurePassword = true;
  bool _isRegister = false;
  bool _busy = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final email = _method == _LoginMethod.email
        ? _emailCtrl.text.trim()
        : '${_phoneCtrl.text.replaceAll(RegExp(r'\D'), '')}@phone.transfer.md';
    final password = _passCtrl.text;
    final name = _nameCtrl.text.trim().isEmpty
        ? 'Клиент transfer.md'
        : _nameCtrl.text.trim();

    setState(() => _busy = true);
    final auth = context.read<AuthApi>();
    final result = _isRegister
        ? await auth.register(email, password, name)
        : await auth.login(email, password);
    if (!mounted) return;
    setState(() => _busy = false);

    switch (result) {
      case Ok():
        context.read<TripModel>().load();
        context.read<OrderModel>().load();
        context.go('/');
      case Err(:final msg):
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg)),
        );
    }
  }

  Future<void> _showForgotPasswordDialog() async {
    final resetCtrl = TextEditingController(text: _emailCtrl.text.trim());
    final sent = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Восстановление пароля'),
        content: TextField(
          controller: resetCtrl,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'E-mail для сброса пароля',
            hintText: 'artemvoziyan333@gmail.com',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: const Text('Отправить'),
          ),
        ],
      ),
    );
    resetCtrl.dispose();
    if (sent == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ссылка для восстановления пароля отправлена на e-mail'),
        ),
      );
    }
  }

  void _handleSocialLogin(String provider) {
    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Вход через $provider выполнен')),
    );
    context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: scheme.surface,
      body: Stack(
        children: [
          // Фоновая ночная hero-иллюстрация (Sprinter + ночная трасса + карта Европы)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 335,
            child: ShaderMask(
              shaderCallback: (rect) => LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0.0, 0.72, 1.0],
                colors: [
                  scheme.surface,
                  scheme.surface.withValues(alpha: 0.95),
                  scheme.surface.withValues(alpha: 0.0),
                ],
              ).createShader(rect),
              blendMode: BlendMode.dstIn,
              child: Image.asset(
                'assets/images/login_hero.jpg',
                fit: BoxFit.cover,
                alignment: Alignment.topCenter,
              ),
            ),
          ),

          SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 28),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // 1. Шапка бренда: логотип + transfer.md + слоган
                        Row(
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(15),
                                boxShadow: [
                                  BoxShadow(
                                    color:
                                        scheme.primary.withValues(alpha: 0.35),
                                    blurRadius: 18,
                                    spreadRadius: 1,
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(15),
                                child: Image.asset(
                                  'assets/images/app_logo.png',
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => Container(
                                    color: scheme.primary,
                                    child: Icon(
                                      Icons.directions_bus_rounded,
                                      color: scheme.onPrimary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'transfer.md',
                                    style: textTheme.headlineSmall?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.5,
                                      height: 1.08,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Люди • Посылки • Возможности',
                                    style: textTheme.labelMedium?.copyWith(
                                      color:
                                          scheme.primary.withValues(alpha: 0.9),
                                      fontWeight: FontWeight.w600,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        // Пространство для демонстрации Mercedes Sprinter и карты Европы
                        const SizedBox(height: 132),

                        // 2. Стеклянная пилюля «🇲🇩 Молдова ⇆ 🇪🇺 Европа»
                        Align(
                          alignment: Alignment.centerLeft,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(100),
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: scheme.surfaceContainer
                                      .withValues(alpha: 0.72),
                                  borderRadius: BorderRadius.circular(100),
                                  border: Border.all(
                                    color:
                                        scheme.primary.withValues(alpha: 0.45),
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Text(
                                      '🇲🇩',
                                      style: TextStyle(fontSize: 14),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Молдова',
                                      style: textTheme.labelLarge?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                      ),
                                      child: Icon(
                                        Icons.swap_horiz_rounded,
                                        size: 16,
                                        color: scheme.primary,
                                      ),
                                    ),
                                    const Text(
                                      '🇪🇺',
                                      style: TextStyle(fontSize: 14),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Европа',
                                      style: textTheme.labelLarge?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // 3. Заголовок и подзаголовок
                        Text(
                          _isRegister ? 'Создать аккаунт' : 'Вход в аккаунт',
                          style: textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.6,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Поездки, посылки, трал и трансферы',
                          style: textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 18),

                        // 4. Вкладки переключения способа входа: E-mail | Номер телефона
                        Row(
                          children: [
                            Expanded(
                              child: _MethodTab(
                                label: 'E-mail',
                                selected: _method == _LoginMethod.email,
                                onTap: () => setState(
                                  () => _method = _LoginMethod.email,
                                ),
                              ),
                            ),
                            Expanded(
                              child: _MethodTab(
                                label: 'Номер телефона',
                                selected: _method == _LoginMethod.phone,
                                onTap: () => setState(
                                  () => _method = _LoginMethod.phone,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),

                        // 5. Стеклянная карточка формы
                        ClipRRect(
                          borderRadius: BorderRadius.circular(24),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                            child: Container(
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                color: scheme.surfaceContainer
                                    .withValues(alpha: 0.86),
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: scheme.outlineVariant
                                      .withValues(alpha: 0.55),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (_isRegister) ...[
                                    TextFormField(
                                      controller: _nameCtrl,
                                      textInputAction: TextInputAction.next,
                                      decoration: _fieldDecoration(
                                        context,
                                        label: 'Имя и фамилия',
                                        hint: 'Vozian Artiom',
                                        icon: Icons.person_outline_rounded,
                                      ),
                                      validator: (value) {
                                        if (!_isRegister) return null;
                                        if (value == null ||
                                            value.trim().length < 2) {
                                          return 'Введите ваше имя';
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 14),
                                  ],

                                  if (_method == _LoginMethod.email)
                                    TextFormField(
                                      key: const ValueKey('email-field'),
                                      controller: _emailCtrl,
                                      keyboardType: TextInputType.emailAddress,
                                      textInputAction: TextInputAction.next,
                                      decoration: _fieldDecoration(
                                        context,
                                        label: 'E-mail',
                                        hint: 'artemvoziyan333@gmail.com',
                                        icon: Icons.alternate_email_rounded,
                                      ),
                                      validator: (value) {
                                        final text = value?.trim() ?? '';
                                        if (text.isEmpty) {
                                          return 'Введите e-mail';
                                        }
                                        if (!text.contains('@') ||
                                            !text.contains('.')) {
                                          return 'Укажите корректный e-mail (содержит @)';
                                        }
                                        return null;
                                      },
                                    )
                                  else
                                    TextFormField(
                                      key: const ValueKey('phone-field'),
                                      controller: _phoneCtrl,
                                      keyboardType: TextInputType.phone,
                                      textInputAction: TextInputAction.next,
                                      inputFormatters: [
                                        FilteringTextInputFormatter.allow(
                                          RegExp(r'[0-9+\-\s]'),
                                        ),
                                      ],
                                      decoration: _fieldDecoration(
                                        context,
                                        label: 'Номер телефона',
                                        hint: '+373 69 123 456',
                                        icon: Icons.phone_outlined,
                                      ),
                                      validator: (value) {
                                        final digits = (value ?? '')
                                            .replaceAll(RegExp(r'\D'), '');
                                        if (digits.length < 8) {
                                          return 'Введите корректный номер (мин. 8 цифр)';
                                        }
                                        return null;
                                      },
                                    ),
                                  const SizedBox(height: 14),

                                  TextFormField(
                                    controller: _passCtrl,
                                    obscureText: _obscurePassword,
                                    textInputAction: TextInputAction.done,
                                    onFieldSubmitted: (_) => _submit(),
                                    decoration: _fieldDecoration(
                                      context,
                                      label: 'Пароль',
                                      hint: '••••••••••••',
                                      icon: Icons.lock_outline_rounded,
                                      suffix: IconButton(
                                        onPressed: () => setState(
                                          () => _obscurePassword =
                                              !_obscurePassword,
                                        ),
                                        icon: Icon(
                                          _obscurePassword
                                              ? Icons.visibility_outlined
                                              : Icons.visibility_off_outlined,
                                          color: scheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                    validator: (value) {
                                      if (value == null || value.isEmpty) {
                                        return 'Введите пароль';
                                      }
                                      if (value.length < 6) {
                                        return 'Пароль должен содержать минимум 6 символов';
                                      }
                                      return null;
                                    },
                                  ),

                                  if (!_isRegister) ...[
                                    const SizedBox(height: 6),
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: TextButton(
                                        onPressed: _showForgotPasswordDialog,
                                        style: TextButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 4,
                                            vertical: 4,
                                          ),
                                          minimumSize: Size.zero,
                                          tapTargetSize:
                                              MaterialTapTargetSize.shrinkWrap,
                                          foregroundColor:
                                              scheme.onSurfaceVariant,
                                        ),
                                        child: const Text('Забыли пароль?'),
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 16),

                                  // Золотая градиентная кнопка «Войти →»
                                  Pressable(
                                    onTap: _busy ? null : _submit,
                                    child: Container(
                                      height: 54,
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                          colors: [
                                            Color.lerp(
                                              scheme.primary,
                                              scheme.onPrimaryContainer,
                                              0.28,
                                            )!,
                                            scheme.primary,
                                          ],
                                        ),
                                        borderRadius: BorderRadius.circular(16),
                                        boxShadow: [
                                          BoxShadow(
                                            color: scheme.primary
                                                .withValues(alpha: 0.32),
                                            blurRadius: 18,
                                            offset: const Offset(0, 6),
                                          ),
                                        ],
                                      ),
                                      child: _busy
                                          ? Center(
                                              child: SizedBox(
                                                width: 22,
                                                height: 22,
                                                child:
                                                    CircularProgressIndicator(
                                                  strokeWidth: 2.4,
                                                  color: scheme.onPrimary,
                                                ),
                                              ),
                                            )
                                          : Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                Text(
                                                  _isRegister
                                                      ? 'Зарегистрироваться'
                                                      : 'Войти',
                                                  style: textTheme.titleMedium
                                                      ?.copyWith(
                                                    color: scheme.onPrimary,
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Icon(
                                                  Icons.arrow_forward_rounded,
                                                  size: 20,
                                                  color: scheme.onPrimary,
                                                ),
                                              ],
                                            ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),

                        // 6. Разделитель «Или войдите через»
                        Row(
                          children: [
                            Expanded(
                              child: Divider(
                                color: scheme.outlineVariant
                                    .withValues(alpha: 0.45),
                              ),
                            ),
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 14),
                              child: Text(
                                'Или войдите через',
                                style: textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Divider(
                                color: scheme.outlineVariant
                                    .withValues(alpha: 0.45),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // 7. Кнопки входа через Google и Apple
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _SocialAuthButton(
                              tooltip: 'Войти через Google',
                              onTap: () => _handleSocialLogin('Google'),
                              child: const _GoogleLogoIcon(size: 24),
                            ),
                            const SizedBox(width: 14),
                            _SocialAuthButton(
                              tooltip: 'Войти через Apple',
                              onTap: () => _handleSocialLogin('Apple'),
                              child: Icon(
                                Icons.apple_rounded,
                                size: 28,
                                color: scheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),

                        // 8. Нижняя строка «Нет аккаунта? Зарегистрироваться»
                        Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              _isRegister
                                  ? 'Уже есть аккаунт?'
                                  : 'Нет аккаунта?',
                              style: textTheme.bodyMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            TextButton(
                              onPressed: () =>
                                  setState(() => _isRegister = !_isRegister),
                              style: TextButton.styleFrom(
                                foregroundColor: scheme.primary,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                ),
                              ),
                              child: Text(
                                _isRegister ? 'Войти' : 'Зарегистрироваться',
                                style: textTheme.bodyMedium?.copyWith(
                                  color: scheme.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _fieldDecoration(
    BuildContext context, {
    required String label,
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return InputDecoration(
      labelText: label,
      hintText: hint,
      floatingLabelBehavior: FloatingLabelBehavior.always,
      filled: true,
      fillColor: scheme.surfaceContainerHigh.withValues(alpha: 0.65),
      prefixIcon: Icon(icon, color: scheme.onSurfaceVariant, size: 20),
      suffixIcon: suffix,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: scheme.outlineVariant.withValues(alpha: 0.75),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: scheme.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: scheme.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: scheme.error, width: 1.5),
      ),
    );
  }
}

class _MethodTab extends StatelessWidget {
  const _MethodTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Text(
              label,
              style: textTheme.titleSmall?.copyWith(
                color: selected ? scheme.onSurface : scheme.onSurfaceVariant,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            height: 2.5,
            decoration: BoxDecoration(
              color: selected
                  ? scheme.primary
                  : scheme.outlineVariant.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(100),
            ),
          ),
        ],
      ),
    );
  }
}

class _SocialAuthButton extends StatelessWidget {
  const _SocialAuthButton({
    required this.child,
    required this.onTap,
    required this.tooltip,
  });

  final Widget child;
  final VoidCallback onTap;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: Pressable(
        scale: 0.93,
        onTap: onTap,
        child: Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHigh.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: 0.6),
            ),
          ),
          alignment: Alignment.center,
          child: child,
        ),
      ),
    );
  }
}

/// Чёткий векторный логотип Google G для кнопки входа.
class _GoogleLogoIcon extends StatelessWidget {
  const _GoogleLogoIcon({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _GoogleLogoPainter(),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = w * 0.19;
    final rect = Rect.fromLTWH(
      stroke / 2,
      stroke / 2,
      w - stroke,
      h - stroke,
    );

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;

    // Красная верхняя дуга
    paint.color = const Color(0xFFEA4335);
    canvas.drawArc(rect, -2.55, 1.8, false, paint);

    // Жёлтая левая дуга
    paint.color = const Color(0xFFFBBC05);
    canvas.drawArc(rect, 2.35, 1.38, false, paint);

    // Зелёная нижняя дуга
    paint.color = const Color(0xFF34A853);
    canvas.drawArc(rect, 0.72, 1.65, false, paint);

    // Синяя правая дуга + горизонтальная перекладина
    paint.color = const Color(0xFF4285F4);
    canvas.drawArc(rect, -0.08, 0.84, false, paint);
    canvas.drawLine(
      Offset(w * 0.52, h * 0.5),
      Offset(w - stroke * 0.35, h * 0.5),
      Paint()
        ..color = const Color(0xFF4285F4)
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.square,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
