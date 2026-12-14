import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/language_provider.dart';
import 'custom_card.dart';

class StatsGrid extends StatelessWidget {
  final double minDelay;
  final double maxDelay;
  final double avgDelay;
  final double packetLoss;
  final int sent;
  final int received;

  const StatsGrid({
    Key? key,
    required this.minDelay,
    required this.maxDelay,
    required this.avgDelay,
    required this.packetLoss,
    required this.sent,
    required this.received,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final langProvider = Provider.of<LanguageProvider>(context);

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.5,
      children: [
        _buildStatCard(
          context,
          title: langProvider.t('stat_min'),
          value: minDelay == double.infinity ? '--' : '${minDelay.toStringAsFixed(1)} ms',
          icon: Icons.trending_down,
          color: Colors.green,
        ),
        _buildStatCard(
          context,
          title: langProvider.t('stat_avg'),
          value: avgDelay == 0.0 ? '--' : '${avgDelay.toStringAsFixed(1)} ms',
          icon: Icons.analytics,
          color: Theme.of(context).primaryColor,
        ),
        _buildStatCard(
          context,
          title: langProvider.t('stat_max'),
          value: maxDelay == 0.0 ? '--' : '${maxDelay.toStringAsFixed(1)} ms',
          icon: Icons.trending_up,
          color: Colors.deepOrange,
        ),
        _buildStatCard(
          context,
          title: langProvider.t('stat_loss'),
          value: '${packetLoss.toStringAsFixed(1)}%',
          subtitle: langProvider.t('stat_sent_recv', args: {
            'sent': sent.toString(),
            'recv': received.toString(),
          }),
          icon: Icons.warning_amber_rounded,
          color: packetLoss > 0 ? Colors.red : Colors.green[600]!,
        ),
      ],
    );
  }

  Widget _buildStatCard(
    BuildContext context, {
    required String title,
    required String value,
    String? subtitle,
    required IconData icon,
    required Color color,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return CustomCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: isDark ? Colors.grey[400] : Colors.grey[600],
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Icon(
                icon,
                color: color.withOpacity(0.85),
                size: 18,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              letterSpacing: -0.5,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                color: isDark ? Colors.grey[500] : Colors.grey[600],
                fontSize: 10,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
