import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// screens/deals_screen.dart
class DealsScreen extends StatefulWidget {
  const DealsScreen({super.key});

  @override
  State<DealsScreen> createState() => _DealsScreenState();
}

class _DealsScreenState extends State<DealsScreen> {
  final supabase = Supabase.instance.client;
  List<dynamic> _deals = [];
  bool _isLoading = true;
  String _selectedCategory = 'Tout';

  final List<String> _categories = [
    'Tout',
    'restaurant',
    'shopping',
    'loisirs',
    'hébergement',
    'autre',
  ];

  @override
  void initState() {
    super.initState();
    _loadDeals();
  }

  Future<void> _loadDeals() async {
    setState(() => _isLoading = true);

    try {
      final now = DateTime.now();
      var query = supabase
          .from('deals')
          .select('*, locations(*)')
          .lte('start_date', now.toIso8601String())
          .gte('end_date', now.toIso8601String());

      if (_selectedCategory != 'Tout') {
        query = query.eq('category', _selectedCategory);
      }

      final response = await query.order('created_at', ascending: false).limit(50);

      setState(() {
        _deals = response;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading deals: $e');
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Promotions'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(50),
          child: SizedBox(
            height: 50,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _categories.length,
              itemBuilder: (context, index) {
                final category = _categories[index];
                final isSelected = category == _selectedCategory;
                
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(category),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() => _selectedCategory = category);
                      _loadDeals();
                    },
                  ),
                );
              },
            ),
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _deals.isEmpty
              ? const Center(child: Text('Aucune promotion disponible'))
              : RefreshIndicator(
                  onRefresh: _loadDeals,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _deals.length,
                    itemBuilder: (context, index) {
                      final deal = _deals[index];
                      final location = deal['locations'];
                      final oldPrice = deal['old_price'];
                      final newPrice = deal['new_price'];
                      final discount = oldPrice != null
                          ? ((oldPrice - newPrice) / oldPrice * 100).round()
                          : null;

                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  if (discount != null)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.red,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        '-$discount%',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      deal['title'],
                                      style: Theme.of(context).textTheme.titleMedium,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              if (deal['description'] != null)
                                Text(deal['description']),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  if (oldPrice != null)
                                    Text(
                                      '$oldPrice FCFA',
                                      style: const TextStyle(
                                        decoration: TextDecoration.lineThrough,
                                        color: Colors.grey,
                                      ),
                                    ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '$newPrice FCFA',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 18,
                                      color: Colors.green,
                                    ),
                                  ),
                                ],
                              ),
                              if (location != null) ...[
                                const SizedBox(height: 8),
                                Text('📍 ${location['name']}'),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}

