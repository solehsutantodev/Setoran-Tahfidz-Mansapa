import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

const Color green = Color(0xFF16833B);
const Color darkGreen = Color(0xFF07552B);
const Color pale = Color(0xFFEAF5EC);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MansapaApp());
}

class MansapaApp extends StatelessWidget {
  const MansapaApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Setoran Tahfidz Mansapa',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: green),
          useMaterial3: true,
          scaffoldBackgroundColor: const Color(0xFFF7FAF7),
        ),
        home: const Shell(),
      );
}

class Student {
  final int? id;
  final String name, kelas, previous, wa, photo;

  const Student({
    this.id,
    required this.name,
    required this.kelas,
    required this.previous,
    required this.wa,
    required this.photo,
  });

  Map<String, Object?> toMap() => {
        'name': name,
        'kelas': kelas,
        'previous': previous,
        'wa': wa,
        'photo': photo,
      };

  factory Student.fromMap(Map<String, Object?> map) => Student(
        id: map['id'] as int,
        name: map['name'] as String? ?? '',
        kelas: map['kelas'] as String? ?? '',
        previous: map['previous'] as String? ?? '',
        wa: map['wa'] as String? ?? '',
        photo: map['photo'] as String? ?? '',
      );
}

class Deposit {
  final int? id;
  final int studentId;
  final String date, content, kind, photos;

  const Deposit({
    this.id,
    required this.studentId,
    required this.date,
    required this.content,
    required this.kind,
    required this.photos,
  });

  Map<String, Object?> toMap() => {
        'student_id': studentId,
        'date': date,
        'content': content,
        'kind': kind,
        'photos': photos,
      };

  factory Deposit.fromMap(Map<String, Object?> map) => Deposit(
        id: map['id'] as int,
        studentId: map['student_id'] as int,
        date: map['date'] as String? ?? '',
        content: map['content'] as String? ?? '',
        kind: map['kind'] as String? ?? '',
        photos: map['photos'] as String? ?? '[]',
      );
}

class LocalDb {
  static Database? _database;

  static Future<Database> get database async {
    if (_database != null) return _database!;
    final dbPath = p.join(await getDatabasesPath(), 'mansapa_tahfidz.db');
    _database = await openDatabase(
      dbPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE students(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            kelas TEXT NOT NULL,
            previous TEXT,
            wa TEXT,
            photo TEXT
          )
        ''');
        await db.execute('''
          CREATE TABLE deposits(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            student_id INTEGER NOT NULL,
            date TEXT NOT NULL,
            content TEXT NOT NULL,
            kind TEXT NOT NULL,
            photos TEXT
          )
        ''');
      },
    );
    return _database!;
  }

  static Future<List<Student>> getStudents() async {
    final rows = await (await database).query(
      'students',
      orderBy: 'kelas ASC, name ASC',
    );
    return rows.map(Student.fromMap).toList();
  }

  static Future<void> saveStudent(Student student) async {
    final db = await database;
    if (student.id == null) {
      await db.insert('students', student.toMap());
    } else {
      await db.update(
        'students',
        student.toMap(),
        where: 'id = ?',
        whereArgs: [student.id],
      );
    }
  }

  static Future<List<Deposit>> getDeposits({
    int? studentId,
    String? from,
    String? to,
  }) async {
    final conditions = <String>[];
    final args = <Object>[];
    if (studentId != null) {
      conditions.add('student_id = ?');
      args.add(studentId);
    }
    if (from != null) {
      conditions.add('date >= ?');
      args.add(from);
    }
    if (to != null) {
      conditions.add('date <= ?');
      args.add(to);
    }
    final rows = await (await database).query(
      'deposits',
      where: conditions.isEmpty ? null : conditions.join(' AND '),
      whereArgs: conditions.isEmpty ? null : args,
      orderBy: 'date DESC, id DESC',
    );
    return rows.map(Deposit.fromMap).toList();
  }

  static Future<void> saveDeposit(Deposit deposit) async {
    final db = await database;
    if (deposit.id == null) {
      await db.insert('deposits', deposit.toMap());
    } else {
      await db.update(
        'deposits',
        deposit.toMap(),
        where: 'id = ?',
        whereArgs: [deposit.id],
      );
    }
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int tab = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      const StudentsPage(),
      const DepositsPage(),
      const ReportsPage(),
    ];
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            if (tab == 0) const SplashHeader(),
            Expanded(child: pages[tab]),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (value) => setState(() => tab = value),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            selectedIcon: Icon(Icons.groups),
            label: 'Daftar Siswa',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book),
            label: 'Setoran',
          ),
          NavigationDestination(
            icon: Icon(Icons.picture_as_pdf_outlined),
            selectedIcon: Icon(Icons.picture_as_pdf),
            label: 'Laporan',
          ),
        ],
      ),
    );
  }
}

class SplashHeader extends StatelessWidget {
  const SplashHeader({super.key});

  Widget _logo(String asset) => Container(
        width: 66,
        height: 66,
        padding: const EdgeInsets.all(5),
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 5)],
        ),
        child: ClipOval(
          child: Image.asset(
            asset,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) =>
                const Icon(Icons.school, color: green, size: 36),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 190,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(
              'https://file.data.kemendikdasmen.go.id/sekolahkita/10/1064/10648909-5.jpg',
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(color: darkGreen),
            ),
            Container(color: Colors.black.withOpacity(0.48)),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _logo('assets/images/logo_man1_palembang.png'),
                      const SizedBox(width: 20),
                      _logo('assets/images/logo_tahfidz_al_hasanah.png'),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'SETORAN TAHFIDZ MANSAPA',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 3),
                  const Text(
                    'MAN 1 PALEMBANG',
                    style: TextStyle(color: Colors.white, letterSpacing: 2),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}

class StudentsPage extends StatefulWidget {
  const StudentsPage({super.key});

  @override
  State<StudentsPage> createState() => _StudentsPageState();
}

class _StudentsPageState extends State<StudentsPage> {
  List<Student> students = [];
  String search = '';

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final result = await LocalDb.getStudents();
    if (mounted) setState(() => students = result);
  }

  Future<void> editStudent([Student? student]) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => StudentForm(student: student)),
    );
    await load();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = students
        .where((s) =>
            '${s.name} ${s.kelas}'.toLowerCase().contains(search.toLowerCase()))
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Siswa'),
        backgroundColor: green,
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: green,
        foregroundColor: Colors.white,
        onPressed: () => editStudent(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Siswa'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              onChanged: (value) => setState(() => search = value),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Cari nama atau kelas',
                border: OutlineInputBorder(),
              ),
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? const Center(
                    child: Text('Belum ada data siswa. Tekan + untuk menambahkan.'),
                  )
                : ListView.builder(
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final student = filtered[index];
                      final hasPhoto = student.photo.isNotEmpty &&
                          File(student.photo).existsSync();
                      return Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: pale,
                            backgroundImage:
                                hasPhoto ? FileImage(File(student.photo)) : null,
                            child: hasPhoto ? null : Text('${index + 1}'),
                          ),
                          title: Text(
                            student.name,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            'Kelas ${student.kelas}\n'
                            'Hafalan sebelumnya: ${student.previous.isEmpty ? '-' : student.previous}\n'
                            'WhatsApp: ${student.wa.isEmpty ? '-' : student.wa}',
                          ),
                          isThreeLine: true,
                          trailing: IconButton(
                            icon: const Icon(Icons.edit, color: green),
                            onPressed: () => editStudent(student),
                          ),
                          onTap: () => editStudent(student),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class StudentForm extends StatefulWidget {
  final Student? student;
  const StudentForm({super.key, this.student});

  @override
  State<StudentForm> createState() => _StudentFormState();
}

class _StudentFormState extends State<StudentForm> {
  final formKey = GlobalKey<FormState>();
  late final TextEditingController nameController;
  late final TextEditingController classController;
  late final TextEditingController previousController;
  late final TextEditingController waController;
  String photo = '';

  @override
  void initState() {
    super.initState();
    final student = widget.student;
    nameController = TextEditingController(text: student?.name ?? '');
    classController = TextEditingController(text: student?.kelas ?? '');
    previousController = TextEditingController(text: student?.previous ?? '');
    waController = TextEditingController(text: student?.wa ?? '');
    photo = student?.photo ?? '';
  }

  @override
  void dispose() {
    nameController.dispose();
    classController.dispose();
    previousController.dispose();
    waController.dispose();
    super.dispose();
  }

  Future<void> pickPhoto() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );
    if (picked == null) return;
    final directory = await getApplicationDocumentsDirectory();
    final target = File(p.join(
      directory.path,
      'siswa_${DateTime.now().microsecondsSinceEpoch}${p.extension(picked.path)}',
    ));
    await File(picked.path).copy(target.path);
    if (mounted) setState(() => photo = target.path);
  }

  Widget _input(
    TextEditingController controller,
    String label, {
    int lines = 1,
    bool required = true,
    TextInputType? keyboard,
  }) =>
      TextFormField(
        controller: controller,
        maxLines: lines,
        keyboardType: keyboard,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        validator: (value) => required &&
                (value == null || value.trim().isEmpty)
            ? 'Wajib diisi'
            : null,
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(widget.student == null ? 'Tambah Siswa' : 'Edit Siswa'),
          backgroundColor: green,
          foregroundColor: Colors.white,
        ),
        body: Form(
          key: formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Center(
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 44,
                      backgroundImage:
                          photo.isNotEmpty && File(photo).existsSync()
                              ? FileImage(File(photo))
                              : null,
                      child: photo.isEmpty
                          ? const Icon(Icons.person, size: 42)
                          : null,
                    ),
                    TextButton.icon(
                      onPressed: pickPhoto,
                      icon: const Icon(Icons.photo),
                      label: const Text('Pilih Foto Siswa'),
                    ),
                  ],
                ),
              ),
              _input(nameController, 'Nama lengkap'),
              const SizedBox(height: 12),
              _input(classController, 'Kelas'),
              const SizedBox(height: 12),
              _input(
                previousController,
                'Data hafalan sebelumnya',
                lines: 3,
                required: false,
              ),
              const SizedBox(height: 12),
              _input(
                waController,
                'Nomor WhatsApp',
                required: false,
                keyboard: TextInputType.phone,
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: () async {
                  if (!formKey.currentState!.validate()) return;
                  await LocalDb.saveStudent(
                    Student(
                      id: widget.student?.id,
                      name: nameController.text.trim(),
                      kelas: classController.text.trim(),
                      previous: previousController.text.trim(),
                      wa: waController.text.trim(),
                      photo: photo,
                    ),
                  );
                  if (mounted) Navigator.pop(context);
                },
                icon: const Icon(Icons.save),
                label: const Text('Simpan Data'),
              ),
            ],
          ),
        ),
      );
}

class DepositsPage extends StatefulWidget {
  const DepositsPage({super.key});

  @override
  State<DepositsPage> createState() => _DepositsPageState();
}

class _DepositsPageState extends State<DepositsPage> {
  List<Student> students = [];
  List<Deposit> deposits = [];
  int? selectedStudentId;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final studentList = await LocalDb.getStudents();
    final depositList =
        await LocalDb.getDeposits(studentId: selectedStudentId);
    if (!mounted) return;
    setState(() {
      students = studentList;
      if (selectedStudentId != null &&
          !studentList.any((s) => s.id == selectedStudentId)) {
        selectedStudentId = null;
      }
      deposits = depositList;
    });
  }

  Future<void> editDeposit([Deposit? deposit]) async {
    if (students.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tambahkan data siswa terlebih dahulu.')),
      );
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DepositForm(
          students: students,
          initialStudentId: selectedStudentId,
          deposit: deposit,
        ),
      ),
    );
    await load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Setoran Hafalan / Murajaah'),
          backgroundColor: green,
          foregroundColor: Colors.white,
        ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: green,
          foregroundColor: Colors.white,
          onPressed: () => editDeposit(),
          icon: const Icon(Icons.add),
          label: const Text('Tambah Setoran'),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: DropdownButtonFormField<int?>(
                value: selectedStudentId,
                decoration: const InputDecoration(
                  labelText: 'Filter siswa',
                  border: OutlineInputBorder(),
                ),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('Semua siswa'),
                  ),
                  ...students.map(
                    (student) => DropdownMenuItem<int?>(
                      value: student.id,
                      child: Text('${student.name} • ${student.kelas}'),
                    ),
                  ),
                ],
                onChanged: (value) {
                  setState(() => selectedStudentId = value);
                  load();
                },
              ),
            ),
            Expanded(
              child: deposits.isEmpty
                  ? const Center(child: Text('Belum ada catatan setoran.'))
                  : ListView.builder(
                      itemCount: deposits.length,
                      itemBuilder: (context, index) {
                        final deposit = deposits[index];
                        final student = students
                            .where((s) => s.id == deposit.studentId)
                            .firstOrNull;
                        final photoList =
                            (jsonDecode(deposit.photos) as List).cast<String>();
                        return Card(
                          margin: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          child: ListTile(
                            leading: const CircleAvatar(
                              backgroundColor: pale,
                              child: Icon(Icons.menu_book, color: darkGreen),
                            ),
                            title: Text(
                              student?.name ?? 'Siswa tidak ditemukan',
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: Text(
                              '${deposit.date} • ${deposit.kind}\n'
                              '${deposit.content}\n'
                              '${photoList.length} foto dokumentasi',
                            ),
                            isThreeLine: true,
                            trailing: IconButton(
                              icon: const Icon(Icons.edit, color: green),
                              onPressed: () => editDeposit(deposit),
                            ),
                            onTap: () => editDeposit(deposit),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      );
}

class DepositForm extends StatefulWidget {
  final List<Student> students;
  final int? initialStudentId;
  final Deposit? deposit;

  const DepositForm({
    super.key,
    required this.students,
    this.initialStudentId,
    this.deposit,
  });

  @override
  State<DepositForm> createState() => _DepositFormState();
}

class _DepositFormState extends State<DepositForm> {
  final formKey = GlobalKey<FormState>();
  int? studentId;
  late final TextEditingController contentController;
  late DateTime date;
  String kind = 'Setoran Hafalan';
  List<String> photos = [];

  Student? get selectedStudent =>
      widget.students.where((s) => s.id == studentId).firstOrNull;

  @override
  void initState() {
    super.initState();
    final deposit = widget.deposit;
    studentId = deposit?.studentId ??
        widget.initialStudentId ??
        widget.students.first.id;
    contentController = TextEditingController(text: deposit?.content ?? '');
    date = deposit == null ? DateTime.now() : DateTime.parse(deposit.date);
    kind = deposit?.kind ?? 'Setoran Hafalan';
    if (deposit != null) {
      photos = (jsonDecode(deposit.photos) as List).cast<String>();
    }
  }

  @override
  void dispose() {
    contentController.dispose();
    super.dispose();
  }

  Future<void> addPhotos(ImageSource source) async {
    final picker = ImagePicker();
    List<XFile> picked = [];
    if (source == ImageSource.camera) {
      final one = await picker.pickImage(
        source: source,
        imageQuality: 82,
      );
      if (one != null) picked = [one];
    } else {
      picked = await picker.pickMultiImage(imageQuality: 82);
    }
    if (picked.isEmpty) return;

    final directory = await getApplicationDocumentsDirectory();
    for (final image in picked) {
      final target = File(p.join(
        directory.path,
        'setoran_${DateTime.now().microsecondsSinceEpoch}_${p.basename(image.path)}',
      ));
      await File(image.path).copy(target.path);
      photos.add(target.path);
    }
    if (mounted) setState(() {});
  }

  String formatDate(DateTime value) =>
      '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final student = selectedStudent;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.deposit == null ? 'Form Setoran' : 'Edit Setoran'),
        backgroundColor: green,
        foregroundColor: Colors.white,
      ),
      body: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButtonFormField<int>(
              value: studentId,
              decoration: const InputDecoration(
                labelText: 'Nama siswa',
                border: OutlineInputBorder(),
              ),
              items: widget.students
                  .map((s) => DropdownMenuItem<int>(
                        value: s.id,
                        child: Text(s.name),
                      ))
                  .toList(),
              onChanged: (value) => setState(() => studentId = value),
            ),
            const SizedBox(height: 12),
            if (student != null)
              Card(
                color: pale,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 34,
                        backgroundImage: student.photo.isNotEmpty &&
                                File(student.photo).existsSync()
                            ? FileImage(File(student.photo))
                            : null,
                        child: student.photo.isEmpty
                            ? const Icon(Icons.person, size: 32)
                            : null,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              student.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            Text('Kelas ${student.kelas}'),
                            Text(
                              'Hafalan sebelumnya: ${student.previous.isEmpty ? '-' : student.previous}',
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('Tanggal: ${formatDate(date)}'),
              trailing: const Icon(Icons.calendar_month),
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: date,
                  firstDate: DateTime(2010),
                  lastDate: DateTime(2100),
                );
                if (picked != null) setState(() => date = picked);
              },
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: kind,
              decoration: const InputDecoration(
                labelText: 'Jenis',
                border: OutlineInputBorder(),
              ),
              items: const ['Setoran Hafalan', 'Murajaah']
                  .map((value) => DropdownMenuItem(
                        value: value,
                        child: Text(value),
                      ))
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => kind = value);
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: contentController,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText:
                    'Setoran hafalan / murajaah (surah, ayat, juz, catatan)',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Isi catatan setoran'
                  : null,
            ),
            const SizedBox(height: 16),
            Text(
              'Foto dokumentasi',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Wrap(
              spacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => addPhotos(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt),
                  label: const Text('Buka Kamera'),
                ),
                OutlinedButton.icon(
                  onPressed: () => addPhotos(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library),
                  label: const Text('Galeri'),
                ),
              ],
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: photos.asMap().entries.map((entry) {
                return Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.file(
                        File(entry.value),
                        width: 90,
                        height: 90,
                        fit: BoxFit.cover,
                      ),
                    ),
                    Positioned(
                      right: 0,
                      top: 0,
                      child: IconButton(
                        onPressed: () =>
                            setState(() => photos.removeAt(entry.key)),
                        icon: const Icon(Icons.cancel, color: Colors.red),
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () async {
                if (!formKey.currentState!.validate() || studentId == null) {
                  return;
                }
                await LocalDb.saveDeposit(
                  Deposit(
                    id: widget.deposit?.id,
                    studentId: studentId!,
                    date: formatDate(date),
                    content: contentController.text.trim(),
                    kind: kind,
                    photos: jsonEncode(photos),
                  ),
                );
                if (mounted) Navigator.pop(context);
              },
              icon: const Icon(Icons.save),
              label: const Text('Simpan Setoran'),
            ),
          ],
        ),
      ),
    );
  }
}

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  int year = DateTime.now().year;
  int month = DateTime.now().month;
  int semester = DateTime.now().month <= 6 ? 1 : 2;
  String mode = 'Bulan';
  List<Student> students = [];
  int? studentId;

  @override
  void initState() {
    super.initState();
    loadStudents();
  }

  Future<void> loadStudents() async {
    final result = await LocalDb.getStudents();
    if (mounted) setState(() => students = result);
  }

  (String, String) dateRange() {
    if (mode == 'Bulan') {
      final lastDay = DateTime(year, month + 1, 0).day;
      return (
        '$year-${month.toString().padLeft(2, '0')}-01',
        '$year-${month.toString().padLeft(2, '0')}-${lastDay.toString().padLeft(2, '0')}',
      );
    }
    final startMonth = semester == 1 ? 1 : 7;
    final endMonth = startMonth + 5;
    final lastDay = DateTime(year, endMonth + 1, 0).day;
    return (
      '$year-${startMonth.toString().padLeft(2, '0')}-01',
      '$year-${endMonth.toString().padLeft(2, '0')}-${lastDay.toString().padLeft(2, '0')}',
    );
  }

  Future<void> makePdf() async {
    final range = dateRange();
    final entries = await LocalDb.getDeposits(
      studentId: studentId,
      from: range.$1,
      to: range.$2,
    );
    final document = pw.Document();
    final studentMap = {
      for (final student in students)
        if (student.id != null) student.id!: student,
    };
    final groups = <int, List<Deposit>>{};
    for (final entry in entries) {
      groups.putIfAbsent(entry.studentId, () => []).add(entry);
    }

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
          pw.Center(
            child: pw.Text(
              'LAPORAN SETORAN TAHFIDZ MANSAPA',
              style: pw.TextStyle(
                fontSize: 16,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
          pw.Center(child: pw.Text('MAN 1 PALEMBANG')),
          pw.SizedBox(height: 6),
          pw.Center(
            child: pw.Text(
              mode == 'Bulan'
                  ? 'Periode: $month/$year'
                  : 'Semester $semester Tahun $year',
            ),
          ),
          pw.SizedBox(height: 18),
          if (entries.isEmpty)
            pw.Text('Tidak ada data pada periode ini.')
          else
            ...groups.entries.expand((group) {
              final student = studentMap[group.key];
              return [
                pw.Text(
                  '${student?.name ?? 'Siswa'} • ${student?.kelas ?? ''}',
                  style: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                pw.SizedBox(height: 5),
                pw.Table(
                  border: pw.TableBorder.all(
                    color: PdfColor(0.47, 0.47, 0.47),
                  ),
                  columnWidths: {
                    0: const pw.FixedColumnWidth(62),
                    1: const pw.FixedColumnWidth(68),
                    2: const pw.FlexColumnWidth(3),
                    3: const pw.FixedColumnWidth(58),
                  },
                  children: [
                    pw.TableRow(
                      decoration: pw.BoxDecoration(
                        color: PdfColor(0.91, 0.96, 0.92),
                      ),
                      children: [
                        'Tanggal',
                        'Jenis',
                        'Setoran / Murajaah',
                        'Foto',
                      ]
                          .map(
                            (text) => pw.Padding(
                              padding: const pw.EdgeInsets.all(5),
                              child: pw.Text(
                                text,
                                style: pw.TextStyle(
                                  fontWeight: pw.FontWeight.bold,
                                  fontSize: 9,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                    ...group.value.map(
                      (entry) => pw.TableRow(
                        children: [
                          entry.date,
                          entry.kind,
                          entry.content,
                          '${(jsonDecode(entry.photos) as List).length} foto',
                        ]
                            .map(
                              (text) => pw.Padding(
                                padding: const pw.EdgeInsets.all(5),
                                child: pw.Text(
                                  text,
                                  style: const pw.TextStyle(fontSize: 9),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 14),
              ];
            }),
        ],
      ),
    );

    await Printing.layoutPdf(
      onLayout: (_) => document.save(),
      name: 'Laporan_Setoran_Mansapa_A4.pdf',
    );
  }

  Future<void> exportWord() async {
    final range = dateRange();
    final entries = await LocalDb.getDeposits(
      studentId: studentId,
      from: range.$1,
      to: range.$2,
    );

    String escapeHtml(String value) => value
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;');

    final studentMap = {
      for (final student in students)
        if (student.id != null) student.id!: student,
    };

    final buffer = StringBuffer('''
<!DOCTYPE html>
<html><head><meta charset="utf-8">
<style>
body{font-family:Arial}
h2{text-align:center;color:#07552b}
table{border-collapse:collapse;width:100%;margin:12px 0}
td,th{border:1px solid #777;padding:7px;text-align:left}
th{background:#eaf5ec}
</style></head><body>
<h2>LAPORAN SETORAN TAHFIDZ MANSAPA</h2>
<p>Periode: ${escapeHtml(mode == 'Bulan' ? 'Bulan $month/$year' : 'Semester $semester/$year')}</p>
<table><tr><th>Nama</th><th>Kelas</th><th>Tanggal</th><th>Jenis</th><th>Setoran / Murajaah</th></tr>
''');

    for (final entry in entries) {
      final student = studentMap[entry.studentId];
      buffer.write(
        '<tr><td>${escapeHtml(student?.name ?? '-')}</td>'
        '<td>${escapeHtml(student?.kelas ?? '-')}</td>'
        '<td>${escapeHtml(entry.date)}</td>'
        '<td>${escapeHtml(entry.kind)}</td>'
        '<td>${escapeHtml(entry.content)}</td></tr>',
      );
    }
    buffer.write('</table></body></html>');

    final directory = await getTemporaryDirectory();
    final file = File(p.join(directory.path, 'Laporan_Setoran_Mansapa.doc'));
    await file.writeAsString(buffer.toString(), flush: true);
    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'application/msword')],
      text: 'Laporan Setoran Tahfidz Mansapa',
    );
  }

  Future<void> shareSummary() async {
    final entries = await LocalDb.getDeposits();
    final buffer = StringBuffer('LAPORAN SETORAN TAHFIDZ MANSAPA\n');
    for (final entry in entries) {
      final student =
          students.where((s) => s.id == entry.studentId).firstOrNull;
      buffer.writeln(
        '${student?.name ?? '-'} | ${entry.date} | ${entry.kind} | ${entry.content}',
      );
    }
    final directory = await getTemporaryDirectory();
    final file = File(p.join(directory.path, 'laporan_setoran_mansapa.txt'));
    await file.writeAsString(buffer.toString());
    await Share.shareXFiles(
      [XFile(file.path)],
      text: 'Data setoran tahfidz',
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Cetak Laporan'),
          backgroundColor: green,
          foregroundColor: Colors.white,
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              color: pale,
              child: const Padding(
                padding: EdgeInsets.all(14),
                child: Text(
                  'Cetak laporan setoran dalam format PDF A4 atau ekspor ke Word. Pilih periode dan siswa (opsional).',
                ),
              ),
            ),
            DropdownButtonFormField<String>(
              value: mode,
              decoration: const InputDecoration(
                labelText: 'Periode laporan',
                border: OutlineInputBorder(),
              ),
              items: const ['Bulan', 'Semester']
                  .map((value) => DropdownMenuItem(
                        value: value,
                        child: Text(value),
                      ))
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => mode = value);
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              value: year,
              decoration: const InputDecoration(
                labelText: 'Tahun',
                border: OutlineInputBorder(),
              ),
              items: List.generate(8, (index) => DateTime.now().year - 4 + index)
                  .map((value) => DropdownMenuItem(
                        value: value,
                        child: Text('$value'),
                      ))
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => year = value);
              },
            ),
            if (mode == 'Bulan') ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                value: month,
                decoration: const InputDecoration(
                  labelText: 'Bulan',
                  border: OutlineInputBorder(),
                ),
                items: List.generate(12, (index) => index + 1)
                    .map((value) => DropdownMenuItem(
                          value: value,
                          child: Text([
                            'Januari',
                            'Februari',
                            'Maret',
                            'April',
                            'Mei',
                            'Juni',
                            'Juli',
                            'Agustus',
                            'September',
                            'Oktober',
                            'November',
                            'Desember',
                          ][value - 1]),
                        ))
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => month = value);
                },
              ),
            ] else ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                value: semester,
                decoration: const InputDecoration(
                  labelText: 'Semester',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(
                    value: 1,
                    child: Text('Semester 1 • Januari–Juni'),
                  ),
                  DropdownMenuItem(
                    value: 2,
                    child: Text('Semester 2 • Juli–Desember'),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => semester = value);
                },
              ),
            ],
            const SizedBox(height: 12),
            DropdownButtonFormField<int?>(
              value: studentId,
              decoration: const InputDecoration(
                labelText: 'Siswa (opsional)',
                border: OutlineInputBorder(),
              ),
              items: [
                const DropdownMenuItem<int?>(
                  value: null,
                  child: Text('Semua siswa'),
                ),
                ...students.map(
                  (student) => DropdownMenuItem<int?>(
                    value: student.id,
                    child: Text(student.name),
                  ),
                ),
              ],
              onChanged: (value) => setState(() => studentId = value),
            ),
            const SizedBox(height: 22),
            FilledButton.icon(
              onPressed: makePdf,
              icon: const Icon(Icons.picture_as_pdf),
              label: const Text('Buat / Cetak PDF A4'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: exportWord,
              icon: const Icon(Icons.description),
              label: const Text('Ekspor Word (.doc)'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: shareSummary,
              icon: const Icon(Icons.share),
              label: const Text('Bagikan ringkasan data'),
            ),
          ],
        ),
      );
}

extension FirstOrNullExtension<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
