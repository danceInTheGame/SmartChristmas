// screens/events_screen.dart
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class EventsScreen extends StatefulWidget {
  const EventsScreen({super.key});

  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final supabase = Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Événements'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Aujourd\'hui'),
            Tab(text: 'À venir'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _EventsList(filter: EventFilter.today),
          _EventsList(filter: EventFilter.upcoming),
        ],
      ),
    );
  }
}

enum EventFilter { today, upcoming }

class _EventsList extends StatefulWidget {
  final EventFilter filter;
  const _EventsList({required this.filter});

  @override
  State<_EventsList> createState() => _EventsListState();
}

class _EventsListState extends State<_EventsList> {
  final supabase = Supabase.instance.client;
  List<dynamic> _events = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadEvents();
  }

  Future<void> _loadEvents() async {
    setState(() => _isLoading = true);
    
    try {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final tomorrow = today.add(const Duration(days: 1));

      var query = supabase.from('events').select('*, locations(*)');

      if (widget.filter == EventFilter.today) {
        query = query
            .gte('start_date', today.toIso8601String())
            .lt('start_date', tomorrow.toIso8601String());
      } else {
        query = query.gte('start_date', tomorrow.toIso8601String());
      }

      final response = await query.order('start_date').limit(50);

      setState(() {
        _events = response;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading events: $e');
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_events.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.event_busy, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              widget.filter == EventFilter.today 
                  ? 'Aucun événement aujourd\'hui' 
                  : 'Aucun événement à venir',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadEvents,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _events.length,
        itemBuilder: (context, index) {
          final event = _events[index];
          final location = event['locations'];
          final startDate = DateTime.parse(event['start_date']);

          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                child: Icon(
                  _getCategoryIcon(event['category']),
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              title: Text(event['title']),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (location != null) Text('📍 ${location['name']}'),
                  Text('🕐 ${_formatDateTime(startDate)}'),
                  if (event['price_min'] != null && event['price_min'] > 0)
                    Text('💰 À partir de ${event['price_min']} FCFA'),
                ],
              ),
              isThreeLine: true,
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            ),
          );
        },
      ),
    );
  }

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'concert': return Icons.music_note;
      case 'marché': return Icons.storefront;
      case 'soirée': return Icons.nightlife;
      case 'exposition': return Icons.museum;
      case 'spectacle': return Icons.theater_comedy;
      case 'atelier': return Icons.construction;
      default: return Icons.event;
    }
  }

  String _formatDateTime(DateTime date) {
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}

