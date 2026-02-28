import 'package:flutter/material.dart';

import '../../core/data/mock_rewards_service.dart';

class RewardsScreen extends StatelessWidget {
  const RewardsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final rewards = MockRewardsService().getRewards();
    return Scaffold(
      appBar: AppBar(title: const Text('Recompensas')),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: rewards.length,
        itemBuilder: (context, index) {
          final r = rewards[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                child: Text('${r.points}', style: TextStyle(color: Theme.of(context).colorScheme.onPrimaryContainer)),
              ),
              title: Text(r.name),
              subtitle: Text(r.description),
            ),
          );
        },
      ),
    );
  }
}
