import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert'; // For converting data to/from JSON
import 'package:fl_chart/fl_chart.dart'; // For creating charts
import 'package:intl/intl.dart'; // For formatting dates

// The main function is the entry point of every Flutter app
void main() {
  runApp(const ExpenseTrackerApp());
}

// This is the root widget of our application
class ExpenseTrackerApp extends StatelessWidget {
  const ExpenseTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Expense Tracker',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: const ExpenseTrackerHome(),
    );
  }
}

// This class represents a single expense
class Expense {
  final String id; // Unique identifier for each expense
  final double amount; // How much money was spent
  final String category; // What category (Food, Transport, etc.)
  final DateTime date; // When the expense occurred

  // Constructor - this is how we create a new Expense object
  Expense({
    required this.id,
    required this.amount,
    required this.category,
    required this.date,
  });

  // Convert an Expense object to a Map (key-value pairs) so we can save it
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'amount': amount,
      'category': category,
      'date': date.toIso8601String(), // Convert date to string format
    };
  }

  // Create an Expense object from a Map (when loading from storage)
  factory Expense.fromJson(Map<String, dynamic> json) {
    return Expense(
      id: json['id'],
      amount: json['amount'],
      category: json['category'],
      date: DateTime.parse(json['date']), // Convert string back to DateTime
    );
  }
}

// StatefulWidget is used when the UI needs to change based on data
class ExpenseTrackerHome extends StatefulWidget {
  const ExpenseTrackerHome({super.key});

  @override
  State<ExpenseTrackerHome> createState() => _ExpenseTrackerHomeState();
}

class _ExpenseTrackerHomeState extends State<ExpenseTrackerHome> {
  // List to store all expenses
  List<Expense> expenses = [];
  
  // Available categories for expenses
  final List<String> categories = [
    'Food',
    'Transport',
    'Entertainment',
    'Shopping',
    'Bills',
    'Other'
  ];

  @override
  void initState() {
    super.initState();
    // Load saved expenses when the app starts
    _loadExpenses();
  }

  // Load expenses from local storage (SharedPreferences)
  Future<void> _loadExpenses() async {
    // Get access to SharedPreferences (local storage)
    final prefs = await SharedPreferences.getInstance();
    
    // Get the saved expenses as a list of strings
    final List<String>? expensesJson = prefs.getStringList('expenses');
    
    // If we have saved expenses, convert them back to Expense objects
    if (expensesJson != null) {
      setState(() {
        expenses = expensesJson
            .map((item) => Expense.fromJson(json.decode(item)))
            .toList();
      });
    }
  }

  // Save expenses to local storage
  Future<void> _saveExpenses() async {
    final prefs = await SharedPreferences.getInstance();
    
    // Convert each Expense object to JSON string and save
    final List<String> expensesJson = expenses
        .map((expense) => json.encode(expense.toJson()))
        .toList();
    
    await prefs.setStringList('expenses', expensesJson);
  }

  // Add a new expense to the list
  void _addExpense(double amount, String category, DateTime date) {
    setState(() {
      // Create a new expense with a unique ID based on current time
      expenses.add(Expense(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        amount: amount,
        category: category,
        date: date,
      ));
    });
    // Save to local storage after adding
    _saveExpenses();
  }

  // Delete an expense from the list
  void _deleteExpense(String id) {
    setState(() {
      // Remove the expense with matching id
      expenses.removeWhere((expense) => expense.id == id);
    });
    // Save to local storage after deleting
    _saveExpenses();
  }

  // Calculate total spending for each category
  Map<String, double> _getCategoryTotals() {
    Map<String, double> totals = {};
    
    // Loop through each expense and add to category total
    for (var expense in expenses) {
      totals[expense.category] = (totals[expense.category] ?? 0) + expense.amount;
    }
    
    return totals;
  }

  // Show dialog to add a new expense
  void _showAddExpenseDialog() {
    // Controllers to get text from input fields
    final amountController = TextEditingController();
    String selectedCategory = categories[0]; // Default to first category
    DateTime selectedDate = DateTime.now(); // Default to today

    showDialog(
      context: context,
      builder: (BuildContext context) {
        // StatefulBuilder allows us to update the dialog when date/category changes
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Add Expense'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Amount input field
                    TextField(
                      controller: amountController,
                      decoration: const InputDecoration(
                        labelText: 'Amount',
                        prefixText: '\$',
                      ),
                      keyboardType: TextInputType.numberWithOptions(decimal: true),
                    ),
                    const SizedBox(height: 16),
                    
                    // Category dropdown
                    DropdownButtonFormField<String>(
                      initialValue: selectedCategory,
                      decoration: const InputDecoration(
                        labelText: 'Category',
                      ),
                      items: categories.map((String category) {
                        return DropdownMenuItem<String>(
                          value: category,
                          child: Text(category),
                        );
                      }).toList(),
                      onChanged: (String? newValue) {
                        if (newValue != null) {
                          setDialogState(() {
                            selectedCategory = newValue;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    
                    // Date picker button
                    ListTile(
                      title: const Text('Date'),
                      subtitle: Text(DateFormat('MMM dd, yyyy').format(selectedDate)),
                      trailing: const Icon(Icons.calendar_today),
                      onTap: () async {
                        // Show date picker dialog
                        final DateTime? picked = await showDatePicker(
                          context: context,
                          initialDate: selectedDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now(),
                        );
                        if (picked != null) {
                          setDialogState(() {
                            selectedDate = picked;
                          });
                        }
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                // Cancel button
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
                // Add button
                TextButton(
                  onPressed: () {
                    // Validate and add expense
                    final amount = double.tryParse(amountController.text);
                    if (amount != null && amount > 0) {
                      _addExpense(amount, selectedCategory, selectedDate);
                      Navigator.of(context).pop();
                    }
                  },
                  child: const Text('Add'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // Calculate category totals for display
    final categoryTotals = _getCategoryTotals();
    
    // Calculate grand total of all expenses
    final double totalSpending = expenses.fold(0, (sum, expense) => sum + expense.amount);

    return Scaffold(
      // Top app bar
      appBar: AppBar(
        title: const Text('Expense Tracker'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      
      // Main content area
      body: expenses.isEmpty
          ? Center(
              // Show message when no expenses exist
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.receipt_long, size: 80, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(
                    'No expenses yet',
                    style: TextStyle(fontSize: 20, color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tap the + button to add your first expense',
                    style: TextStyle(color: Colors.grey[500]),
                  ),
                ],
              ),
            )
          : SingleChildScrollView(
              child: Column(
                children: [
                  // Total spending card
                  Card(
                    margin: const EdgeInsets.all(16),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          const Text(
                            'Total Spending',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '\$${totalSpending.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Category totals section
                  if (categoryTotals.isNotEmpty)
                    Card(
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Spending by Category',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 12),
                            // Display each category's total
                            ...categoryTotals.entries.map((entry) {
                              return Padding(
                                padding: const EdgeInsets.symmetric(vertical: 4),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(entry.key, style: const TextStyle(fontSize: 16)),
                                    Text(
                                      '\$${entry.value.toStringAsFixed(2)}',
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ),

                  // Pie chart section
                  if (categoryTotals.isNotEmpty)
                    Card(
                      margin: const EdgeInsets.all(16),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            const Text(
                              'Spending Chart',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 16),
                            SizedBox(
                              height: 200,
                              child: PieChart(
                                PieChartData(
                                  // Convert category totals to pie chart sections
                                  sections: _createPieChartSections(categoryTotals),
                                  centerSpaceRadius: 40,
                                  sectionsSpace: 2,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                  // Expenses list section
                  Card(
                    margin: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.all(16),
                          child: Text(
                            'Recent Expenses',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                        ),
                        // Display each expense in a list
                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: expenses.length,
                          itemBuilder: (context, index) {
                            // Get expense in reverse order (newest first)
                            final expense = expenses[expenses.length - 1 - index];
                            return ListTile(
                              leading: CircleAvatar(
                                child: Text(expense.category[0]), // First letter of category
                              ),
                              title: Text('\$${expense.amount.toStringAsFixed(2)}'),
                              subtitle: Text(
                                '${expense.category} • ${DateFormat('MMM dd, yyyy').format(expense.date)}',
                              ),
                              // Delete button
                              trailing: IconButton(
                                icon: const Icon(Icons.delete, color: Colors.red),
                                onPressed: () => _deleteExpense(expense.id),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
      
      // Floating action button to add new expense
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddExpenseDialog,
        child: const Icon(Icons.add),
      ),
    );
  }

  // Create pie chart sections from category totals
  List<PieChartSectionData> _createPieChartSections(Map<String, double> totals) {
    // Colors for each category
    final List<Color> colors = [
      Colors.blue,
      Colors.green,
      Colors.orange,
      Colors.purple,
      Colors.red,
      Colors.teal,
    ];

    int colorIndex = 0;
    return totals.entries.map((entry) {
      final color = colors[colorIndex % colors.length];
      colorIndex++;
      
      return PieChartSectionData(
        value: entry.value,
        title: '${entry.key}\n\$${entry.value.toStringAsFixed(0)}',
        color: color,
        radius: 80,
        titleStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      );
    }).toList();
  }
}