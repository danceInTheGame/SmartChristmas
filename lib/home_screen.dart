import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final supabase = Supabase.instance.client;
  bool _isLoading = true;
  List<dynamic> _todayEvents = [];
  List<dynamic> _activeDeals = [];
  int _unreadAlerts = 0;

  @override
  void initState() {
    super.initState();
    _loadHomeData();
  }

  Future<void> _loadHomeData() async {
    try {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final tomorrow = today.add(const Duration(days: 1));

      // Événements d'aujourd'hui
      final eventsResponse = await supabase
          .from('events')
          .select('*, locations(*)')
          .gte('start_date', today.toIso8601String())
          .lt('start_date', tomorrow.toIso8601String())
          .order('start_date')
          .limit(5);

      // Promotions actives
      final dealsResponse = await supabase
          .from('deals')
          .select('*, locations(*)')
          .lte('start_date', now.toIso8601String())
          .gte('end_date', now.toIso8601String())
          .order('created_at', ascending: false)
          .limit(5);

      // Alertes non lues (nécessite user_id)
      // Pour le MVP, on peut simuler ou récupérer depuis auth
      final user = supabase.auth.currentUser;
      if (user != null) {
        final alertsResponse = await supabase
            .from('alerts')
            .select('id')
            .eq('user_id', user.id)
            .eq('is_read', false)
            .count();
        
        _unreadAlerts = alertsResponse.count;
      }

      setState(() {
        _todayEvents = eventsResponse;
        _activeDeals = dealsResponse;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading home data: $e');
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🎄 Smart Christmas'),
        actions: [
          if (_unreadAlerts > 0)
            Badge(
              label: Text('$_unreadAlerts'),
              child: IconButton(
                icon: const Icon(Icons.notifications_outlined),
                onPressed: () {
                  // Navigation vers AlertsScreen via index
                  DefaultTabController.of(context)?.animateTo(3);
                },
              ),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadHomeData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildWelcomeHeader(),
                    const SizedBox(height: 16),
                    _buildQuickActions(),
                    const SizedBox(height: 24),
                    _buildTodayEvents(),
                    const SizedBox(height: 24),
                    _buildActiveDeals(),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildWelcomeHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Theme.of(context).colorScheme.primaryContainer,
            Theme.of(context).colorScheme.secondaryContainer,
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Bienvenue ! 👋',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Découvrez les meilleurs événements et promos de Lomé',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: _QuickActionCard(
              icon: Icons.event,
              label: 'Événements',
              color: Colors.purple,
              onTap: () {
                // Navigation via bottom nav
                final scaffold = Scaffold.of(context);
                if (scaffold.hasDrawer) {
                  DefaultTabController.of(context)?.animateTo(1);
                }
              },
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _QuickActionCard(
              icon: Icons.local_offer,
              label: 'Promos',
              color: Colors.orange,
              onTap: () {
                DefaultTabController.of(context)?.animateTo(2);
              },
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _QuickActionCard(
              icon: Icons.map,
              label: 'Carte',
              color: Colors.blue,
              onTap: () {
                // TODO: Implémenter la carte interactive
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Carte à venir ! 🗺️')),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTodayEvents() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Aujourd\'hui',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              TextButton(
                onPressed: () => DefaultTabController.of(context)?.animateTo(1),
                child: const Text('Voir tout'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _todayEvents.isEmpty
            ? const Padding(
                padding: EdgeInsets.all(16),
                child: Center(
                  child: Text('Aucun événement aujourd\'hui'),
                ),
              )
            : SizedBox(
                height: 200,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _todayEvents.length,
                  itemBuilder: (context, index) {
                    final event = _todayEvents[index];
                    return _EventCard(event: event);
                  },
                ),
              ),
      ],
    );
  }

  Widget _buildActiveDeals() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Bonnes affaires 🔥',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              TextButton(
                onPressed: () => DefaultTabController.of(context)?.animateTo(2),
                child: const Text('Voir tout'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _activeDeals.isEmpty
            ? const Padding(
                padding: EdgeInsets.all(16),
                child: Center(
                  child: Text('Aucune promo active'),
                ),
              )
            : ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _activeDeals.length,
                itemBuilder: (context, index) {
                  final deal = _activeDeals[index];
                  return _DealCard(deal: deal);
                },
              ),
      ],
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionCard({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Icon(icon, size: 32, color: color),
              const SizedBox(height: 8),
              Text(
                label,
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EventCard extends StatelessWidget {
  final Map<String, dynamic> event;

  const _EventCard({required this.event});

  @override
  Widget build(BuildContext context) {
    final location = event['locations'];
    
    return Card(
      margin: const EdgeInsets.only(right: 12),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: 280,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 120,
              color: Colors.grey[300],
              child: event['image_url'] != null
                  ? Image.network(event['image_url'], fit: BoxFit.cover)
                  : const Center(child: Icon(Icons.event, size: 40)),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event['title'],
                    style: Theme.of(context).textTheme.titleMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  if (location != null)
                    Text(
                      location['name'],
                      style: Theme.of(context).textTheme.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DealCard extends StatelessWidget {
  final Map<String, dynamic> deal;

  const _DealCard({required this.deal});

  @override
  Widget build(BuildContext context) {
    final oldPrice = deal['old_price'];
    final newPrice = deal['new_price'];
    final discount = oldPrice != null 
        ? ((oldPrice - newPrice) / oldPrice * 100).round() 
        : null;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.red,
          child: discount != null 
              ? Text('-$discount%', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))
              : const Icon(Icons.local_offer, color: Colors.white),
        ),
        title: Text(deal['title'], maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: oldPrice != null
            ? Text('${oldPrice} FCFA → ${newPrice} FCFA')
            : Text('${newPrice} FCFA'),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      ),
    );
  }
}