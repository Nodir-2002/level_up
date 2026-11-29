import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const LevelUpApp());

class Palette {
  static const abyss = Color(0xFF060A12);
  static const panel = Color(0xFF0B1424);
  static const line = Color(0xFF2F7BFF);
  static const glow = Color(0xFF7DB8FF);
  static const text = Color(0xFFD8E6FF);
  static const dim = Color(0xFF6F84A8);
  static const gold = Color(0xFFFFC857);
}

final ButtonStyle sysBtn = FilledButton.styleFrom(
  backgroundColor: Palette.line,
  foregroundColor: Palette.abyss,
  minimumSize: const Size.fromHeight(52),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(2)),
  textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
);

String dayKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class LevelUpApp extends StatelessWidget {
  const LevelUpApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Level Up',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: Palette.abyss,
        fontFamily: 'Consolas',
        fontFamilyFallback: const ['Menlo', 'Courier New', 'monospace'],
        colorScheme: const ColorScheme.dark(primary: Palette.line, surface: Palette.panel),
      ),
      home: const HomeScreen(),
    );
  }
}

// ---------------------------------------------------------------------------
// Statlar va topshiriqlar dasturi
// ---------------------------------------------------------------------------
enum Stat { str, vit, agi, intel, sense }

extension StatInfo on Stat {
  String get code => switch (this) {
        Stat.str => 'STR',
        Stat.vit => 'VIT',
        Stat.agi => 'AGI',
        Stat.intel => 'INT',
        Stat.sense => 'SENSE',
      };
  String get caption => switch (this) {
        Stat.str => 'Kuch',
        Stat.vit => 'Chidamlilik',
        Stat.agi => 'Tezlik',
        Stat.intel => 'Aql',
        Stat.sense => 'Ruh',
      };
}

enum Kind { reps, timer, breath, journal }

class QuestDef {
  const QuestDef(this.id, this.title, this.how, this.why, this.stat, this.kind, this.base, this.step, this.xp,
      {this.mind = false});

  final String id, title, how, why;
  final Stat stat;
  final Kind kind;
  final int base, step, xp;
  final bool mind;

  // Har bosqichda maqsad oshadi (progressiv yuklama), 6-bosqichdan keyin to'xtaydi.
  int target(int stage) => base + (stage.clamp(1, 6) - 1) * step;

  String targetText(int stage) {
    final t = target(stage);
    if (kind == Kind.reps) return '$t marta';
    if (kind == Kind.journal) return '3 ta yozuv';
    final m = t ~/ 60, s = t % 60;
    if (m == 0) return '$s soniya';
    return s == 0 ? '$m daqiqa' : '$m daq $s son';
  }
}

const quests = <QuestDef>[
  QuestDef(
    'squat', "O'tirib-turish",
    "Oyoqlar yelka kengligida. Sekin pastga o'tiring, tizzalar oyoq uchi yo'nalishida, orqa tik. Har turishda bir marta bosing.",
    "Oyoq va dumba tanadagi eng katta mushaklar: kuch, qon aylanishi va muvozanatni oshiradi.",
    Stat.str, Kind.reps, 15, 5, 20,
  ),
  QuestDef(
    'pushup', "Qo'l tayanib yotish",
    "Qo'llar yelkadan sal keng, tana tekis chiziqda. Og'ir bo'lsa tizzada bajaring. Har yuqoriga chiqishda bir marta bosing.",
    "Ko'krak, yelka va qo'l kuchini birga rivojlantiradi; texnika sonidan muhimroq.",
    Stat.str, Kind.reps, 8, 3, 20,
  ),
  QuestDef(
    'plank', 'Plank',
    "Tirsaklarda tayaning, tana boshdan tovongacha tekis, qorin tortilgan, nafas to'xtamasin. Taymer tugaguncha ushlang.",
    "Qorin va bel mushaklarini mustahkamlaydi, qomatni yaxshilaydi.",
    Stat.str, Kind.timer, 20, 10, 20,
  ),
  QuestDef(
    'walk', 'Tez yurish',
    "Gaplashsa bo'ladigan, lekin qo'shiq aytib bo'lmaydigan tezlikda yuring. Telefon cho'ntakda, taymer ochiq tursin.",
    "O'rtacha intensivlikdagi yurish yurak va o'pka chidamliligini oshiradi va kayfiyatni ko'taradi.",
    Stat.vit, Kind.timer, 900, 300, 30,
  ),
  QuestDef(
    'stretch', "Cho'zilish",
    "Bo'yin, yelka, ko'krak, orqa son va sonning oldi: har biriga 20-30 soniya. Og'riq emas, yengil taranglik his qiling.",
    "Harakatchanlikni saqlaydi, mushak tarangligini kamaytiradi.",
    Stat.agi, Kind.timer, 300, 60, 15,
  ),
  QuestDef(
    'breath', 'Sekin nafas',
    "Burun orqali 5 soniya nafas oling, 5 soniya chiqaring (daqiqasiga 6 nafas). Doira kattalashganda oling, kichraysa chiqaring.",
    "Sekin nafas yurak ritmi o'zgaruvchanligini oshirib, tinchlanishga yordam beradi.",
    Stat.sense, Kind.breath, 180, 60, 20,
    mind: true,
  ),
  QuestDef(
    'journal', 'Uch yaxshi narsa',
    "Bugun yaxshi bo'lgan 3 ta narsani va nima uchun shunday bo'lganini yozing. Kichik narsalar ham bo'ladi.",
    "Tadqiqotlarda minnatdorchilik yozuvlari kayfiyat va uyquni yaxshilashi mumkinligi ko'rsatilgan.",
    Stat.sense, Kind.journal, 3, 0, 20,
    mind: true,
  ),
  QuestDef(
    'focus', 'Telefonsiz diqqat',
    "Telefonni boshqa xonaga qo'ying va bitta ishga (o'qish, o'rganish) diqqat qiling. Chalg'isangiz, qaytib davom eting.",
    "Uzluksiz diqqat mashqi konsentratsiyani kuchaytiradi va stressni kamaytiradi.",
    Stat.intel, Kind.timer, 600, 300, 25,
    mind: true,
  ),
];

const stageNames = ['Poydevor', 'Mustahkamlik', 'Chidamlilik', 'Ustalik'];
const stageGoals = [
  "Texnikani o'rganing, sekin boshlang",
  "Yuklamani oshiramiz, odatni mustahkamlaymiz",
  "Chidamlilik va diqqat chuqurlashadi",
  "Barqaror tizim: endi bu sizning turmush tarzingiz",
];
String stageName(int s) => stageNames[s.clamp(1, 4) - 1];
String stageGoal(int s) => stageGoals[s.clamp(1, 4) - 1];

// ---------------------------------------------------------------------------
// Asosiy ekran
// ---------------------------------------------------------------------------
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const int _dailyBonusXp = 50;
  static const int _missedDayPenaltyXp = 30;
  static const int _daysPerStage = 7;

  int level = 1, xp = 0, streak = 0, fullDays = 0;
  String? lastComplete;
  bool bonusGiven = false, loaded = false;
  final Set<String> done = {};
  final Map<Stat, int> stats = {for (final s in Stat.values) s: 5};

  int get stage => 1 + fullDays ~/ _daysPerStage;
  int get need => 100 + (level - 1) * 40;

  String get rankLetter {
    if (level < 5) return 'E';
    if (level < 10) return 'D';
    if (level < 20) return 'C';
    if (level < 35) return 'B';
    if (level < 50) return 'A';
    return 'S';
  }

  String get rankName => switch (rankLetter) {
        'E' => "Uyg'ongan",
        'D' => 'Izquvar',
        'C' => 'Jangchi',
        'B' => 'Usta',
        'A' => "Qo'mondon",
        _ => 'Hukmdor',
      };

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final today = dayKey(DateTime.now());
    final yesterday = dayKey(DateTime.now().subtract(const Duration(days: 1)));

    level = p.getInt('level') ?? 1;
    xp = p.getInt('xp') ?? 0;
    streak = p.getInt('streak') ?? 0;
    fullDays = p.getInt('fullDays') ?? 0;
    lastComplete = p.getString('lastComplete');
    for (final s in Stat.values) {
      stats[s] = p.getInt('stat_${s.name}') ?? 5;
    }

    final lastDay = p.getString('lastDay');
    final ids = (p.getStringList('done') ?? []).where((id) => quests.any((q) => q.id == id)).toList();
    String? message;

    if (lastDay == today) {
      done
        ..clear()
        ..addAll(ids);
      bonusGiven = p.getBool('bonusGiven') ?? false;
    } else if (lastDay != null && ids.length < quests.length) {
      xp = xp >= _missedDayPenaltyXp ? xp - _missedDayPenaltyXp : 0;
      message = '[ TIZIM ] Oldingi kun to\'liq bajarilmadi. Jazo: -$_missedDayPenaltyXp XP';
    }

    if (lastComplete != today && lastComplete != yesterday) streak = 0;

    if (!mounted) return;
    setState(() => loaded = true);
    await _save();
    if (message != null && mounted) _toast(message);
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('level', level);
    await p.setInt('xp', xp);
    await p.setInt('streak', streak);
    await p.setInt('fullDays', fullDays);
    if (lastComplete != null) await p.setString('lastComplete', lastComplete!);
    for (final s in Stat.values) {
      await p.setInt('stat_${s.name}', stats[s]!);
    }
    await p.setString('lastDay', dayKey(DateTime.now()));
    await p.setStringList('done', done.toList());
    await p.setBool('bonusGiven', bonusGiven);
  }

  Future<void> _open(QuestDef q) async {
    if (done.contains(q.id)) return;
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => SessionScreen(def: q, stage: stage)),
    );
    if (ok == true && mounted) _complete(q);
  }

  void _complete(QuestDef q) {
    final startLevel = level;
    final startStage = stage;
    var gotBonus = false;

    setState(() {
      done.add(q.id);
      stats[q.stat] = stats[q.stat]! + 1;
      xp += q.xp;

      if (done.length == quests.length && !bonusGiven) {
        bonusGiven = true;
        gotBonus = true;
        xp += _dailyBonusXp;
        fullDays++;
        final yesterday = dayKey(DateTime.now().subtract(const Duration(days: 1)));
        streak = lastComplete == yesterday ? streak + 1 : 1;
        lastComplete = dayKey(DateTime.now());
      }

      while (xp >= need) {
        xp -= need;
        level++;
      }
    });

    _save();

    if (stage > startStage) {
      _showInfo('Yangi bosqich', '$stage-bosqich: ${stageName(stage)}\n${stageGoal(stage)}\nMaqsadlar oshdi.');
    } else if (level > startLevel) {
      _showInfo('Daraja oshdi', 'Yangi daraja: $level\nRank: $rankLetter-rank, $rankName');
    } else if (gotBonus) {
      _toast('[ TIZIM ] Kun to\'liq bajarildi. Bonus +$_dailyBonusXp XP');
    } else {
      _toast('[ TIZIM ] +${q.xp} XP, ${q.stat.code} +1');
    }
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message, style: const TextStyle(color: Palette.glow)),
          backgroundColor: Palette.panel,
          behavior: SnackBarBehavior.floating,
          shape: const RoundedRectangleBorder(
            side: BorderSide(color: Palette.line),
            borderRadius: BorderRadius.all(Radius.circular(2)),
          ),
          duration: const Duration(seconds: 3),
        ),
      );
  }

  void _showInfo(String title, String body) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: SystemPanel(
          title: '[ TIZIM ]',
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(color: Palette.gold, fontSize: 22, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(body, style: const TextStyle(color: Palette.text, height: 1.5)),
              const SizedBox(height: 16),
              FilledButton(
                style: sysBtn,
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Davom etish'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!loaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _playerPanel(),
                const SizedBox(height: 16),
                _statsPanel(),
                const SizedBox(height: 16),
                _questPanel('JISMONIY TOPSHIRIQLAR', quests.where((q) => !q.mind).toList()),
                const SizedBox(height: 16),
                _questPanel('RUHIY TOPSHIRIQLAR', quests.where((q) => q.mind).toList()),
                const SizedBox(height: 16),
                const Text(
                  "Mashqdan oldin 2-3 daqiqa qizining. Og'riq sezsangiz to'xtang. Bu ilova tibbiy davolash o'rnini bosmaydi: "
                  "uzoq davom etgan horg'inlik, tashvish yoki past kayfiyatda mutaxassisga murojaat qiling.",
                  style: TextStyle(color: Palette.dim, fontSize: 12, height: 1.5),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _playerPanel() {
    final daysInStage = fullDays % _daysPerStage;
    return SystemPanel(
      title: '[ TIZIM ]',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(rankLetter,
                  style: const TextStyle(color: Palette.gold, fontSize: 44, fontWeight: FontWeight.w700, height: 1)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(rankName,
                        style: const TextStyle(color: Palette.text, fontSize: 18, fontWeight: FontWeight.w600)),
                    Text('Daraja $level', style: const TextStyle(color: Palette.dim)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('${done.length}/${quests.length}', style: const TextStyle(color: Palette.glow, fontSize: 18)),
                  Text('Streak: $streak kun', style: const TextStyle(color: Palette.dim, fontSize: 12)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          _bar(xp / need),
          const SizedBox(height: 6),
          Text('$xp / $need XP', style: const TextStyle(color: Palette.dim, fontSize: 12)),
          const SizedBox(height: 16),
          Text('Bosqich $stage: ${stageName(stage)}',
              style: const TextStyle(color: Palette.text, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text(stageGoal(stage), style: const TextStyle(color: Palette.dim, fontSize: 12)),
          const SizedBox(height: 8),
          _bar(daysInStage / _daysPerStage, height: 6),
          const SizedBox(height: 4),
          Text("To'liq kunlar: $daysInStage/$_daysPerStage (7 tasi keyingi bosqichga olib boradi)",
              style: const TextStyle(color: Palette.dim, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _bar(double value, {double height = 10}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(2),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value.clamp(0.0, 1.0)),
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => LinearProgressIndicator(
          value: v,
          minHeight: height,
          backgroundColor: const Color(0xFF16233B),
          valueColor: const AlwaysStoppedAnimation(Palette.line),
        ),
      ),
    );
  }

  Widget _statsPanel() {
    return SystemPanel(
      title: '[ STATLAR ]',
      child: Row(
        children: [
          for (final s in Stat.values)
            Expanded(
              child: Column(
                children: [
                  Text('${stats[s]}',
                      style: const TextStyle(color: Palette.text, fontSize: 22, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(s.code, style: const TextStyle(color: Palette.glow, fontSize: 11)),
                  Text(s.caption, style: const TextStyle(color: Palette.dim, fontSize: 10)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _questPanel(String title, List<QuestDef> list) {
    return SystemPanel(
      title: '[ $title ]',
      child: Column(children: [for (final q in list) _tile(q)]),
    );
  }

  Widget _tile(QuestDef q) {
    final isDone = done.contains(q.id);
    return InkWell(
      onTap: () => _open(q),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    q.title,
                    style: TextStyle(
                      color: isDone ? Palette.dim : Palette.text,
                      fontSize: 16,
                      decoration: isDone ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text('${q.targetText(stage)}, ${q.stat.code} +1',
                      style: const TextStyle(color: Palette.dim, fontSize: 12)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (isDone)
              const Text('Bajarildi', style: TextStyle(color: Palette.dim, fontSize: 13))
            else
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  border: Border.all(color: Palette.line),
                  borderRadius: BorderRadius.circular(2),
                ),
                child: Text('Boshlash +${q.xp} XP', style: const TextStyle(color: Palette.glow, fontSize: 12)),
              ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Topshiriq ekrani: topshiriq mashq tugaganda o'zi bajariladi
// ---------------------------------------------------------------------------
class SessionScreen extends StatelessWidget {
  const SessionScreen({super.key, required this.def, required this.stage});

  final QuestDef def;
  final int stage;

  @override
  Widget build(BuildContext context) {
    final target = def.target(stage);
    final Widget body = switch (def.kind) {
      Kind.reps => RepsBody(target: target),
      Kind.timer => TimerBody(seconds: target, breath: false),
      Kind.breath => TimerBody(seconds: target, breath: true),
      Kind.journal => const JournalBody(),
    };
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Palette.abyss,
        elevation: 0,
        foregroundColor: Palette.glow,
        title: Text('[ ${def.title} ]', style: const TextStyle(fontSize: 16)),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                SystemPanel(
                  title: '[ MAQSAD: ${def.targetText(stage)} ]',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(def.how, style: const TextStyle(color: Palette.text, height: 1.5)),
                      const SizedBox(height: 10),
                      Text(def.why, style: const TextStyle(color: Palette.dim, fontSize: 12, height: 1.5)),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                body,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class RepsBody extends StatefulWidget {
  const RepsBody({super.key, required this.target});
  final int target;

  @override
  State<RepsBody> createState() => _RepsBodyState();
}

class _RepsBodyState extends State<RepsBody> {
  int count = 0;
  bool finished = false;

  void _tap() {
    if (finished) return;
    setState(() => count++);
    if (count >= widget.target) {
      finished = true;
      Future<void>.delayed(const Duration(milliseconds: 500), () {
        if (mounted) Navigator.of(context).pop(true);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        GestureDetector(
          onTap: _tap,
          child: Container(
            height: 240,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Palette.line.withAlpha(30),
              border: Border.all(color: Palette.line, width: 2),
              borderRadius: BorderRadius.circular(2),
              boxShadow: [BoxShadow(color: Palette.line.withAlpha(70), blurRadius: 24)],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('$count / ${widget.target}',
                    style: const TextStyle(color: Palette.text, fontSize: 56, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Text(finished ? 'Bajarildi' : 'Har takrorlashda bosing',
                    style: const TextStyle(color: Palette.glow)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: finished || count == 0 ? null : () => setState(() => count--),
          child: const Text('Bittani qaytarish'),
        ),
      ],
    );
  }
}

class TimerBody extends StatefulWidget {
  const TimerBody({super.key, required this.seconds, required this.breath});
  final int seconds;
  final bool breath;

  @override
  State<TimerBody> createState() => _TimerBodyState();
}

class _TimerBodyState extends State<TimerBody> {
  Timer? _ticker;
  DateTime? _end;
  late int _left;
  bool _running = false;

  @override
  void initState() {
    super.initState();
    _left = widget.seconds;
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _start() {
    _end = DateTime.now().add(Duration(seconds: _left));
    setState(() => _running = true);
    _ticker = Timer.periodic(const Duration(milliseconds: 500), (_) {
      final ms = _end!.difference(DateTime.now()).inMilliseconds;
      if (ms <= 0) {
        _ticker?.cancel();
        if (mounted) Navigator.of(context).pop(true);
        return;
      }
      final s = (ms / 1000).ceil();
      if (s != _left && mounted) setState(() => _left = s);
    });
  }

  void _stop() {
    _ticker?.cancel();
    setState(() {
      _running = false;
      _left = widget.seconds;
    });
  }

  @override
  Widget build(BuildContext context) {
    final elapsed = widget.seconds - _left;
    final inhale = (elapsed ~/ 5) % 2 == 0;
    final size = widget.breath ? (!_running ? 150.0 : (inhale ? 240.0 : 130.0)) : 200.0;
    final mm = (_left ~/ 60).toString().padLeft(2, '0');
    final ss = (_left % 60).toString().padLeft(2, '0');
    final label = widget.breath
        ? (_running ? (inhale ? 'Nafas oling' : 'Chiqaring') : 'Tayyor')
        : (_running ? 'Davom eting' : 'Tayyor');

    return Column(
      children: [
        SizedBox(
          height: 260,
          child: Center(
            child: AnimatedContainer(
              duration: widget.breath && _running ? const Duration(seconds: 5) : const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
              width: size,
              height: size,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Palette.line.withAlpha(30),
                border: Border.all(color: Palette.line, width: 2),
                boxShadow: [BoxShadow(color: Palette.line.withAlpha(90), blurRadius: 30)],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('$mm:$ss',
                      style: const TextStyle(color: Palette.text, fontSize: 30, fontWeight: FontWeight.w700)),
                  Text(label, style: const TextStyle(color: Palette.glow, fontSize: 12)),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: LinearProgressIndicator(
            value: elapsed / widget.seconds,
            minHeight: 6,
            backgroundColor: const Color(0xFF16233B),
            valueColor: const AlwaysStoppedAnimation(Palette.line),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(
          style: sysBtn,
          onPressed: _running ? _stop : _start,
          child: Text(_running ? "To'xtatish" : 'Boshlash'),
        ),
        const SizedBox(height: 8),
        const Text("Taymer tugaganda topshiriq o'zi bajariladi.",
            style: TextStyle(color: Palette.dim, fontSize: 12)),
      ],
    );
  }
}

class JournalBody extends StatefulWidget {
  const JournalBody({super.key});

  @override
  State<JournalBody> createState() => _JournalBodyState();
}

class _JournalBodyState extends State<JournalBody> {
  final List<TextEditingController> c = List.generate(3, (_) => TextEditingController());

  bool get ok => c.every((e) => e.text.trim().length >= 3);

  @override
  void dispose() {
    for (final e in c) {
      e.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('journal_${dayKey(DateTime.now())}', c.map((e) => e.text.trim()).join('\n'));
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < 3; i++) ...[
          TextField(
            controller: c[i],
            onChanged: (_) => setState(() {}),
            maxLines: 2,
            minLines: 1,
            decoration: InputDecoration(
              labelText: '${i + 1}-narsa va nima uchun',
              enabledBorder: const OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(2)),
                borderSide: BorderSide(color: Palette.dim),
              ),
              focusedBorder: const OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(2)),
                borderSide: BorderSide(color: Palette.line, width: 2),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        FilledButton(style: sysBtn, onPressed: ok ? _submit : null, child: const Text('Saqlash')),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// "Tizim" oynasi
// ---------------------------------------------------------------------------
class SystemPanel extends StatelessWidget {
  const SystemPanel({super.key, required this.child, this.title});

  final Widget child;
  final String? title;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Palette.panel,
        border: Border.all(color: Palette.line),
        borderRadius: BorderRadius.circular(2),
        boxShadow: [BoxShadow(color: Palette.line.withAlpha(60), blurRadius: 18)],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Text(
              title!,
              style: const TextStyle(color: Palette.glow, fontSize: 13, letterSpacing: 1.5, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
          ],
          child,
        ],
      ),
    );
  }
}
