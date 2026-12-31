import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'insights_screen.dart';
import 'models.dart';

// Which expenses the list shows
enum ListPeriod { today, month, all }

// 20.0 -> "20", 20.5 -> "20.5"
String _plainNumber(double v) {
  return v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();
}

double _sum(Iterable<Expense> items) {
  double total = 0;
  for (final e in items) {
    total += e.amount;
  }
  return total;
}

class HomeScreen extends StatefulWidget {
  final User user;

  const HomeScreen({super.key, required this.user});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  ListPeriod _period = ListPeriod.today;
  Category? _categoryFilter; // null = all categories
  String _query = '';
  final TextEditingController _searchController = TextEditingController();

  // The latest expenses, kept so the Insights screen can use them
  List<Expense> _latest = [];

  // A live stream of the expenses (updates by itself when data changes)
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _expenseStream;

  // This user's expenses live at: users/<user id>/expenses
  CollectionReference<Map<String, dynamic>> get _collection {
    return _userDoc.collection('expenses');
  }

  DocumentReference<Map<String, dynamic>> get _userDoc {
    return FirebaseFirestore.instance.collection('users').doc(widget.user.uid);
  }

  @override
  void initState() {
    super.initState();
    _expenseStream = _collection.orderBy('date', descending: true).snapshots();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // The name to greet: the saved name, or the start of the email
  String get _userName {
    final name = widget.user.displayName;
    if (name != null && name.trim().isNotEmpty) return name.trim();
    final email = widget.user.email ?? '';
    return email.contains('@') ? email.split('@').first : 'there';
  }

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  bool get _filtersActive {
    return _categoryFilter != null || _query.trim().isNotEmpty;
  }

  String get _emptyMessage {
    if (_filtersActive) return 'No expenses match your search or filter.';
    switch (_period) {
      case ListPeriod.today:
        return 'No expenses today yet. Tap "Add expense" to start.';
      case ListPeriod.month:
        return 'No expenses this month yet.';
      case ListPeriod.all:
        return 'No expenses yet. Tap "Add expense" to start.';
    }
  }

  // Apply the period, category and search filters
  List<Expense> _applyFilters(List<Expense> all) {
    final now = DateTime.now();
    final q = _query.trim().toLowerCase();

    return all.where((e) {
      if (_period == ListPeriod.today && !isSameDay(e.date, now)) return false;
      if (_period == ListPeriod.month && !isSameMonth(e.date, now)) {
        return false;
      }
      if (_categoryFilter != null && e.category != _categoryFilter) {
        return false;
      }
      if (q.isNotEmpty && !e.title.toLowerCase().contains(q)) return false;
      return true;
    }).toList();
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  // ---------- Saving to Firestore ----------
  Future<void> _addExpense(Expense expense) async {
    try {
      await _collection.add({
        ...expense.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      _showMessage('Could not save the expense. Please try again.');
    }
  }

  Future<void> _updateExpense(Expense expense) async {
    try {
      await _collection.doc(expense.id).update(expense.toMap());
      _showMessage('Expense updated');
    } catch (_) {
      _showMessage('Could not update the expense. Please try again.');
    }
  }

  Future<void> _deleteExpense(Expense expense) async {
    try {
      await _collection.doc(expense.id).delete();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Deleted "${expense.title}"'),
          action: SnackBarAction(
            label: 'UNDO',
            onPressed: () => _addExpense(expense),
          ),
        ),
      );
    } catch (_) {
      _showMessage('Could not delete the expense. Please try again.');
    }
  }

  void _openInsights() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => InsightsScreen(expenses: _latest),
      ),
    );
  }

  // ---------- The Add / Edit pop-up ----------
  void _showExpenseDialog({Expense? existing}) {
    final isEditing = existing != null;
    final titleController = TextEditingController(text: existing?.title ?? '');
    final amountController = TextEditingController(
      text: existing == null ? '' : _plainNumber(existing.amount),
    );
    Category selectedCategory = existing?.category ?? Category.food;
    DateTime selectedDate = existing?.date ?? DateTime.now();
    String? errorMessage;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(isEditing ? 'Edit expense' : 'Add expense'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: titleController,
                      maxLength: 100,
                      decoration: const InputDecoration(
                        labelText: 'What did you spend on?',
                      ),
                    ),
                    const SizedBox(height: 4),
                    TextField(
                      controller: amountController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration:
                          const InputDecoration(labelText: 'Amount (₹)'),
                    ),
                    const SizedBox(height: 16),
                    const Text('Category'),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: Category.values.map((c) {
                        return ChoiceChip(
                          label: Text(c.label),
                          avatar: Icon(c.icon, size: 18, color: c.color),
                          selected: selectedCategory == c,
                          onSelected: (_) {
                            setDialogState(() => selectedCategory = c);
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Text('Date: ${formatDate(selectedDate)}'),
                        ),
                        TextButton(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: selectedDate,
                              firstDate: DateTime(2020),
                              lastDate: DateTime.now(),
                            );
                            if (picked != null) {
                              setDialogState(() => selectedDate = picked);
                            }
                          },
                          child: const Text('Change'),
                        ),
                      ],
                    ),
                    if (errorMessage != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          errorMessage!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () {
                    final title = titleController.text.trim();
                    final amount =
                        double.tryParse(amountController.text.trim());

                    if (title.isEmpty || amount == null || amount <= 0) {
                      setDialogState(() {
                        errorMessage = 'Enter a name and a valid amount.';
                      });
                      return;
                    }

                    Navigator.pop(dialogContext);

                    final expense = Expense(
                      id: existing?.id ?? '',
                      title: title,
                      amount: amount,
                      category: selectedCategory,
                      date: selectedDate,
                    );
                    if (isEditing) {
                      _updateExpense(expense);
                    } else {
                      _addExpense(expense);
                    }
                  },
                  child: Text(isEditing ? 'Save changes' : 'Add'),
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
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text('SpendWise', style: GoogleFonts.pacifico(fontSize: 26)),
        actions: [
          IconButton(
            tooltip: 'Charts and insights',
            icon: const Icon(Icons.pie_chart_outline),
            onPressed: _openInsights,
          ),
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout),
            onPressed: () => FirebaseAuth.instance.signOut(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showExpenseDialog(),
        icon: const Icon(Icons.add),
        label: const Text('Add expense'),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _expenseStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Could not load your expenses. '
                  'Check your internet connection and try again.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final expenses = snapshot.data!.docs.map(Expense.fromDoc).toList();
          _latest = expenses;

          final now = DateTime.now();
          final visible = _applyFilters(expenses);
          final spentToday =
              _sum(expenses.where((e) => isSameDay(e.date, now)));
          final spentMonth =
              _sum(expenses.where((e) => isSameMonth(e.date, now)));
          final spentAll = _sum(expenses);

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Greeting
                      Text(
                        '$_greeting, $_userName 👋',
                        style: GoogleFonts.poppins(
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "Here's your spending for today, ${formatDate(now)}",
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          color: Colors.black54,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Today's box
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.indigo,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          children: [
                            const Text(
                              'Spent today',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              money(spentToday),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 36,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'This month: ${money(spentMonth)}  •  '
                              'All time: ${money(spentAll)}',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Monthly budget
                      _BudgetCard(userDoc: _userDoc, spent: spentMonth),
                      const SizedBox(height: 12),

                      // Search
                      TextField(
                        controller: _searchController,
                        onChanged: (value) => setState(() => _query = value),
                        decoration: InputDecoration(
                          hintText: 'Search expenses',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: _query.isEmpty
                              ? null
                              : IconButton(
                                  icon: const Icon(Icons.clear),
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _query = '');
                                  },
                                ),
                          filled: true,
                          fillColor: Colors.white,
                          contentPadding:
                              const EdgeInsets.symmetric(vertical: 0),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Category filter chips
                      SizedBox(
                        height: 44,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: const Text('All categories'),
                                selected: _categoryFilter == null,
                                onSelected: (_) {
                                  setState(() => _categoryFilter = null);
                                },
                              ),
                            ),
                            for (final c in Category.values)
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ChoiceChip(
                                  avatar:
                                      Icon(c.icon, size: 18, color: c.color),
                                  label: Text(c.label),
                                  selected: _categoryFilter == c,
                                  onSelected: (_) {
                                    setState(() {
                                      _categoryFilter =
                                          _categoryFilter == c ? null : c;
                                    });
                                  },
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Period switch
                      const Text(
                        'Your expenses',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<ListPeriod>(
                          segments: const [
                            ButtonSegment(
                              value: ListPeriod.today,
                              label: Text('Today'),
                            ),
                            ButtonSegment(
                              value: ListPeriod.month,
                              label: Text('This month'),
                            ),
                            ButtonSegment(
                              value: ListPeriod.all,
                              label: Text('All'),
                            ),
                          ],
                          selected: {_period},
                          onSelectionChanged: (selection) {
                            setState(() => _period = selection.first);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // The list (or a message if it's empty)
              if (visible.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Center(
                      child: Text(_emptyMessage, textAlign: TextAlign.center),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final expense = visible[index];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            onTap: () => _showExpenseDialog(existing: expense),
                            leading: CircleAvatar(
                              backgroundColor:
                                  expense.category.color.withValues(alpha: 0.15),
                              child: Icon(
                                expense.category.icon,
                                color: expense.category.color,
                              ),
                            ),
                            title: Text(expense.title),
                            subtitle: Text(
                              '${expense.category.label} • '
                              '${formatDate(expense.date)}',
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  money(expense.amount),
                                  style: const TextStyle(fontSize: 16),
                                ),
                                IconButton(
                                  tooltip: 'Delete',
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: () => _deleteExpense(expense),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                      childCount: visible.length,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

// =====================================================================
// Monthly budget card (the budget is saved in the user's own document)
// =====================================================================
class _BudgetCard extends StatelessWidget {
  final DocumentReference<Map<String, dynamic>> userDoc;
  final double spent; // spent so far this month

  const _BudgetCard({required this.userDoc, required this.spent});

  Future<void> _editBudget(BuildContext context, double current) async {
    final controller = TextEditingController(
      text: current > 0 ? _plainNumber(current) : '',
    );

    final result = await showDialog<double>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Monthly budget'),
          content: TextField(
            controller: controller,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Budget for each month (₹)',
              helperText: 'Enter 0 to remove the budget',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final value = double.tryParse(controller.text.trim());
                if (value == null || value < 0) return;
                Navigator.pop(dialogContext, value);
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    if (result == null) return;

    try {
      await userDoc.set({'monthlyBudget': result}, SetOptions(merge: true));
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not save the budget. Please try again.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: userDoc.snapshots(),
      builder: (context, snapshot) {
        final data = snapshot.data?.data();
        final budget = ((data?['monthlyBudget'] ?? 0) as num).toDouble();

        // No budget yet: invite the user to set one
        if (budget <= 0) {
          return Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(Icons.savings_outlined),
              title: const Text('Set a monthly budget'),
              subtitle: const Text('Get a warning before you overspend'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _editBudget(context, 0),
            ),
          );
        }

        final ratio = spent / budget;
        final double progress = ratio > 1 ? 1.0 : ratio;
        final Color color = ratio >= 1
            ? Colors.red
            : (ratio >= 0.8 ? Colors.orange : Colors.green);
        final String message = ratio >= 1
            ? 'Over budget by ${money(spent - budget)}'
            : (ratio >= 0.8
                ? 'Careful! You have used ${(ratio * 100).toStringAsFixed(0)}% '
                    'of your budget'
                : '${money(budget - spent)} left this month');

        return Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Monthly budget',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Change budget',
                      icon: const Icon(Icons.edit_outlined, size: 20),
                      onPressed: () => _editBudget(context, budget),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 10,
                      color: color,
                      backgroundColor: color.withValues(alpha: 0.15),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text('${money(spent)} of ${money(budget)}'),
                Text(
                  message,
                  style: TextStyle(color: color, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
