import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../services/auth_service.dart';
import '../services/chat_service.dart';
import '../widgets/brutalist_container.dart';
import '../widgets/brutalist_button.dart';
import '../theme/app_theme.dart';

class ChatsListScreen extends StatefulWidget {
  const ChatsListScreen({super.key});

  @override
  State<ChatsListScreen> createState() => _ChatsListScreenState();
}

class _ChatsListScreenState extends State<ChatsListScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _idController = TextEditingController();
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _idController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  void _startConversation(String targetId) {
    if (targetId.isEmpty) return;
    if (targetId == authService.currentUserId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('NO PUEDES CHATEAR CONTIGO MISMO')),
      );
      return;
    }
    context.push('/chat/$targetId');
    _idController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final borderColor = theme.primaryColor;
    final isDark = theme.brightness == Brightness.dark;
    final subtleTextColor = isDark ? Colors.white70 : Colors.black54;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Column(
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Text(
              'MENSAJES',
              style: theme.textTheme.displaySmall,
            ),
          ),

          // TabBar
          Container(
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.cardColor,
              border: Border.all(color: borderColor, width: 2),
              boxShadow: [
                BoxShadow(color: borderColor, offset: const Offset(3, 3)),
              ],
            ),
            child: TabBar(
              controller: _tabController,
              indicatorColor: borderColor,
              indicatorWeight: 3,
              labelColor: borderColor,
              unselectedLabelColor: subtleTextColor,
              labelStyle: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 13,
              ),
              tabs: const [
                Tab(text: 'MIS CHATS'),
                Tab(text: 'VECINOS ACTIVOS'),
              ],
            ),
          ),

          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // Tab 1: Chats existentes + nuevo por ID
                _buildChatsTab(context),

                // Tab 2: Vecinos activos para iniciar chat directo
                _buildNeighborsTab(context),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChatsTab(BuildContext context) {
    final theme = Theme.of(context);
    final subtleTextColor = theme.brightness == Brightness.dark ? Colors.white70 : Colors.black54;
    final me = authService.currentUserId;

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      children: [
        // Widget iniciar chat por ID
        BrutalistContainer(
          backgroundColor: AppTheme.accentYellow,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'NUEVO CHAT POR ID',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Colors.black),
              ),
              const SizedBox(height: 4),
              const Text(
                'Pega el ID único de tu vecino (disponible en su perfil)',
                style: TextStyle(fontSize: 11, color: Colors.black54),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _idController,
                      style: const TextStyle(color: Colors.black),
                      decoration: const InputDecoration(
                        hintText: 'ID del vecino...',
                        hintStyle: TextStyle(color: Colors.black38),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderSide: BorderSide(width: 2, color: Colors.black),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderSide: BorderSide(width: 2, color: Colors.black),
                        ),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                      onSubmitted: (_) =>
                          _startConversation(_idController.text.trim()),
                    ),
                  ),
                  const SizedBox(width: 12),
                  BrutalistButton(
                    onPressed: () =>
                        _startConversation(_idController.text.trim()),
                    text: 'IR',
                    backgroundColor: Colors.white,
                    icon: Icons.chat,
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        // Lista de chats previos
        FutureBuilder<List<String>>(
          future: me != null
              ? chatService.getChattedUsers(me)
              : Future.value([]),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Center(
                child: CircularProgressIndicator(color: theme.primaryColor),
              );
            }

            final userIds = snapshot.data ?? [];
            if (userIds.isEmpty) {
              return BrutalistContainer(
                backgroundColor: theme.cardColor,
                child: Column(
                  children: [
                    Icon(
                      Icons.chat_bubble_outline,
                      size: 48,
                      color: subtleTextColor.withValues(alpha: 0.3),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'AÚN NO TIENES CHATS.\nUsa la pestaña "Vecinos Activos" para empezar.',
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CONVERSACIONES (${userIds.length})',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: subtleTextColor,
                  ),
                ),
                const SizedBox(height: 12),
                ...userIds.map((id) => _ChatListItem(userId: id)),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildNeighborsTab(BuildContext context) {
    final theme = Theme.of(context);
    final borderColor = theme.primaryColor;
    final subtleTextColor = theme.brightness == Brightness.dark ? Colors.white70 : Colors.black54;

    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: authService.activeProfilesStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(
            child: CircularProgressIndicator(color: borderColor),
          );
        }

        final neighbors = snapshot.data ?? [];

        if (neighbors.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppTheme.accentYellow,
                      border: Border.all(color: Colors.black, width: 3),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black,
                          offset: Offset(4, 4),
                        ),
                      ],
                    ),
                    child: const Icon(Icons.people_outline, size: 64, color: Colors.black),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'SIN VECINOS ACTIVOS',
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Los vecinos aparecen aquí cuando han estado activos en los últimos 5 minutos.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: subtleTextColor),
                  ),
                ],
              ),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: neighbors.length + 1,
          itemBuilder: (context, index) {
            if (index == 0) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  '${neighbors.length} VECINO(S) ACTIVOS AHORA',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: subtleTextColor,
                  ),
                ),
              );
            }
            final neighbor = neighbors[index - 1];
            final id = neighbor['id'] as String? ?? '';
            final name =
                neighbor['full_name'] as String? ??
                'Vecino: ${id.substring(0, 8).toUpperCase()}';

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: InkWell(
                onTap: () => _startConversation(id),
                child: BrutalistContainer(
                  backgroundColor: theme.cardColor,
                  child: Row(
                    children: [
                      Stack(
                        children: [
                            CircleAvatar(
                              backgroundColor: AppTheme.accentBlue,
                              radius: 25,
                              backgroundImage: neighbor['avatar_url'] != null
                                  ? NetworkImage(neighbor['avatar_url'])
                                  : null,
                              child: neighbor['avatar_url'] == null
                                  ? const Icon(Icons.person, color: Colors.white)
                                  : null,
                            ),
                            Positioned(
                              right: 0,
                              bottom: 0,
                              child: Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(
                                  color: AuthService.isUserOnline(neighbor['last_seen']?.toString())
                                      ? Colors.green
                                      : Colors.grey,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: theme.cardColor,
                                    width: 2,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 16,
                              ),
                            ),
                              Text(
                                AuthService.isUserOnline(neighbor['last_seen']?.toString())
                                    ? '● En línea'
                                    : '● ${AuthService.formatLastSeen(neighbor['last_seen']?.toString())}',
                                style: TextStyle(
                                  color: AuthService.isUserOnline(neighbor['last_seen']?.toString())
                                      ? Colors.green
                                      : Colors.grey,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.accentYellow,
                          border: Border.all(color: Colors.black, width: 2),
                        ),
                        child: const Text(
                          'CHATEAR',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 12,
                            color: Colors.black,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

/// Item de chat reutilizable con FutureBuilder para nombre
class _ChatListItem extends StatelessWidget {
  final String userId;
  const _ChatListItem({required this.userId});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: FutureBuilder<Map<String, dynamic>?>(
        future: authService.getProfile(userId),
        builder: (context, snapshot) {
          final profile = snapshot.data;
          final name =
              profile?['full_name'] ??
              'VECINO: ${userId.substring(0, 8).toUpperCase()}';
          final lastSeen = profile?['last_seen']?.toString();
          final isOnline = AuthService.isUserOnline(lastSeen);

          return InkWell(
            onTap: () => context.push('/chat/$userId'),
            child: BrutalistContainer(
              backgroundColor: theme.cardColor,
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: AppTheme.accentBlue,
                    radius: 25,
                    backgroundImage: profile?['avatar_url'] != null
                        ? NetworkImage(profile!['avatar_url'])
                        : null,
                    child: profile?['avatar_url'] == null
                        ? const Icon(Icons.person, color: Colors.white)
                        : null,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          isOnline ? 'En línea' : AuthService.formatLastSeen(lastSeen),
                          style: TextStyle(
                            fontSize: 11,
                            color: isOnline ? Colors.green : (isDark ? Colors.white60 : Colors.black54),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.arrow_forward_ios, size: 16),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
