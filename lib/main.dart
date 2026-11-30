import 'package:material_ui/material_ui.dart';
import 'database_helper.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initDatabase();

  runApp(const MyApp());

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'My Study Planner',
      home: HomeScreen(),
    );
  }
}

// STATIC: ONE reusable card, used three times in the summary row
class SummaryCard extends StatelessWidget {
  final String title;
  final String value;

  const SummaryCard({super.key, required this.title, required this.value});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            Text(title, style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

// ================= SECOND SCREEN: add-goal form =================
class AddGoalScreen extends StatefulWidget {
  const AddGoalScreen({super.key});

  @override
  State<AddGoalScreen> createState() => _AddGoalScreenState();
}

class _AddGoalScreenState extends State<AddGoalScreen> {
  // Controllers read what the user typed
  final TextEditingController subjectController = TextEditingController();
  final TextEditingController hoursController = TextEditingController();

  // null = no error; otherwise the message shown in red
  String? errorMessage;

  // LOGIC: validate, then send the new goal back to the first screen
  void save() {
    final subject = subjectController.text.trim();
    // tryParse gives null if the text is not a whole number
    final hours = int.tryParse(hoursController.text.trim());

    // Rule 1: subject must not be empty
    if (subject.isEmpty) {
      setState(() => errorMessage = 'Please enter a subject.');
      return;
    }

    // Rule 2: hours must be a number greater than 0
    if (hours == null || hours <= 0) {
      setState(() => errorMessage = 'Hours must be a number greater than 0.');
      return;
    }

    // Valid: close this screen and hand the new goal back
    Navigator.pop(context, <String, dynamic>{
      'subject': subject,
      'hours': hours,
      'done': false,
    });
  }

  // Free the controllers when the screen closes
  @override
  void dispose() {
    subjectController.dispose();
    hoursController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add Goal')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: subjectController,
              decoration: const InputDecoration(labelText: 'Subject'),
            ),
            TextField(
              controller: hoursController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Hours'),
            ),
            // Show the error only when there is one
            if (errorMessage != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  errorMessage!,
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: save, child: const Text('Save')),
          ],
        ),
      ),
    );
  }
}

// ================= FIRST SCREEN =================
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // ===================== LOGIC =====================
 final List<Map<String, dynamic>> goals = [];

@override
void initState() {
  super.initState();
  loadGoals(); // initState can't be async, so call an async function
}

Future<void> loadGoals() async {
  final saved = await getGoals();
  setState(() {
    goals.clear();
    goals.addAll(saved);
  });
}

  int get totalHours {
    return goals.fold<int>(0, (sum, goal) => sum + (goal['hours'] as int));
  }

  int get completedCount {
    return goals.where((goal) => goal['done'] == true).length;
  }

  int get remainingCount {
    return goals.length - completedCount;
  }

  // LOGIC: open the form and WAIT for its result
  Future<void> openAddScreen() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const AddGoalScreen()),
    );

    if (result != null) {
  final id = await insertGoal(result);
  result['id'] = id;
  setState(() {
    goals.add(result);
  });
}
  }

  Future<void> toggleGoal(int index) async {
  final newDone = !goals[index]['done'];
  await updateGoal(goals[index]['id'], newDone);
  setState(() {
    goals[index]['done'] = newDone;
  });
}

  Future<void> removeGoal(int index) async {
  await deleteGoal(goals[index]['id']);
  setState(() {
    goals.removeAt(index);
  });
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Study Planner')),
      body: Column(
        children: [
          // STATIC: summary row
          Row(
            children: [
              Expanded(
                child: SummaryCard(title: 'Total hours', value: '$totalHours'),
              ),
              Expanded(
                child: SummaryCard(title: 'Completed', value: '$completedCount'),
              ),
              Expanded(
                child: SummaryCard(title: 'Remaining', value: '$remainingCount'),
              ),
            ],
          ),

          Expanded(
            child: goals.isEmpty
                ? const Center(
                    child: Text('No goals yet. Tap + to add one.'),
                  )
                : ListView.builder(
                    itemCount: goals.length,
                    itemBuilder: (context, index) {
                      final goal = goals[index];
                      final bool done = goal['done'];

                      return Card(
                        child: ListTile(
                          // CONNECTION 1: UI calls LOGIC (toggle)
                          leading: Checkbox(
                            value: done,
                            onChanged: (_) => toggleGoal(index),
                          ),
                          title: Text(
                            goal['subject'],
                            style: TextStyle(
                              decoration: done
                                  ? TextDecoration.lineThrough
                                  : TextDecoration.none,
                            ),
                          ),
                          subtitle: Text('${goal['hours']} hours'),
                          // CONNECTION 2: UI calls LOGIC (delete)
                          trailing: IconButton(
                            icon: const Icon(Icons.delete),
                            onPressed: () => removeGoal(index),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),

      // CONNECTION 3: the + button now opens the second screen
      floatingActionButton: FloatingActionButton(
        onPressed: openAddScreen,
        child: const Icon(Icons.add),
      ),
    );
  }
}
