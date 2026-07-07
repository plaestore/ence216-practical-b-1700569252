import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'student.dart';

class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  static Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDB();
    return _db!;
  }

  Future<Database> _initDB() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'student_records.db');

    return openDatabase(
      path,
      version: 2,
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
    );
  }

  // ---------------- CREATE TABLE ----------------
  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE students(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        indexNo TEXT NOT NULL UNIQUE,
        fullName TEXT NOT NULL,
        programme TEXT NOT NULL,
        level INTEGER NOT NULL,
        email TEXT
      )
    ''');
  }

  // ---------------- MIGRATION ----------------
  Future _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE students ADD COLUMN email TEXT');
    }
  }

  // ---------------- INSERT ----------------
  Future<int> insertStudent(Student s) async {
    final db = await database;
    return db.insert(
      'students',
      s.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ---------------- READ ALL ----------------
  Future<List<Student>> allStudents() async {
    final db = await database;
    final rows = await db.query('students', orderBy: 'fullName ASC');
    return rows.map((e) => Student.fromMap(e)).toList();
  }

  // ---------------- UPDATE ----------------
  Future<int> updateStudent(Student s) async {
    final db = await database;
    return db.update('students', s.toMap(), where: 'id = ?', whereArgs: [s.id]);
  }

  // ---------------- DELETE ----------------
  Future<int> deleteStudent(int id) async {
    final db = await database;
    return db.delete('students', where: 'id = ?', whereArgs: [id]);
  }

  // ---------------- SEARCH (FIXED) ----------------
  Future<List<Student>> searchStudents(String term) async {
    final db = await database;

    final rows = await db.query(
      'students',
      where: 'fullName LIKE ?',
      whereArgs: ['%$term%'],
      orderBy: 'fullName ASC',
    );

    return rows.map((e) => Student.fromMap(e)).toList();
  }

  // ---------------- STATS (FIXED) ----------------
  Future<List<Map<String, dynamic>>> levelStats() async {
    final db = await database;

    return db.rawQuery('''
      SELECT level, COUNT(*) AS n
      FROM students
      GROUP BY level
      ORDER BY level
    ''');
  }
}
