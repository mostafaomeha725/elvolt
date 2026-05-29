using System;
using System.IO;
using System.Text;
using System.Text.RegularExpressions;

String path = @"lib\screens\students\students_screen.dart";
String content = File.ReadAllText(path, Encoding.UTF8);

String patternBuild = @"      body: Column\([\s\S]*?(?=      floatingActionButton: )";
String newBuild = @"      body: StreamBuilder<List<Group>>(
        stream: studentSvc.groupsStream,
        builder: (context, groupSnap) {
          final groups = groupSnap.data ?? [];
          final filteredGroups = _selectedStage == 'all'
              ? groups
              : groups.where((g) => g.stage == _selectedStage).toList();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  controller: _searchCtrl,
                  decoration: InputDecoration(
                    hintText: '??? ?? ????...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _searchQuery = '');
                            })
                        : null,
                  ),
                  onChanged: (v) => setState(() => _searchQuery = v),
                ),
              ),
              // ???? ???????
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    _GroupChip(
                      label: '????',
                      selected: _selectedStage == 'all',
                      onTap: () => setState(() {
                        _selectedStage = 'all';
                        _selectedGroupId = 'all';
                      }),
                    ),
                    ...stages.map((stage) => _GroupChip(
                          label: stage,
                          selected: _selectedStage == stage,
                          onTap: () => setState(() {
                            _selectedStage = stage;
                            _selectedGroupId = 'all';
                          }),
                        )),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              // ???? ?????????
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    _GroupChip(
                      label: '????',
                      selected: _selectedGroupId == 'all',
                      onTap: () => setState(() => _selectedGroupId = 'all'),
                    ),
                    ...filteredGroups.map((g) => _GroupChip(
                          label: g.name,
                          selected: _selectedGroupId == g.id,
                          onTap: () => setState(() {
                            _selectedGroupId = g.id;
                            _selectedStage = g.stage;
                          }),
                        )),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              // ????? ??????
              Expanded(
                child: StreamBuilder<List<Student>>(
                  stream: studentSvc.studentsStream,
                  builder: (context, snap) {
                    if (snap.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    var students = snap.data ?? [];

                    if (_selectedGroupId != 'all') {
                      students = students.where((s) => s.groupId == _selectedGroupId).toList();
                    } else if (_selectedStage != 'all') {
                      final stageGroupIds = groups
                          .where((g) => g.stage == _selectedStage)
                          .map((g) => g.id)
                          .toSet();
                      students = students
                          .where((s) => s.stage == _selectedStage || stageGroupIds.contains(s.groupId))
                          .toList();
                    }

                    if (_searchQuery.isNotEmpty) {
                      final q = _searchQuery.toLowerCase();
                      students = students
                          .where((s) =>
                              s.name.toLowerCase().contains(q) ||
                              s.phone.contains(q))
                          .toList();
                    }
                    if (students.isEmpty) {
                      return const EmptyState(
                          message: '?? ???? ????', icon: Icons.people_outline);
                    }
                    return ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: students.length,
                      itemBuilder: (ctx, i) => _StudentTile(
                        student: students[i],
                        currentUser: _currentUser,
                        onDelete: () => _deleteStudent(students[i]),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
";

content = Regex.Replace(content, patternBuild, newBuild);

String patternExport = @"  Future<void> _exportStudentBarcodesPdf\(\) async \{[\s\S]*?(?=      if \(filteredStudents\.isEmpty\))";
String newExport = @"  Future<void> _exportStudentBarcodesPdf() async {
    setState(() => _isExportingPdf = true);
    try {
      final studentSvc = StudentService();
      final groups = await studentSvc.groupsStream.first;
      var students = await studentSvc.studentsStream.first;

      if (_selectedGroupId != 'all') {
        students = students.where((s) => s.groupId == _selectedGroupId).toList();
      } else if (_selectedStage != 'all') {
        final stageGroupIds = groups
            .where((g) => g.stage == _selectedStage)
            .map((g) => g.id)
            .toSet();
        students = students
            .where((s) => s.stage == _selectedStage || stageGroupIds.contains(s.groupId))
            .toList();
      }

      final filteredStudents = _searchQuery.isNotEmpty
          ? students.where((s) {
              final q = _searchQuery.toLowerCase();
              return s.name.toLowerCase().contains(q) || s.phone.contains(q);
            }).toList()
          : students;

";

content = Regex.Replace(content, patternExport, newExport);

File.WriteAllText(path, content, new UTF8Encoding(false));
