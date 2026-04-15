import 'package:flutter/material.dart';
import '../services/api_log_service.dart';
import '../theme/app_theme.dart';
import '../widgets/brutalist_container.dart';

class DebugConsole extends StatelessWidget {
  const DebugConsole({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: apiLogService,
      builder: (context, _) {
        final logs = apiLogService.logs;

        return DraggableScrollableSheet(
          initialChildSize: 0.1,
          minChildSize: 0.05,
          maxChildSize: 0.8,
          builder: (context, scrollController) {
            return BrutalistContainer(
              backgroundColor: AppTheme.primary,
              child: Column(
                children: [
                  // Handle
                  Container(
                    width: 40,
                    height: 5,
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white38,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'ACTIVIDAD DE RED / BDD',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 12,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_sweep, color: Colors.white60, size: 20),
                          onPressed: () => apiLogService.clear(),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView.separated(
                      controller: scrollController,
                      padding: const EdgeInsets.all(16),
                      itemCount: logs.length,
                      separatorBuilder: (_, _) => const Divider(color: Colors.white24),
                      itemBuilder: (context, index) {
                        final log = logs[index];
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  color: log.isError ? AppTheme.accentRed : AppTheme.accentYellow,
                                  child: Text(
                                    log.method,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 10,
                                      color: Colors.black,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    log.endpoint,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontFamily: 'monospace',
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${log.timestamp.hour}:${log.timestamp.minute.toString().padLeft(2, '0')}',
                                  style: const TextStyle(color: Colors.white54, fontSize: 10),
                                ),
                              ],
                            ),
                            if (log.data != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                log.data.toString(),
                                style: const TextStyle(color: Colors.white70, fontSize: 10),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
