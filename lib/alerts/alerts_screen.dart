import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// screens/alerts_screen.dart
class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  final supabase = Supabase.instance.client;
  List<dynamic> _alerts = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAlerts();
  }

  Future<void> _loadAlerts() async {
    setState(() => _isLoading = true);

    try {
      final user = supabase.auth.currentUser;
      if (user == null) {
        setState(() {
          _alerts = [];
          _isLoading = false;
        });
        return;
      }

      final response = await supabase
          .from('alerts')
          .select()
          .eq('user_id', user.id)
          .order('created_at', ascending: false)
          .limit(50);

      setState(() {
        _alerts = response;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading alerts: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _markAsRead(String alertId) async {
    try {
      await supabase.from('alerts').update({'is_read': true}).eq('id', alertId);
      _loadAlerts();
    } catch (e) {
      debugPrint('Error marking alert as read: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Alertes'),
        actions: [
          if (_alerts.any((a) => !a['is_read']))
            TextButton(
              onPressed: () async {
                final user = supabase.auth.currentUser;
                if (user != null) {
                  await supabase
                      .from('alerts')
                      .update({'is_read': true})
                      .eq('user_id', user.id);
                  _loadAlerts();
                }
              },
              child: const Text('Tout marquer comme lu'),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _alerts.isEmpty
              ? const Center(child: Text('Aucune alerte'))
              : RefreshIndicator(
                  onRefresh: _loadAlerts,
                  child: ListView.builder(
                    itemCount: _alerts.length,
                    itemBuilder: (context, index) {
                      final alert = _alerts[index];
                      final isRead = alert['is_read'] ?? false;

                      return Dismissible(
                        key: Key(alert['id']),
                        onDismissed: (direction) {
                          _markAsRead(alert['id']);
                        },
                        background: Container(
                          color: Colors.green,
                          alignment: Alignment.centerLeft,
                          padding: const EdgeInsets.only(left: 20),
                          child: const Icon(Icons.check, color: Colors.white),
                        ),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: isRead
                                ? Colors.grey[300]
                                : Theme.of(context).colorScheme.primaryContainer,
                            child: Icon(
                              _getAlertIcon(alert['type']),
                              color: isRead ? Colors.grey : Theme.of(context).colorScheme.primary,
                            ),
                          ),
                          title: Text(
                            alert['title'],
                            style: TextStyle(
                              fontWeight: isRead ? FontWeight.normal : FontWeight.bold,
                            ),
                          ),
                          subtitle: Text(alert['message']),
                          trailing: !isRead
                              ? const Icon(Icons.circle, color: Colors.blue, size: 12)
                              : null,
                          onTap: () => _markAsRead(alert['id']),
                        ),
                      );
                    },
                  ),
                ),
    );
  }

  IconData _getAlertIcon(String type) {
    switch (type) {
      case 'event': return Icons.event;
      case 'deal': return Icons.local_offer;
      case 'reminder': return Icons.alarm;
      case 'system': return Icons.info;
      default: return Icons.notifications;
    }
  }
}