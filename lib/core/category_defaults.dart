import 'package:flutter/material.dart';
import '../data/models/enums.dart';
import '../data/models/category_model.dart';

class CategoryDefaults {
  static final List<CategoryModel> defaultExpenses = [
    CategoryModel(id: 'def_food', name: 'Food', type: TransactionType.expense, iconCode: Icons.restaurant.codePoint, isDefault: true),
    CategoryModel(id: 'def_groceries', name: 'Groceries', type: TransactionType.expense, iconCode: Icons.shopping_basket.codePoint, isDefault: true),
    CategoryModel(id: 'def_rent', name: 'Rent', type: TransactionType.expense, iconCode: Icons.home.codePoint, isDefault: true),
    CategoryModel(id: 'def_travel', name: 'Travel', type: TransactionType.expense, iconCode: Icons.flight.codePoint, isDefault: true),
    CategoryModel(id: 'def_fuel', name: 'Fuel', type: TransactionType.expense, iconCode: Icons.local_gas_station.codePoint, isDefault: true),
    CategoryModel(id: 'def_shopping', name: 'Shopping', type: TransactionType.expense, iconCode: Icons.shopping_bag.codePoint, isDefault: true),
    CategoryModel(id: 'def_entertainment', name: 'Entertainment', type: TransactionType.expense, iconCode: Icons.movie.codePoint, isDefault: true),
    CategoryModel(id: 'def_bills', name: 'Bills', type: TransactionType.expense, iconCode: Icons.receipt_long.codePoint, isDefault: true),
    CategoryModel(id: 'def_medical', name: 'Medical', type: TransactionType.expense, iconCode: Icons.medical_services.codePoint, isDefault: true),
    CategoryModel(id: 'def_education', name: 'Education', type: TransactionType.expense, iconCode: Icons.school.codePoint, isDefault: true),
    CategoryModel(id: 'def_donations', name: 'Donations', type: TransactionType.expense, iconCode: Icons.volunteer_activism.codePoint, isDefault: true),
    CategoryModel(id: 'def_subscriptions', name: 'Subscriptions', type: TransactionType.expense, iconCode: Icons.subscriptions.codePoint, isDefault: true),
    CategoryModel(id: 'def_others_exp', name: 'Others', type: TransactionType.expense, iconCode: Icons.more_horiz.codePoint, isDefault: true),
  ];

  static final List<CategoryModel> defaultIncomes = [
    CategoryModel(id: 'def_salary', name: 'Salary', type: TransactionType.income, iconCode: Icons.account_balance_wallet.codePoint, isDefault: true),
    CategoryModel(id: 'def_business', name: 'Business', type: TransactionType.income, iconCode: Icons.business_center.codePoint, isDefault: true),
    CategoryModel(id: 'def_freelance', name: 'Freelance', type: TransactionType.income, iconCode: Icons.laptop_mac.codePoint, isDefault: true),
    CategoryModel(id: 'def_investment', name: 'Investment', type: TransactionType.income, iconCode: Icons.trending_up.codePoint, isDefault: true),
    CategoryModel(id: 'def_gifts', name: 'Gifts', type: TransactionType.income, iconCode: Icons.card_giftcard.codePoint, isDefault: true),
    CategoryModel(id: 'def_others_inc', name: 'Other', type: TransactionType.income, iconCode: Icons.more_horiz.codePoint, isDefault: true),
  ];

  static List<CategoryModel> get allDefaults => [...defaultExpenses, ...defaultIncomes];
}
