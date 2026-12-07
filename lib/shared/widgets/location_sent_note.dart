import 'package:flutter/material.dart';

import '../tokens.dart';

/// "Your location is sent with this request…" (server migration 144, user
/// 2026-12-07: "all the requests that would go on the pending approval would
/// have a location"). Shown at the end of every form an employee files; the API
/// classes add the position itself.
class LocationSentNote extends StatelessWidget {
  const LocationSentNote({super.key});

  @override
  Widget build(BuildContext context) {
    final t = HrisTokens.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: HrisSpace.s3),
      child: Text(
        'Your location is sent with this request so HR can see where you filed it.',
        style: TextStyle(fontSize: HrisType.xs, height: 18 / 12, color: t.muted),
      ),
    );
  }
}
