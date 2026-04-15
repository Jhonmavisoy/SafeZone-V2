import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../theme/app_theme.dart';
import '../widgets/brutalist_container.dart';
import '../widgets/brutalist_button.dart';
import '../services/auth_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _isRegistering = false;
  bool _showPassword = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  bool _isValidEmail(String email) {
    return RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email);
  }

  void _handleAuth() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final fullName = _nameController.text.trim();
    final phoneNumber = _phoneController.text.trim();

    // Validación de campos
    if (email.isEmpty || password.isEmpty) {
      _showError('Por favor completa todos los campos.');
      return;
    }
    if (!_isValidEmail(email)) {
      _showError('El formato del email no es válido.');
      return;
    }
    if (password.length < 6) {
      _showError('La contraseña debe tener al menos 6 caracteres.');
      return;
    }
    if (_isRegistering && fullName.isEmpty) {
      _showError('Por favor ingresa tu nombre completo.');
      return;
    }
    if (_isRegistering && phoneNumber.isEmpty) {
      _showError('Por favor ingresa tu número de teléfono.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      if (_isRegistering) {
        await authService.signUp(email, password, fullName, phoneNumber);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('¡CUENTA CREADA! Revisa tu email para confirmar.'),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
            ),
          );
          setState(() => _isRegistering = false);
        }
      } else {
        await authService.login(email, password);
        if (mounted) context.go('/map');
      }
    } catch (e) {
      String errorMessage = e.toString();
      if (errorMessage.contains('email_not_confirmed')) {
        errorMessage =
            '¡Casi listo! Revisa tu correo para confirmar tu cuenta.';
      } else if (errorMessage.contains('Invalid login credentials')) {
        errorMessage = 'Usuario o contraseña incorrectos.';
      } else if (errorMessage.contains('User already registered')) {
        errorMessage = 'Este email ya está registrado. Intenta iniciar sesión.';
      } else if (errorMessage.contains('network')) {
        errorMessage = 'Sin conexión a internet. Verifica tu red.';
      }

      if (mounted) _showError(errorMessage);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.accentRed,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final borderColor = theme.primaryColor;
    final isDark = theme.brightness == Brightness.dark;
    final textColor = theme.textTheme.bodyMedium?.color ?? (isDark ? Colors.white : Colors.black);
    final subtleTextColor = isDark ? Colors.white70 : Colors.black54;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Logo / Ícono principal
                Container(
                  width: 100,
                  height: 100,
                  margin: const EdgeInsets.symmetric(horizontal: 140),
                  decoration: BoxDecoration(
                    color: AppTheme.accentYellow,
                    border: Border.all(
                      color: borderColor,
                      width: AppTheme.borderWidth,
                    ),
                    boxShadow: [
                      BoxShadow(color: borderColor, offset: const Offset(6, 6)),
                    ],
                  ),
                  child: Icon(
                    Icons.security,
                    size: 52,
                    color: borderColor,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'SMART\nCOMMUNITY',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.displayLarge?.copyWith(fontSize: 36, height: 1.1),
                ),
                const SizedBox(height: 8),
                Text(
                  'Seguridad vecinal inteligente',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(color: subtleTextColor),
                ),
                const SizedBox(height: 48),

                // Formulario
                BrutalistContainer(
                  backgroundColor: theme.cardColor,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        _isRegistering ? 'NUEVA CUENTA' : 'ACCESO COMUNITARIO',
                        style: theme.textTheme.titleLarge,
                      ),
                      const SizedBox(height: 24),

                      // Campo nombre (solo registro)
                      if (_isRegistering) ...[
                        _buildTextField(
                          context: context,
                          controller: _nameController,
                          label: 'NOMBRE COMPLETO',
                          icon: Icons.person,
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: 16),
                        _buildTextField(
                          context: context,
                          controller: _phoneController,
                          label: 'TELÉFONO / CELULAR',
                          icon: Icons.phone_android,
                          keyboardType: TextInputType.phone,
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Email
                      _buildTextField(
                        context: context,
                        controller: _emailController,
                        label: 'EMAIL',
                        icon: Icons.email,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: 16),

                      // Contraseña
                      _buildTextField(
                        context: context,
                        controller: _passwordController,
                        label: 'CONTRASEÑA (mín. 6 caracteres)',
                        icon: Icons.lock,
                        obscureText: !_showPassword,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _handleAuth(),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _showPassword
                                ? Icons.visibility_off
                                : Icons.visibility,
                            color: subtleTextColor,
                          ),
                          onPressed: () =>
                              setState(() => _showPassword = !_showPassword),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Botón principal
                      SizedBox(
                        width: double.infinity,
                        child: _isLoading
                            ? Center(
                                child: CircularProgressIndicator(
                                  color: borderColor,
                                ),
                              )
                            : BrutalistButton(
                                onPressed: _handleAuth,
                                text: _isRegistering ? 'REGISTRARME' : 'ENTRAR',
                                backgroundColor: AppTheme.accentYellow,
                                icon: _isRegistering
                                    ? Icons.person_add
                                    : Icons.login,
                              ),
                      ),
                      const SizedBox(height: 16),

                      // Cambio de modo
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _isRegistering = !_isRegistering;
                            _emailController.clear();
                            _passwordController.clear();
                            _nameController.clear();
                            _phoneController.clear();
                          });
                        },
                        child: Text(
                          _isRegistering
                              ? '¿YA TIENES CUENTA? INICIA SESIÓN'
                              : '¿NO TIENES CUENTA? REGÍSTRATE',
                          style: TextStyle(
                            color: textColor,
                            fontWeight: FontWeight.bold,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required BuildContext context,
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool obscureText = false,
    TextInputType? keyboardType,
    TextInputAction? textInputAction,
    ValueChanged<String>? onSubmitted,
    Widget? suffixIcon,
  }) {
    final theme = Theme.of(context);
    final borderColor = theme.primaryColor;
    final isDark = theme.brightness == Brightness.dark;
    final textColor = theme.textTheme.bodyMedium?.color ?? (isDark ? Colors.white : Colors.black);
    final subtleTextColor = isDark ? Colors.white70 : Colors.black54;

    return TextField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      onSubmitted: onSubmitted,
      style: TextStyle(fontWeight: FontWeight.bold, color: textColor),
      decoration: InputDecoration(
        prefixIcon: Icon(icon, color: subtleTextColor),
        suffixIcon: suffixIcon,
        border: OutlineInputBorder(
          borderSide: BorderSide(width: 3, color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(width: 3, color: borderColor),
        ),
        focusedBorder: const OutlineInputBorder(
          borderSide: BorderSide(width: 4, color: AppTheme.accentYellow),
        ),
        labelText: label,
        labelStyle: TextStyle(
          fontWeight: FontWeight.bold,
          color: subtleTextColor,
        ),
        filled: true,
        fillColor: isDark ? Colors.black26 : Colors.white,
      ),
    );
  }
}
