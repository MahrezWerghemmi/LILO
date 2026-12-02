import 'package:flutter/material.dart';

class RoomCard extends StatelessWidget {
  const RoomCard({super.key, required this.name, required this.members});
  final String name;
  final int members;

  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          leading: const CircleAvatar(child: Icon(Icons.spa_outlined)),
          title: Text(name),
          subtitle: Text('$members studying now'),
          trailing: const Icon(Icons.chevron_right),
        ),
      );
}
