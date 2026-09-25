// 日语单词 / 语法记忆检测 App
// 三类数据（单词、语法、测试记录）分别独立存储，
// 增删单词或语法不会影响历史测试记录。

import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const JpQuizApp());

class JpQuizApp extends StatelessWidget {
  const JpQuizApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '日语记忆检测',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFFE91E63),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}

// ============== 数据模型 ==============

class WordItem {
  final String id;
  final String word; // 日语单词/汉字
  final String kana; // 假名读音（可空）
  final String meaning; // 中文释义

  const WordItem({
    required this.id,
    required this.word,
    this.kana = '',
    required this.meaning,
  });

  Map<String, dynamic> toJson() => {'id': id, 'word': word, 'kana': kana, 'meaning': meaning};

  factory WordItem.fromJson(Map<String, dynamic> j) => WordItem(
        id: j['id'] as String,
        word: j['word'] as String,
        kana: (j['kana'] as String?) ?? '',
        meaning: j['meaning'] as String,
      );
}

class GrammarItem {
  final String id;
  final String pattern; // 语法句型，如「〜にとって」
  final String meaning; // 中文释义
  final String example; // 例句（可空）

  const GrammarItem({
    required this.id,
    required this.pattern,
    required this.meaning,
    this.example = '',
  });

  Map<String, dynamic> toJson() => {'id': id, 'pattern': pattern, 'meaning': meaning, 'example': example};

  factory GrammarItem.fromJson(Map<String, dynamic> j) => GrammarItem(
        id: j['id'] as String,
        pattern: j['pattern'] as String,
        meaning: j['meaning'] as String,
        example: (j['example'] as String?) ?? '',
      );
}

class WrongItem {
  final String question; // 题面
  final String answer; // 正确答案
  final String? your; // 你的错误选择
  const WrongItem({required this.question, required this.answer, this.your});

  Map<String, dynamic> toJson() => {'question': question, 'answer': answer, 'your': your};
  factory WrongItem.fromJson(Map<String, dynamic> j) => WrongItem(
        question: j['question'] as String,
        answer: j['answer'] as String,
        your: j['your'] as String?,
      );
}

class TestRecord {
  final String id;
  final DateTime time;
  final String mode; // 'word' | 'grammar'
  final int total;
  final int correct;
  final List<WrongItem> wrongs;

  const TestRecord({
    required this.id,
    required this.time,
    required this.mode,
    required this.total,
    required this.correct,
    required this.wrongs,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'time': time.toIso8601String(),
        'mode': mode,
        'total': total,
        'correct': correct,
        'wrongs': wrongs.map((e) => e.toJson()).toList(),
      };

  factory TestRecord.fromJson(Map<String, dynamic> j) => TestRecord(
        id: j['id'] as String,
        time: DateTime.parse(j['time'] as String),
        mode: j['mode'] as String,
        total: j['total'] as int,
        correct: j['correct'] as int,
        wrongs: (j['wrongs'] as List).map((e) => WrongItem.fromJson(e as Map<String, dynamic>)).toList(),
      );
}

// ============== 存储：三类数据独立 key，互不影响 ==============

class Storage {
  static const _kWords = 'jp_words';
  static const _kGrammar = 'jp_grammar';
  static const _kRecords = 'jp_records';

  static List<WordItem> defaultWords() => const [
        WordItem(id: 'w1', word: '勉強', kana: 'べんきょう', meaning: '学习'),
        WordItem(id: 'w2', word: '会社', kana: 'かいしゃ', meaning: '公司'),
        WordItem(id: 'w3', word: '天気', kana: 'てんき', meaning: '天气'),
        WordItem(id: 'w4', word: '電車', kana: 'でんしゃ', meaning: '电车'),
        WordItem(id: 'w5', word: '友達', kana: 'ともだち', meaning: '朋友'),
        WordItem(id: 'w6', word: '仕事', kana: 'しごと', meaning: '工作'),
      ];

  static List<GrammarItem> defaultGrammar() => const [
        GrammarItem(id: 'g1', pattern: '〜にとって', meaning: '对……来说', example: '私にとって、家族が一番大切だ。'),
        GrammarItem(id: 'g2', pattern: '〜によって', meaning: '根据……；由……', example: '人によって意見が違う。'),
        GrammarItem(id: 'g3', pattern: '〜ようにする', meaning: '努力做到……、设法', example: '毎日運動するようにしている。'),
        GrammarItem(id: 'g4', pattern: '〜ことがある', meaning: '有时会……', example: '夜眠れないことがある。'),
        GrammarItem(id: 'g5', pattern: '〜ほうがいい', meaning: '……比较好', example: '早く寝たほうがいい。'),
      ];

  static Future<SharedPreferences> _sp() => SharedPreferences.getInstance();

  static Future<List<WordItem>> loadWords() async {
    final sp = await _sp();
    final raw = sp.getString(_kWords);
    if (raw == null) {
      await sp.setString(_kWords, jsonEncode(defaultWords().map((e) => e.toJson()).toList()));
      return defaultWords();
    }
    final list = jsonDecode(raw) as List;
    return list.map((e) => WordItem.fromJson(e as Map<String, dynamic>)).toList();
  }

  static Future<void> saveWords(List<WordItem> items) async {
    final sp = await _sp();
    await sp.setString(_kWords, jsonEncode(items.map((e) => e.toJson()).toList()));
  }

  static Future<List<GrammarItem>> loadGrammar() async {
    final sp = await _sp();
    final raw = sp.getString(_kGrammar);
    if (raw == null) {
      await sp.setString(_kGrammar, jsonEncode(defaultGrammar().map((e) => e.toJson()).toList()));
      return defaultGrammar();
    }
    final list = jsonDecode(raw) as List;
    return list.map((e) => GrammarItem.fromJson(e as Map<String, dynamic>)).toList();
  }

  static Future<void> saveGrammar(List<GrammarItem> items) async {
    final sp = await _sp();
    await sp.setString(_kGrammar, jsonEncode(items.map((e) => e.toJson()).toList()));
  }

  // 记录独立存储：增删单词/语法不会触碰这个 key
  static Future<List<TestRecord>> loadRecords() async {
    final sp = await _sp();
    final raw = sp.getString(_kRecords);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List;
    return list.map((e) => TestRecord.fromJson(e as Map<String, dynamic>)).toList();
  }

  static Future<void> addRecord(TestRecord r) async {
    final list = await loadRecords();
    list.insert(0, r);
    final sp = await _sp();
    await sp.setString(_kRecords, jsonEncode(list.map((e) => e.toJson()).toList()));
  }

  static Future<void> clearRecords() async {
    final sp = await _sp();
    await sp.remove(_kRecords);
  }
}

String _newId(String prefix) => '$prefix${DateTime.now().microsecondsSinceEpoch}';

// ============== 首页 ==============

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('日语记忆检测'), centerTitle: true),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 8),
            _MenuCard(
              icon: Icons.quiz,
              title: '开始测试',
              subtitle: '单词 / 语法 · 四选一',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ModeSelectScreen()),
              ),
            ),
            const SizedBox(height: 12),
            _MenuCard(
              icon: Icons.book,
              title: '单词管理',
              subtitle: '增删改 · 不影响历史记录',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ManageWordsScreen()),
              ),
            ),
            const SizedBox(height: 12),
            _MenuCard(
              icon: Icons.menu_book,
              title: '语法管理',
              subtitle: '增删改 · 不影响历史记录',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ManageGrammarScreen()),
              ),
            ),
            const SizedBox(height: 12),
            _MenuCard(
              icon: Icons.history,
              title: '测试历史',
              subtitle: '历次成绩与错题',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const HistoryScreen()),
              ),
            ),
            const Spacer(),
            const Text(
              '数据保存在本机，更新单词 / 语法不会清除历史测试结果。',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _MenuCard({required this.icon, required this.title, required this.subtitle, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: Colors.grey.shade300)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Icon(icon, size: 32),
        title: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

// ============== 测试模式选择 ==============

class ModeSelectScreen extends StatelessWidget {
  const ModeSelectScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('选择测试内容')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 220,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.translate),
                label: const Text('单词测试'),
                onPressed: () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const QuizScreen(mode: 'word')),
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: 220,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.menu_book),
                label: const Text('语法测试'),
                onPressed: () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const QuizScreen(mode: 'grammar')),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============== 测试页 ==============

class _Question {
  final String prompt; // 题面
  final String answer; // 正确答案
  final List<String> options;
  const _Question({required this.prompt, required this.answer, required this.options});
}

class QuizScreen extends StatefulWidget {
  final String mode; // 'word' | 'grammar'
  const QuizScreen({super.key, required this.mode});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  late Future<List<_Question>> _future;

  @override
  void initState() {
    super.initState();
    _future = _buildQuestions();
  }

  Future<List<_Question>> _buildQuestions() async {
    final rnd = Random();
    if (widget.mode == 'word') {
      final all = await Storage.loadWords();
      if (all.length < 2) {
        throw StateError('单词不足 2 个，请先在「单词管理」中添加。');
      }
      final pool = List.of(all)..shuffle(rnd);
      final picks = pool.take(all.length >= 10 ? 10 : all.length).toList();
      return picks.map((w) {
        final others = all.where((e) => e.id != w.id).toList()..shuffle(rnd);
        final opts = others.take(3).map((e) => e.meaning).toList()..add(w.meaning)..shuffle(rnd);
        return _Question(prompt: '${w.word}${w.kana.isEmpty ? "" : "（${w.kana}）"}', answer: w.meaning, options: opts);
      }).toList();
    } else {
      final all = await Storage.loadGrammar();
      if (all.length < 2) {
        throw StateError('语法点不足 2 个，请先在「语法管理」中添加。');
      }
      final pool = List.of(all)..shuffle(rnd);
      final picks = pool.take(all.length >= 10 ? 10 : all.length).toList();
      return picks.map((g) {
        final others = all.where((e) => e.id != g.id).toList()..shuffle(rnd);
        final opts = others.take(3).map((e) => e.pattern).toList()..add(g.pattern)..shuffle(rnd);
        return _Question(prompt: g.meaning, answer: g.pattern, options: opts);
      }).toList();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.mode == 'word' ? '单词测试' : '语法测试')),
      body: FutureBuilder<List<_Question>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('${snap.error}', textAlign: TextAlign.center),
              ),
            );
          }
          final questions = snap.data!;
          return _QuizBody(
            questions: questions,
            onFinished: (correctCount, wrongs) async {
              await Storage.addRecord(TestRecord(
                id: _newId('r'),
                time: DateTime.now(),
                mode: widget.mode,
                total: questions.length,
                correct: correctCount,
                wrongs: wrongs,
              ));
              if (!mounted) return;
              await _showResult(context, correctCount, questions.length);
            },
          );
        },
      ),
    );
  }

  Future<void> _showResult(BuildContext context, int correct, int total) async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text('测试完成'),
        content: Text('答对 $correct / $total 题'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pop(true); // 回到首页
            },
            child: const Text('确定'),
          ),
        ],
      ),
    );
  }
}

class _QuizBody extends StatefulWidget {
  final List<_Question> questions;
  final Future<void> Function(int correct, List<WrongItem> wrongs) onFinished;

  const _QuizBody({required this.questions, required this.onFinished});

  @override
  State<_QuizBody> createState() => _QuizBodyState();
}

class _QuizBodyState extends State<_QuizBody> {
  int _idx = 0;
  int? _picked;
  bool _answered = false;
  final List<WrongItem> _wrongs = [];
  int _correct = 0;

  void _answer(int optionIndex) {
    if (_answered) return;
    setState(() {
      _picked = optionIndex;
      _answered = true;
      final q = widget.questions[_idx];
      final pickedText = q.options[optionIndex];
      if (pickedText == q.answer) {
        _correct++;
      } else {
        _wrongs.add(WrongItem(question: q.prompt, answer: q.answer, your: pickedText));
      }
    });
  }

  void _next() {
    if (_idx + 1 < widget.questions.length) {
      setState(() {
        _idx++;
        _picked = null;
        _answered = false;
      });
    } else {
      widget.onFinished(_correct, _wrongs);
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = widget.questions[_idx];
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('第 ${_idx + 1} / ${widget.questions.length} 题',
              style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Card(
            color: Theme.of(context).colorScheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                q.prompt,
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
            ),
          ),
          const SizedBox(height: 16),
          ...List.generate(q.options.length, (i) {
            final opt = q.options[i];
            Color? color;
            if (_answered) {
              if (opt == q.answer) {
                color = Colors.green.shade100;
              } else if (i == _picked) {
                color = Colors.red.shade100;
              }
            }
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: InkWell(
                onTap: _answered ? null : () => _answer(i),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: color,
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(opt, style: const TextStyle(fontSize: 18)),
                ),
              ),
            );
          }),
          const Spacer(),
          if (_answered)
            ElevatedButton(
              onPressed: _next,
              child: Text(_idx + 1 < widget.questions.length ? '下一题' : '完成'),
            ),
        ],
      ),
    );
  }
}

// ============== 单词管理 ==============

class ManageWordsScreen extends StatefulWidget {
  const ManageWordsScreen({super.key});

  @override
  State<ManageWordsScreen> createState() => _ManageWordsScreenState();
}

class _ManageWordsScreenState extends State<ManageWordsScreen> {
  List<WordItem> _list = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    _list = await Storage.loadWords();
    setState(() => _loading = false);
  }

  Future<void> _edit({WordItem? item}) async {
    final result = await showDialog<WordItem>(
      context: context,
      builder: (_) => _WordDialog(item: item),
    );
    if (result == null) return;
    setState(() {
      if (item == null) {
        _list.add(result);
      } else {
        final i = _list.indexWhere((e) => e.id == item.id);
        if (i >= 0) _list[i] = result;
      }
    });
    await Storage.saveWords(_list);
  }

  Future<void> _delete(WordItem item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('删除单词？'),
        content: Text('${item.word}（${item.meaning}）'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('取消')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('删除')),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _list.removeWhere((e) => e.id == item.id));
    await Storage.saveWords(_list);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('单词管理')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _edit(),
        child: const Icon(Icons.add),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.separated(
              itemCount: _list.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final w = _list[i];
                return ListTile(
                  title: Text(w.word, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                  subtitle: Text('${w.kana.isEmpty ? "" : "${w.kana}  ·  "}${w.meaning}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(icon: const Icon(Icons.edit), onPressed: () => _edit(item: w)),
                      IconButton(icon: const Icon(Icons.delete), onPressed: () => _delete(w)),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

class _WordDialog extends StatefulWidget {
  final WordItem? item;
  const _WordDialog({this.item});

  @override
  State<_WordDialog> createState() => _WordDialogState();
}

class _WordDialogState extends State<_WordDialog> {
  late final TextEditingController _word;
  late final TextEditingController _kana;
  late final TextEditingController _meaning;

  @override
  void initState() {
    super.initState();
    _word = TextEditingController(text: widget.item?.word ?? '');
    _kana = TextEditingController(text: widget.item?.kana ?? '');
    _meaning = TextEditingController(text: widget.item?.meaning ?? '');
  }

  @override
  void dispose() {
    _word.dispose();
    _kana.dispose();
    _meaning.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.item == null ? '添加单词' : '编辑单词'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: _word, decoration: const InputDecoration(labelText: '单词（汉字）')),
            TextField(controller: _kana, decoration: const InputDecoration(labelText: '假名读音（可空）')),
            TextField(controller: _meaning, decoration: const InputDecoration(labelText: '中文释义')),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')),
        FilledButton(
          onPressed: () {
            final w = _word.text.trim();
            final m = _meaning.text.trim();
            if (w.isEmpty || m.isEmpty) return;
            Navigator.pop(
              context,
              WordItem(
                id: widget.item?.id ?? _newId('w'),
                word: w,
                kana: _kana.text.trim(),
                meaning: m,
              ),
            );
          },
          child: const Text('保存'),
        ),
      ],
    );
  }
}

// ============== 语法管理 ==============

class ManageGrammarScreen extends StatefulWidget {
  const ManageGrammarScreen({super.key});

  @override
  State<ManageGrammarScreen> createState() => _ManageGrammarScreenState();
}

class _ManageGrammarScreenState extends State<ManageGrammarScreen> {
  List<GrammarItem> _list = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    _list = await Storage.loadGrammar();
    setState(() => _loading = false);
  }

  Future<void> _edit({GrammarItem? item}) async {
    final result = await showDialog<GrammarItem>(
      context: context,
      builder: (_) => _GrammarDialog(item: item),
    );
    if (result == null) return;
    setState(() {
      if (item == null) {
        _list.add(result);
      } else {
        final i = _list.indexWhere((e) => e.id == item.id);
        if (i >= 0) _list[i] = result;
      }
    });
    await Storage.saveGrammar(_list);
  }

  Future<void> _delete(GrammarItem item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('删除语法？'),
        content: Text('${item.pattern}（${item.meaning}）'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('取消')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('删除')),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _list.removeWhere((e) => e.id == item.id));
    await Storage.saveGrammar(_list);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('语法管理')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _edit(),
        child: const Icon(Icons.add),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.separated(
              itemCount: _list.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final g = _list[i];
                return ListTile(
                  title: Text(g.pattern, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                  subtitle: Text(g.example.isEmpty ? g.meaning : '${g.meaning}\n${g.example}'),
                  isThreeLine: g.example.isNotEmpty,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(icon: const Icon(Icons.edit), onPressed: () => _edit(item: g)),
                      IconButton(icon: const Icon(Icons.delete), onPressed: () => _delete(g)),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

class _GrammarDialog extends StatefulWidget {
  final GrammarItem? item;
  const _GrammarDialog({this.item});

  @override
  State<_GrammarDialog> createState() => _GrammarDialogState();
}

class _GrammarDialogState extends State<_GrammarDialog> {
  late final TextEditingController _pattern;
  late final TextEditingController _meaning;
  late final TextEditingController _example;

  @override
  void initState() {
    super.initState();
    _pattern = TextEditingController(text: widget.item?.pattern ?? '');
    _meaning = TextEditingController(text: widget.item?.meaning ?? '');
    _example = TextEditingController(text: widget.item?.example ?? '');
  }

  @override
  void dispose() {
    _pattern.dispose();
    _meaning.dispose();
    _example.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.item == null ? '添加语法' : '编辑语法'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: _pattern, decoration: const InputDecoration(labelText: '语法句型')),
            TextField(controller: _meaning, decoration: const InputDecoration(labelText: '中文释义')),
            TextField(
              controller: _example,
              decoration: const InputDecoration(labelText: '例句（可空）'),
              maxLines: 2,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')),
        FilledButton(
          onPressed: () {
            final p = _pattern.text.trim();
            final m = _meaning.text.trim();
            if (p.isEmpty || m.isEmpty) return;
            Navigator.pop(
              context,
              GrammarItem(
                id: widget.item?.id ?? _newId('g'),
                pattern: p,
                meaning: m,
                example: _example.text.trim(),
              ),
            );
          },
          child: const Text('保存'),
        ),
      ],
    );
  }
}

// ============== 测试历史 ==============

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<TestRecord> _list = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    _list = await Storage.loadRecords();
    setState(() => _loading = false);
  }

  Future<void> _clear() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('清空所有历史记录？'),
        content: const Text('此操作只清空测试记录，不影响你的单词与语法。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('取消')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('清空')),
        ],
      ),
    );
    if (ok != true) return;
    await Storage.clearRecords();
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('测试历史'),
        actions: [
          if (!_loading && _list.isNotEmpty)
            IconButton(icon: const Icon(Icons.delete_sweep), onPressed: _clear),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _list.isEmpty
              ? const Center(child: Text('暂无测试记录'))
              : ListView.separated(
                  itemCount: _list.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final r = _list[i];
                    final rate = r.total == 0 ? 0 : (r.correct * 100 / r.total).round();
                    return ExpansionTile(
                      title: Text('${r.mode == 'word' ? '单词' : '语法'} · ${r.correct}/${r.total}'),
                      subtitle: Text('${_fmtTime(r.time)}  正确率 $rate%'),
                      children: r.wrongs.isEmpty
                          ? const [ListTile(title: Text('全部答对 🎉'))]
                          : r.wrongs
                              .map((w) => ListTile(
                                    dense: true,
                                    title: Text(w.question),
                                    subtitle: Text('正解：${w.answer}${w.your == null ? "" : "    你的：${w.your}"}'),
                                  ))
                              .toList(),
                    );
                  },
                ),
    );
  }
}

String _fmtTime(DateTime t) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${t.year}-${two(t.month)}-${two(t.day)} ${two(t.hour)}:${two(t.minute)}';
}
