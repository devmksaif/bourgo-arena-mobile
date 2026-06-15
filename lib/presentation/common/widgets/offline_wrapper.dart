import 'package:bourgo_arena_mobile/core/di/locator.dart';
import 'package:bourgo_arena_mobile/core/services/connectivity_service.dart';
import 'package:bourgo_arena_mobile/presentation/common/widgets/offline_banner.dart';
import 'package:flutter/material.dart';

class OfflineWrapper extends StatefulWidget {
  final Widget child;

  const OfflineWrapper({super.key, required this.child});

  @override
  State<OfflineWrapper> createState() => _OfflineWrapperState();
}

class _OfflineWrapperState extends State<OfflineWrapper> {
  late final ConnectivityService _service;

  @override
  void initState() {
    super.initState();
    _service = locator<ConnectivityService>();
    _service.status.addListener(_onStatusChanged);
  }

  void _onStatusChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _service.status.removeListener(_onStatusChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isOnline = _service.isOnline;

    return Column(
      children: [
        if (!isOnline) const OfflineBanner(),
        Expanded(child: widget.child),
      ],
    );
  }
}
