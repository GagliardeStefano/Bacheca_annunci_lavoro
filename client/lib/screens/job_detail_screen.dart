import 'package:flutter/material.dart';

import '../models/job.dart';
import '../services/auth_state.dart';
import '../utils/date_formatter.dart';
import 'apply_screen.dart';

/// Schermata di dettaglio di un annuncio di lavoro (R5).
class JobDetailScreen extends StatelessWidget {
  final Job job;
  final AuthState authState;

  const JobDetailScreen({
    super.key,
    required this.job,
    required this.authState,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isCompany = authState.isAuthenticated;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dettaglio Annuncio'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              job.title,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  Icons.business,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  job.companyName,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(
                  Icons.calendar_today,
                  size: 16,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Text(
                  'Pubblicato il ${formatDate(job.createdAt, includeTime: true)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const Divider(height: 32),
            Text(
              'Descrizione della posizione',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              job.description,
              style: theme.textTheme.bodyLarge?.copyWith(height: 1.5),
            ),
            if (isCompany) ...[
              const SizedBox(height: 28),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: theme.colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: theme.colorScheme.onSecondaryContainer,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Hai effettuato l\'accesso come azienda. Solo i candidati non autenticati possono inviare candidature.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSecondaryContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: isCompany
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton.icon(
                  onPressed: () async {
                    final submitted = await Navigator.of(context).push<bool>(
                      MaterialPageRoute(
                        builder: (_) => ApplyScreen(
                          job: job,
                          apiClient: authState.apiClient,
                        ),
                      ),
                    );
                    if (submitted == true && context.mounted) {
                      Navigator.of(context).pop();
                    }
                  },
                  icon: const Icon(Icons.send),
                  label: const Text('Candidati a questo annuncio'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                ),
              ),
            ),
    );
  }
}
