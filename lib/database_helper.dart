import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

// DATABASE: all SQLite code lives in this file only.

// The open database. Null until initDatabase() has finished.
Database? _db;

// Opens (or creates) goals.db and creates the goals table.
Future<void> initDatabase() async {
  final path = join(await getDatabasesPath(), 'goals.db');

  _db = await openDatabase(
    path,
    version: 1,
    // onCreate runs only the first time, when the file does not exist
    onCreate: (db, version) {
      return db.execute(
        'CREATE TABLE goals('
        'id INTEGER PRIMARY KEY AUTOINCREMENT, '
        'subject TEXT, '
        'hours INTEGER, '
        'done INTEGER)', // 0 = not done, 1 = done
      );
    },
  );
}

// Saves a goal and returns its new id.
Future<int> insertGoal(Map<String, dynamic> goal) async {
  return await _db!.insert('goals', {
    'subject': goal['subject'],
    'hours': goal['hours'],
    'done': goal['done'] == true ? 1 : 0, // bool -> int
  });
}

// Returns all saved goals as a list of Maps.
Future<List<Map<String, dynamic>>> getGoals() async {
  final rows = await _db!.query('goals', orderBy: 'id ASC');
  return rows.map((row) {
    return <String, dynamic>{
      'id': row['id'],
      'subject': row['subject'],
      'hours': row['hours'],
      'done': row['done'] == 1, // int -> bool
    };
  }).toList();
}

// Changes the done value of one goal.
Future<void> updateGoal(int id, bool done) async {
  await _db!.update(
    'goals',
    {'done': done ? 1 : 0},
    where: 'id = ?',
    whereArgs: [id],
  );
}

// Removes one goal.
Future<void> deleteGoal(int id) async {
  await _db!.delete('goals', where: 'id = ?', whereArgs: [id]);
}