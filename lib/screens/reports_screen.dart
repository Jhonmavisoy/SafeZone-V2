import 'package:flutter/material.dart';
import '../widgets/brutalist_container.dart';
import '../widgets/brutalist_button.dart';
import '../services/report_service.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import '../theme/app_theme.dart';
import 'dart:io' as io;
import 'package:flutter/foundation.dart';
import '../services/map_service.dart';
import 'package:go_router/go_router.dart';

const List<Map<String, dynamic>> _categories = [
  {'label': 'General', 'icon': Icons.report, 'color': Colors.black},
  {'label': 'Seguridad', 'icon': Icons.security, 'color': Color(0xFFE63B2E)},
  {'label': 'Sospecha', 'icon': Icons.visibility, 'color': Color(0xFF8E44AD)},
  {'label': 'Mantenimiento', 'icon': Icons.build, 'color': Color(0xFF34495E)},
  {
    'label': 'Infraestructura',
    'icon': Icons.construction,
    'color': Color(0xFF0055FF),
  },
  {'label': 'Aseo', 'icon': Icons.delete_outline, 'color': Colors.green},
  {'label': 'Ruido', 'icon': Icons.volume_up, 'color': Colors.orange},
  {
    'label': 'Iluminación',
    'icon': Icons.lightbulb_outline,
    'color': Color(0xFFFFCC00),
  },
];

const List<Map<String, String>> _tulcanNews = [
  {
    'title': 'Gobierno y gremios de Carchi se reunirán en mesa de trabajo',
    'desc':
        'Encuentro para impulsar mipymes, turismo y crédito productivo en Tulcán este martes.',
    'image':
        'https://www.eluniverso.com/resizer/v2/EJ4JXFWEQJA2LKYSB3DP7KBLAA.jpeg?auth=e4364c8a428b03be78c74f38400569fc647c06c7f5256ff104da56af75fbdd9d&width=893&height=670&quality=75&smart=true',
    'category': 'General',
  },
  {
    'title': 'Manifestaciones escalan en Carchi: enfrentamientos',
    'desc':
        'En la parroquia Julio Andrade, Policía y FF.AA. controlan disturbios en manifestaciones.',
    'image':
        'https://www.eluniverso.com/resizer/v2/7R2NB6UJPFEYLI5X6AI7CQ6C44.png?auth=43a98a22491cf43c1288aed19f91452054bd128d00cc17cfc4463bd8473e3796&width=1250&height=670&quality=75&smart=true',
    'category': 'Seguridad',
  },
  {
    'title': 'Problemas en hospitales de Carchi',
    'desc':
        'Pacientes reportan falta de medicinas e insumos en unidades del MSP y Seguridad Social.',
    'image':
        'https://www.eluniverso.com/resizer/v2/NA5AFLTIN5DZ5PAYYK2OCZ6YKE.png?auth=7534cb8a7c2f8fabb9a27ca8af41593366188d6ae1532e490c65975c8cac36f3',
    'category': 'Infraestructura',
  },
  {
    'title': 'Deportación de reclusos por Rumichaca',
    'desc':
        'Continúa el proceso de deportación de PPL colombianos por el puente de Rumichaca.',
    'image':
        'https://www.eluniverso.com/resizer/v2/JHJ3LL6ZOVATZANVFB557GHRYE.jpeg?auth=67557c10c191c01e981567d8e553eee78d47c4a20fe43e55689ba1550899979a&width=1028&height=458&quality=75&smart=true',
    'category': 'Seguridad',
  },
];

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final TextEditingController _descriptionController = TextEditingController();
  bool _isLoading = false;
  String _selectedCategory = 'General';
  XFile? _capturedImage;

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submitReport() async {
    final desc = _descriptionController.text.trim();
    if (desc.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor describe el incidente.')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      // Obtener ubicación actual para el reporte
      Position? position;
      try {
        position = await Geolocator.getCurrentPosition();
      } catch (e) {
        debugPrint('Error obteniendo ubicación para reporte: $e');
      }

      await reportService.createReport(
        description: desc,
        category: _selectedCategory.toUpperCase(),
        imageFile: _capturedImage,
        lat: position?.latitude,
        lng: position?.longitude,
      );
      _descriptionController.clear();
      setState(() {
        _selectedCategory = 'General';
        _capturedImage = null;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ REPORTE ENVIADO EXITOSAMENTE'),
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
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final borderColor = theme.primaryColor;
    final textColor = theme.textTheme.bodyMedium?.color ?? (isDark ? Colors.white : Colors.black);
    final subtleTextColor = isDark ? Colors.white70 : Colors.black54;

    return RefreshIndicator(
      onRefresh: () async => reportService.fetchReports(),
      color: isDark ? Colors.black : Colors.white,
      backgroundColor: AppTheme.accentYellow,
      strokeWidth: 3,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'REPORTES COMUNITARIOS',
            style: theme.textTheme.displaySmall,
          ),
          const SizedBox(height: 16),

          // Lista de reportes existentes
          ListenableBuilder(
            listenable: reportService,
            builder: (context, _) {
              if (reportService.isLoading && reportService.reports.isEmpty) {
                return Center(
                  child: CircularProgressIndicator(color: borderColor),
                );
              }

              if (reportService.reports.isEmpty) {
                return _buildTulcanNewsSection(context);
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildTulcanNewsSection(context),
                  const SizedBox(height: 24),
                  Divider(thickness: 3, color: borderColor),
                  const SizedBox(height: 16),
                  Text(
                    '${reportService.reports.length} REPORTE(S) RECIENTES',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      color: subtleTextColor,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: reportService.reports.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final report = reportService.reports[index];
                      final bool isUrgent = report.status == 'emergency';

                      // Buscar ícono de categoría
                      final catInfo = _categories.firstWhere(
                        (c) =>
                            (c['label'] as String).toUpperCase() ==
                            report.category.toUpperCase(),
                        orElse: () => _categories[0],
                      );

                      final reportBorderColor = isUrgent ? Colors.white : borderColor;
                      final reportTextColor = isUrgent ? Colors.white : textColor;
                      final reportSubTextColor = isUrgent ? Colors.white70 : subtleTextColor;

                      return BrutalistContainer(
                        backgroundColor: isUrgent
                            ? AppTheme.accentRed
                            : theme.cardColor,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Header: categoría + estado + tiempo
                            Row(
                              children: [
                                Icon(
                                  catInfo['icon'] as IconData,
                                  size: 18,
                                  color: isUrgent
                                      ? Colors.white
                                      : (catInfo['color'] == Colors.black ? borderColor : catInfo['color'] as Color),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    report.category.toUpperCase(),
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                      color: reportTextColor,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                                // Badge de estado
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isUrgent
                                        ? Colors.white24
                                        : theme.dividerColor,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    report.status.toUpperCase(),
                                    style: TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w900,
                                      color: isUrgent
                                          ? Colors.white
                                          : reportSubTextColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            // Imagen del reporte (si existe)
                            if (report.imageUrl != null) ...[
                              const SizedBox(height: 12),
                              ClipRRect(
                                child: Container(
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: reportBorderColor,
                                      width: 2,
                                    ),
                                  ),
                                  child: Image.network(
                                    report.imageUrl!,
                                    height: 200,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                    loadingBuilder:
                                        (context, child, loadingProgress) {
                                      if (loadingProgress == null) return child;
                                      return const Center(
                                        child: CircularProgressIndicator(),
                                      );
                                    },
                                    errorBuilder:
                                        (context, error, stackTrace) =>
                                            Center(
                                              child: Text('Error al cargar imagen', style: TextStyle(color: reportTextColor)),
                                            ),
                                  ),
                                ),
                              ),
                            ],

                            const SizedBox(height: 12),
                            // Botón de ubicación interactiva
                            if (report.lat != null && report.lng != null)
                              GestureDetector(
                                onTap: () {
                                  if (report.lat != null && report.lng != null) {
                                    mapService.centerOn(
                                      report.lat!,
                                      report.lng!,
                                    );
                                    context.go('/map');
                                  }
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isUrgent
                                        ? Colors.white24
                                        : AppTheme.accentBlue.withValues(alpha: 0.1),
                                    border: Border.all(
                                      color: isUrgent
                                          ? Colors.white
                                          : AppTheme.accentBlue,
                                      width: 1,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.location_on,
                                        size: 14,
                                        color: isUrgent
                                            ? Colors.white
                                            : AppTheme.accentBlue,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        'VER EN MAPA',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w900,
                                          color: isUrgent
                                              ? Colors.white
                                              : AppTheme.accentBlue,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                            const SizedBox(height: 12),
                            // Timestamp
                            Row(
                              children: [
                                Icon(
                                  Icons.access_time,
                                  size: 12,
                                  color: reportSubTextColor,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  report.formattedDate,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: reportSubTextColor,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              );
            },
          ),

          const SizedBox(height: 24),

          // Formulario nuevo reporte
          BrutalistContainer(
            backgroundColor: AppTheme.accentYellow,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'NUEVO REPORTE',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Colors.black),
                ),
                const SizedBox(height: 16),

                // Selector de categoría
                const Text(
                  'CATEGORÍA',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: Colors.black),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _categories.map((cat) {
                    final isSelected = _selectedCategory == cat['label'];
                    return GestureDetector(
                      onTap: () => setState(
                        () => _selectedCategory = cat['label'] as String,
                      ),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected ? Colors.black : Colors.white,
                          border: Border.all(color: Colors.black, width: 2),
                          boxShadow: isSelected
                              ? null
                              : const [
                                  BoxShadow(
                                    color: Colors.black,
                                    offset: Offset(2, 2),
                                  ),
                                ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              cat['icon'] as IconData,
                              size: 16,
                              color: isSelected
                                  ? Colors.white
                                  : cat['color'] as Color,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              cat['label'] as String,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: isSelected ? Colors.white : Colors.black,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 16),

                // Descripción
                const Text(
                  'DESCRIPCIÓN',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: Colors.black),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _descriptionController,
                  maxLines: 3,
                  style: const TextStyle(color: Colors.black),
                  decoration: const InputDecoration(
                    filled: true,
                    fillColor: Colors.white,
                    hintStyle: TextStyle(color: Colors.black54),
                    border: OutlineInputBorder(
                      borderSide: BorderSide(width: 3, color: Colors.black),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(width: 3, color: Colors.black),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(
                        width: 4,
                        color: AppTheme.accentBlue,
                      ),
                    ),
                    hintText:
                        'Describe el incidente con el mayor detalle posible...',
                  ),
                ),
                const SizedBox(height: 16),

                // Previsualización de imagen
                if (_capturedImage != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    height: 150,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.black, width: 2),
                    ),
                    child: kIsWeb
                        ? Image.network(_capturedImage!.path, fit: BoxFit.cover)
                        : Image.file(
                            io.File(_capturedImage!.path),
                            fit: BoxFit.cover,
                          ),
                  ),

                // Botón Capturar Evidencia (Cámara)
                BrutalistButton(
                  onPressed: () async {
                    final picker = ImagePicker();
                    final image = await picker.pickImage(
                      source: ImageSource.camera,
                    );
                    if (image != null) {
                      setState(() => _capturedImage = image);
                    }
                  },
                  text: _capturedImage == null
                      ? 'CAPTURAR EVIDENCIA'
                      : 'CAMBIAR IMAGEN',
                  backgroundColor: Colors.white,
                  icon: Icons.camera_alt,
                ),

                const SizedBox(height: 16),

                SizedBox(
                  width: double.infinity,
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : BrutalistButton(
                          onPressed: _submitReport,
                          text: 'ENVIAR REPORTE',
                          backgroundColor: Colors.white,
                          icon: Icons.send,
                        ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildTulcanNewsSection(BuildContext context) {
    final theme = Theme.of(context);
    final borderColor = theme.primaryColor;
    final textColor = theme.textTheme.bodyMedium?.color ?? Colors.black;
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.newspaper, color: borderColor),
            const SizedBox(width: 8),
            Text(
              'NOTICIAS DE TULCÁN',
              style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 280,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _tulcanNews.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final news = _tulcanNews[index];
              return Container(
                width: 250,
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  border: Border.all(color: borderColor, width: 2),
                  boxShadow: [
                    BoxShadow(color: borderColor, offset: const Offset(3, 3)),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Image.network(
                      news['image']!,
                      height: 120,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            color: AppTheme.accentYellow,
                            child: Text(
                              news['category']!.toUpperCase(),
                              style: const TextStyle(
                                  fontSize: 10, fontWeight: FontWeight.bold, color: Colors.black),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            news['title']!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontWeight: FontWeight.w900, fontSize: 13, color: textColor),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            news['desc']!,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 11, color: isDark ? Colors.white70 : Colors.black54),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
