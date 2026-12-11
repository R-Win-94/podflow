import 'package:material_ui/material_ui.dart';

class AccentColorPicker extends StatelessWidget {
  final Color selectedColor;
  final ValueChanged<Color> onColorSelected;

  const AccentColorPicker({
    super.key,
    required this.selectedColor,
    required this.onColorSelected,
  });

  static const List<Color> presetColors = [
    Color(0xFF1B8A5A),
    Color(0xFF006A6A),
    Color(0xFF2B5B84),
    Color(0xFF7A4E2D),
    Color(0xFF6B4FA1),
    Color(0xFF9E3B33),
  ];

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: presetColors.map((color) {
        final isSelected = selectedColor.toARGB32() == color.toARGB32();
        return InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: () => onColorSelected(color),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: isSelected
                  ? Border.all(
                      color: Theme.of(context).colorScheme.onSurface,
                      width: 3,
                    )
                  : null,
            ),
            child: isSelected
                ? const Icon(Icons.check, color: Colors.white, size: 20)
                : null,
          ),
        );
      }).toList(),
    );
  }
}
