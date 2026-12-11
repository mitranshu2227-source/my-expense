import 'package:flutter/material.dart';

class AppCategory {
  final String id;
  final String type; // 'income' or 'expense'
  final IconData icon;
  final Color color;
  final String en;
  final String gu;

  const AppCategory({
    required this.id,
    required this.type,
    required this.icon,
    required this.color,
    required this.en,
    required this.gu,
  });

  String name(String lang) => lang == 'gu' ? gu : en;
}

class Categories {
  Categories._();

  static const List<AppCategory> all = [
    // Expense
    AppCategory(
        id: 'food',
        type: 'expense',
        icon: Icons.restaurant,
        color: Color(0xFFF97316),
        en: 'Food & Dining',
        gu: 'ખોરાક'),
    AppCategory(
        id: 'groceries',
        type: 'expense',
        icon: Icons.shopping_basket,
        color: Color(0xFF84CC16),
        en: 'Groceries',
        gu: 'કરિયાણું'),
    AppCategory(
        id: 'transport',
        type: 'expense',
        icon: Icons.directions_bus,
        color: Color(0xFF3B82F6),
        en: 'Transport',
        gu: 'મુસાફરી'),
    AppCategory(
        id: 'shopping',
        type: 'expense',
        icon: Icons.shopping_bag,
        color: Color(0xFFEC4899),
        en: 'Shopping',
        gu: 'ખરીદી'),
    AppCategory(
        id: 'bills',
        type: 'expense',
        icon: Icons.receipt_long,
        color: Color(0xFFEAB308),
        en: 'Bills & Utilities',
        gu: 'બિલ'),
    AppCategory(
        id: 'rent',
        type: 'expense',
        icon: Icons.home,
        color: Color(0xFF8B5CF6),
        en: 'Rent',
        gu: 'ભાડું'),
    AppCategory(
        id: 'health',
        type: 'expense',
        icon: Icons.medical_services,
        color: Color(0xFFEF4444),
        en: 'Health',
        gu: 'આરોગ્ય'),
    AppCategory(
        id: 'education',
        type: 'expense',
        icon: Icons.school,
        color: Color(0xFF06B6D4),
        en: 'Education',
        gu: 'શિક્ષણ'),
    AppCategory(
        id: 'entertainment',
        type: 'expense',
        icon: Icons.movie,
        color: Color(0xFFA855F7),
        en: 'Entertainment',
        gu: 'મનોરંજન'),
    AppCategory(
        id: 'other_exp',
        type: 'expense',
        icon: Icons.more_horiz,
        color: Color(0xFF64748B),
        en: 'Other',
        gu: 'અન્ય'),
    // Income
    AppCategory(
        id: 'salary',
        type: 'income',
        icon: Icons.payments,
        color: Color(0xFF16A34A),
        en: 'Salary',
        gu: 'પગાર'),
    AppCategory(
        id: 'business',
        type: 'income',
        icon: Icons.store,
        color: Color(0xFF0EA5E9),
        en: 'Business',
        gu: 'વ્યવસાય'),
    AppCategory(
        id: 'investment',
        type: 'income',
        icon: Icons.trending_up,
        color: Color(0xFF14B8A6),
        en: 'Investment',
        gu: 'રોકાણ'),
    AppCategory(
        id: 'gift',
        type: 'income',
        icon: Icons.card_giftcard,
        color: Color(0xFFF43F5E),
        en: 'Gift',
        gu: 'ભેટ'),
    AppCategory(
        id: 'other_inc',
        type: 'income',
        icon: Icons.add_card,
        color: Color(0xFF64748B),
        en: 'Other',
        gu: 'અન્ય'),
  ];

  static List<AppCategory> forType(String type) =>
      all.where((c) => c.type == type).toList();

  static AppCategory byId(String id) {
    for (final c in all) {
      if (c.id == id) return c;
    }
    return all.firstWhere((c) => c.id == 'other_exp');
  }
}
