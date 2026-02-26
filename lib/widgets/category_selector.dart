import 'package:flutter/material.dart';

class CategorySelector extends StatelessWidget {
  final List<String> categories = ['Músicas', 'Favoritos', 'Recentes', 'Esteira'];
  final String selected;
  final Function(String) onSelect;

  CategorySelector({super.key, required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: categories.length,
        itemBuilder: (context, index) {
          bool isSelected = selected == categories[index];
          return Padding(
            padding: const EdgeInsets.only(right: 20),
            child: GestureDetector(
              onTap: () => onSelect(categories[index]),
              child: Text(
                categories[index],
                style: TextStyle(
                  color: isSelected ? Colors.blueAccent : Colors.blueGrey,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  fontSize: 16,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}