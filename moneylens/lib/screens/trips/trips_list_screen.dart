import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../providers/trip_provider.dart';
import '../../services/pdf_service.dart';
import '../../widgets/glass_card.dart';
import 'trip_detail_screen.dart';
import 'create_trip_screen.dart';

class TripsListScreen extends StatefulWidget {
  const TripsListScreen({super.key});

  @override
  State<TripsListScreen> createState() => _TripsListScreenState();
}

class _TripsListScreenState extends State<TripsListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TripProvider>().loadTrips();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TripProvider>();

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Plan Trip',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.picture_as_pdf, color: AppTheme.mintGreen),
                  tooltip: 'Export PDF',
                  onPressed: () async {
                    final provider = context.read<TripProvider>();
                    if (provider.trips.isNotEmpty) {
                      final trip = provider.trips.first;
                      try {
                        if (trip.id != null) await PdfService().tripReport(trip.id!);
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Error: $e'), backgroundColor: AppTheme.red),
                          );
                        }
                      }
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Track trip expenses and split bills',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
            ),
            const SizedBox(height: 20),
            if (provider.trips.isEmpty)
              _buildEmptyState(context)
            else
              ...provider.trips.map((trip) => _buildTripCard(context, trip)),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton.icon(
                onPressed: () async {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const CreateTripScreen()),
                  );
                  if (result == true && mounted) {
                    provider.loadTrips();
                  }
                },
                icon: const Icon(Icons.add),
                label: const Text('Plan New Trip'),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return GlassCard(
      child: Column(
        children: [
          const Text('✈️', style: TextStyle(fontSize: 48)),
          const SizedBox(height: 16),
          const Text(
            'No trips planned yet',
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 16),
          ),
          const SizedBox(height: 8),
          const Text(
            'Plan a trip and split expenses with friends',
            style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CreateTripScreen()),
              );
              if (result == true && mounted) {
                context.read<TripProvider>().loadTrips();
              }
            },
            icon: const Icon(Icons.add),
            label: const Text('Plan Trip'),
          ),
        ],
      ),
    );
  }

  Widget _buildTripCard(BuildContext context, dynamic trip) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCardTappable(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => TripDetailScreen(tripId: trip.id!)),
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.electricBlue, AppTheme.purple],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Center(
                child: Text('✈️', style: TextStyle(fontSize: 24)),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    trip.name,
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (trip.destination != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      trip.destination,
                      style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                    ),
                  ],
                  if (trip.budget > 0)
                    Text(
                      'Budget: ₹${trip.budget.toStringAsFixed(0)}',
                      style: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
                    ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppTheme.textMuted),
          ],
        ),
      ),
    );
  }
}