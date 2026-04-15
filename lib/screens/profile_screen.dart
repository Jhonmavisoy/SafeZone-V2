import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'dart:io' as io;
import '../services/auth_service.dart';
import '../services/seed_service.dart';
import '../theme/app_theme.dart';
import '../widgets/brutalist_container.dart';
import '../widgets/brutalist_button.dart';
import 'package:image_picker/image_picker.dart';
import 'settings_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final TextEditingController _nameController = TextEditingController();
  bool _isSaving = false;
  XFile? _pickedImage;

  @override
  void initState() {
    super.initState();
    _nameController.text = authService.currentUserMetadata?['full_name'] ?? '';
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() => _pickedImage = image);
      // En un entorno real, aquí subiríamos la imagen a Supabase Storage
      // y llamaríamos a authService.updateAvatar(url);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('FOTO DE PERFIL SELECCIONADA')),
        );
      }
    }
  }

  Future<void> _updateProfile() async {
    final newName = _nameController.text.trim();
    if (newName.isEmpty) return;

    setState(() => _isSaving = true);
    try {
      await authService.updateProfile(fullName: newName);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ PERFIL ACTUALIZADO CON ÉXITO'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('ERROR: $e'),
            backgroundColor: AppTheme.accentRed,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _copyId() {
    final id = authService.currentUserId;
    if (id != null) {
      Clipboard.setData(ClipboardData(text: id));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('📋 ID COPIADO AL PORTAPAPELES'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _runSeed() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Poblar BD?'),
        content: const Text(
          'Esto insertará datos de prueba en Supabase. ¿Continuar?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sí, hacer seed'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await seedService.seedMockData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ ¡DATOS DE PRUEBA GENERADOS!'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('ERROR SEED: $e'),
            backgroundColor: AppTheme.accentRed,
          ),
        );
      }
    }
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.background,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: AppTheme.primary, width: 3),
        ),
        title: const Text('¿Cerrar sesión?'),
        content: const Text('¿Seguro que quieres salir de tu cuenta?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'CANCELAR',
              style: TextStyle(color: Colors.black54),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.accentRed,
              foregroundColor: Colors.white,
              shape: const RoundedRectangleBorder(),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('SALIR'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await authService.signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final borderColor = theme.primaryColor;
    final isDark = theme.brightness == Brightness.dark;
    final textColor = theme.textTheme.bodyMedium?.color ?? (isDark ? Colors.white : Colors.black);
    final subtleTextColor = isDark ? Colors.white70 : Colors.black54;
    final user = authService.currentUser;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'MI PERFIL',
              style: theme.textTheme.displayLarge?.copyWith(
                fontSize: 40,
                color: textColor,
              ),
            ),
            const SizedBox(height: 24),

            // Foto de Perfil
            Center(
              child: Stack(
                children: [
                  BrutalistContainer(
                    padding: EdgeInsets.zero,
                    child: CircleAvatar(
                      radius: 60,
                      backgroundColor: AppTheme.accentYellow,
                      backgroundImage: _pickedImage != null
                          ? FileImage(io.File(_pickedImage!.path))
                          : (authService.currentUserMetadata?['avatar_url'] != null
                              ? NetworkImage(authService.currentUserMetadata!['avatar_url'])
                              : null) as ImageProvider?,
                      child: _pickedImage == null &&
                              authService.currentUserMetadata?['avatar_url'] == null
                          ? const Icon(Icons.person, size: 60, color: Colors.black)
                          : null,
                    ),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: GestureDetector(
                      onTap: _pickImage,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isDark ? theme.cardColor : Colors.white,
                          border: Border.all(color: borderColor, width: 2),
                          boxShadow: [
                            BoxShadow(color: borderColor, offset: const Offset(2, 2)),
                          ],
                        ),
                        child: Icon(Icons.camera_alt, size: 20, color: textColor),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // ID Card
            BrutalistContainer(
              backgroundColor: AppTheme.accentBlue,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'TU IDENTIFICADOR ÚNICO',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Comparte este ID para que vecinos te encuentren en chats',
                    style: TextStyle(color: Colors.white60, fontSize: 11),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: SelectableText(
                          user?.id ?? 'NO DISPONIBLE',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.copy, color: Colors.white),
                        onPressed: _copyId,
                        tooltip: 'Copiar ID',
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),

            // Nombre
            Text(
              'NOMBRE DE USUARIO',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 18,
                color: textColor,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _nameController,
              style: TextStyle(color: textColor, fontWeight: FontWeight.bold),
              decoration: InputDecoration(
                filled: true,
                fillColor: theme.cardColor,
                prefixIcon: Icon(Icons.person, color: subtleTextColor),
                hintText: 'Ej: Juan Pérez',
                hintStyle: TextStyle(color: subtleTextColor.withValues(alpha: 0.5)),
                border: OutlineInputBorder(borderSide: BorderSide(width: 3, color: borderColor)),
                enabledBorder: OutlineInputBorder(
                  borderSide: BorderSide(width: 3, color: borderColor),
                ),
                focusedBorder: const OutlineInputBorder(
                  borderSide: BorderSide(
                    width: 4,
                    color: AppTheme.accentYellow,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),

            SizedBox(
              width: double.infinity,
              child: BrutalistButton(
                onPressed: _isSaving ? () {} : _updateProfile,
                text: _isSaving ? 'GUARDANDO...' : 'ACTUALIZAR NOMBRE',
                backgroundColor: AppTheme.accentYellow,
                icon: Icons.save,
              ),
            ),

            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              child: BrutalistButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SettingsScreen()),
                  );
                },
                text: 'AJUSTES Y MONITOR TÉCNICO',
                backgroundColor: AppTheme.accentBlue,
                icon: Icons.settings,
              ),
            ),

            const SizedBox(height: 48),

            // Email del usuario
            BrutalistContainer(
              child: Row(
                children: [
                  Icon(Icons.email, color: subtleTextColor),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'EMAIL',
                          style: TextStyle(
                            fontSize: 11,
                            color: subtleTextColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          user?.email ?? 'Sin email',
                          style: TextStyle(fontWeight: FontWeight.bold, color: textColor),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),

            // HERRAMIENTAS DE DESARROLLO — solo en debug
            if (!kReleaseMode) ...[
              Divider(thickness: 3, color: subtleTextColor.withValues(alpha: 0.2)),
              const SizedBox(height: 16),
              Row(
                children: [
                  Icon(Icons.code, color: subtleTextColor, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    'HERRAMIENTAS DE DESARROLLO',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      color: subtleTextColor,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Solo visible en modo debug — no aparece en producción',
                style: TextStyle(fontSize: 11, color: subtleTextColor),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: BrutalistButton(
                  onPressed: _runSeed,
                  text: 'POBLAR BASE DE DATOS (SEED)',
                  backgroundColor: isDark ? theme.cardColor : Colors.white,
                  icon: Icons.storage,
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Cerrar sesión
            SizedBox(
              width: double.infinity,
              child: BrutalistButton(
                onPressed: _confirmLogout,
                text: 'CERRAR SESIÓN',
                backgroundColor: AppTheme.accentRed,
                icon: Icons.logout,
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
