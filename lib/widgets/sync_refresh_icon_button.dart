import 'package:material_ui/material_ui.dart';

class SyncRefreshIconButton extends StatefulWidget {
  final bool isSyncing;
  final String tooltip;
  final VoidCallback? onPressed;

  const SyncRefreshIconButton({
    super.key,
    required this.isSyncing,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  State<SyncRefreshIconButton> createState() => _SyncRefreshIconButtonState();
}

class _SyncRefreshIconButtonState extends State<SyncRefreshIconButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spinController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void initState() {
    super.initState();
    if (widget.isSyncing) {
      _spinController.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant SyncRefreshIconButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isSyncing && !_spinController.isAnimating) {
      _spinController.repeat();
    } else if (!widget.isSyncing && _spinController.isAnimating) {
      _spinController.stop();
      _spinController.reset();
    }
  }

  @override
  void dispose() {
    _spinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: widget.tooltip,
      onPressed: widget.isSyncing ? null : widget.onPressed,
      icon: RotationTransition(
        turns: _spinController,
        child: const Icon(Icons.refresh),
      ),
    );
  }
}