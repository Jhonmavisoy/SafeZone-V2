import 'dart:async';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/brutalist_container.dart';
import 'package:vibration/vibration.dart';
import 'package:audioplayers/audioplayers.dart';
import '../services/alert_service.dart';

class SosScreen extends StatefulWidget {
  const SosScreen({super.key});

  @override
  State<SosScreen> createState() => _SosScreenState();
}

class _SosScreenState extends State<SosScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  bool _isSending = false;
  bool _sent = false;
  int _cooldownSeconds = 0;
  Timer? _cooldownTimer;
  final AudioPlayer _audioPlayer = AudioPlayer();

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.12).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _cooldownTimer?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _cooldownSeconds = 60;
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => _cooldownSeconds--);
      if (_cooldownSeconds <= 0) {
        timer.cancel();
        setState(() => _sent = false);
      }
    });
  }

  Future<void> _onSosPressed() async {
    if (_isSending || _sent) return;

    // Diálogo de confirmación de 3 segundos
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _SosConfirmDialog(),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isSending = true);
    
    // Iniciar Feedback Físico
    if (await Vibration.hasVibrator() ?? false) {
      Vibration.vibrate(duration: 1000, amplitude: 255);
    }
    await _audioPlayer.play(AssetSource('sos_alarm.mp3'));

    try {
      await alertService.createAlert(
        title: 'BOTÓN DE PÁNICO ACTIVADO',
        description: '¡Un vecino necesita ayuda urgente!',
        type: 'emergency',
      );
      if (mounted) {
        setState(() {
          _isSending = false;
          _sent = true;
        });
        _startCooldown();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('🚨 ¡SOS ENVIADO A TODA LA COMUNIDAD!'),
            backgroundColor: AppTheme.accentRed,
            behavior: SnackBarBehavior.floating,
            duration: Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error SOS: $e');
      if (mounted) {
        setState(() => _isSending = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al enviar SOS: $e'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final borderColor = theme.primaryColor;
    final isDark = theme.brightness == Brightness.dark;
    final subtleTextColor = isDark ? Colors.white70 : Colors.black54;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'BOTÓN DE PÁNICO',
              style: theme.textTheme.displaySmall,
            ),
            const SizedBox(height: 8),
            Text(
              _sent
                  ? 'Alerta enviada — espera $_cooldownSeconds s para reenviar'
                  : 'Presiona en caso de emergencia real',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _sent ? Colors.orange : subtleTextColor,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 40),

            // Botón SOS animado
            ScaleTransition(
              scale: (_isSending || _sent)
                  ? const AlwaysStoppedAnimation(1.0)
                  : _pulseAnimation,
              child: GestureDetector(
                onTap: _onSosPressed,
                child: Container(
                  width: 200,
                  height: 200,
                  decoration: BoxDecoration(
                    color: _sent
                        ? Colors.grey
                        : (_isSending ? Colors.orange : AppTheme.accentRed),
                    shape: BoxShape.circle,
                    border: Border.all(color: borderColor, width: 8),
                    boxShadow: [
                      BoxShadow(
                        color: borderColor,
                        offset: const Offset(8, 8),
                      ),
                      if (!_sent && !_isSending)
                        BoxShadow(
                          color: AppTheme.accentRed.withValues(alpha: 0.4),
                          blurRadius: 30,
                          spreadRadius: 10,
                        ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (_isSending)
                        const CircularProgressIndicator(color: Colors.white)
                      else if (_sent)
                        Column(
                          children: [
                            const Icon(
                              Icons.check_circle,
                              color: Colors.white,
                              size: 52,
                            ),
                            Text(
                              '$_cooldownSeconds s',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        )
                      else ...[
                        const Icon(
                          Icons.warning,
                          color: Colors.white,
                          size: 64,
                        ),
                        const Text(
                          'SOS',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 4,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 40),

            BrutalistContainer(
              backgroundColor: AppTheme.accentYellow,
              child: Column(
                children: [
                  const Icon(Icons.info_outline, color: Colors.black),
                  const SizedBox(height: 8),
                  const Text(
                    'Se alertará a todos los vecinos activos y se registrará en el mapa de emergencias.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black),
                  ),
                  if (_sent) ...[
                    const SizedBox(height: 12),
                    const Text(
                      '✅ Alerta enviada correctamente',
                      style: TextStyle(
                        color: Colors.green,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Diálogo de confirmación con cuenta regresiva de 3 segundos
class _SosConfirmDialog extends StatefulWidget {
  @override
  State<_SosConfirmDialog> createState() => _SosConfirmDialogState();
}

class _SosConfirmDialogState extends State<_SosConfirmDialog> {
  int _countdown = 3;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => _countdown--);
      if (_countdown <= 0) {
        t.cancel();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final borderColor = theme.primaryColor;
    final isDark = theme.brightness == Brightness.dark;
    final textColor = theme.textTheme.bodyMedium?.color ?? (isDark ? Colors.white : Colors.black);
    final subtleTextColor = isDark ? Colors.white70 : Colors.black54;

    return AlertDialog(
      backgroundColor: theme.scaffoldBackgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
        side: BorderSide(color: borderColor, width: 3),
      ),
      title: Row(
        children: [
          const Icon(Icons.warning, color: AppTheme.accentRed),
          const SizedBox(width: 8),
          Text(
            '¿CONFIRMAR SOS?',
            style: theme.textTheme.titleLarge,
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Esta alerta se enviará a TODOS los vecinos activos y quedará registrada en el sistema.',
            style: TextStyle(fontWeight: FontWeight.bold, color: textColor),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.accentYellow,
              border: Border.all(color: Colors.black, width: 2),
            ),
            child: Text(
              'Solo úsalo en emergencias reales.',
              style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w900, color: Colors.black),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(
            'CANCELAR',
            style: TextStyle(
              color: subtleTextColor,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.accentRed,
            foregroundColor: Colors.white,
            shape: const RoundedRectangleBorder(),
            side: BorderSide(color: borderColor, width: 2),
          ),
          onPressed: _countdown > 0 ? null : () => Navigator.pop(context, true),
          child: Text(
            _countdown > 0 ? 'ENVIAR SOS ($_countdown)' : 'ENVIAR SOS',
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
        ),
      ],
    );
  }
}
