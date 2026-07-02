import 'package:flutter/material.dart';
import '../../config/theme.dart';
import '../../services/api_service.dart';

class InvitationsScreen extends StatefulWidget {
  const InvitationsScreen({super.key});

  @override
  State<InvitationsScreen> createState() => _InvitationsScreenState();
}

class _InvitationsScreenState extends State<InvitationsScreen> {
  List<Map<String, dynamic>> _invitations = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadInvitations();
  }

  Future<void> _loadInvitations() async {
    setState(() => _isLoading = true);
    try {
      final api = ApiService();
      final res = await api.get('/trips/invitations');
      final list = res['invitations'] as List? ?? [];
      setState(() => _invitations = list.map((e) => e as Map<String, dynamic>).toList());
    } catch (_) {}
    setState(() => _isLoading = false);
  }

  Future<void> _respond(String invitationId, bool accept) async {
    try {
      final api = ApiService();
      await api.post('/trips/invitations/$invitationId/${accept ? 'accept' : 'reject'}', {});
      _loadInvitations();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('Trip Invitations')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _invitations.isEmpty
              ? const Center(
                  child: Text('No pending invitations', style: TextStyle(color: AppTheme.textSecondary)),
                )
              : RefreshIndicator(
                  onRefresh: _loadInvitations,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(20),
                    itemCount: _invitations.length,
                    itemBuilder: (_, i) {
                      final inv = _invitations[i];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppTheme.cardDark,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppTheme.electricBlue.withOpacity(0.15)),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 48, height: 48,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [AppTheme.electricBlue, AppTheme.purple],
                                ),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const Center(
                                child: Icon(Icons.flight, color: Colors.white, size: 22),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    inv['trip_name']?.toString() ?? 'Unknown Trip',
                                    style: const TextStyle(color: AppTheme.textPrimary, fontSize: 15, fontWeight: FontWeight.w600),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Invited by ${inv['invited_by']?.toString() ?? 'Unknown'}',
                                    style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.check_circle_outline, color: AppTheme.mintGreen),
                              onPressed: () => _respond(inv['id']?.toString() ?? '', true),
                            ),
                            IconButton(
                              icon: const Icon(Icons.cancel_outlined, color: AppTheme.red),
                              onPressed: () => _respond(inv['id']?.toString() ?? '', false),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
