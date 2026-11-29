import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const LevelUpApp());

// ---------------------------------------------------------------------------
// Ranglar: qora-ko'k "Tizim" oynasi uslubi
// ---------------------------------------------------------------------------
class Palette {
  static const abyss = Color(0xFF060A12);
  static const panel = Color(0xFF0B1424);
  static const line = Color(0xFF2F7BFF);
  static const glow = Color(0xFF7DB8FF);
  static const text = Color(0xFFD8E6FF);
  static const dim = Color(0xFF6F84A8);
  static const gold = Color(0xFFFFC857);
}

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
        colorScheme: const ColorScheme.dark(
          primary: Palette.line,
          surface: Palette.panel,
        ),
      ),
      home: const HomeScreen(),
    );
  }
}

// ---------------------------------------------------------------------------
// Modellar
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

class Quest {
  Quest(this.title, this.hint, this.stat, this.xp);

  final String title;
  final String hint;
  final Stat stat;
  final int xp;
  bool done = false;
}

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

  int level = 1;
  int xp = 0;
  int streak = 0;
  String? lastComplete;
  bool bonusGiven = false;
  bool loaded = false;

  final Map<Stat, int> stats = {for (final s in Stat.values) s: 5};

  final List<Quest> body = [
    Quest("30 ta o'tirib-turish", "3 seriya, orasida dam oling", Stat.str, 20),
    Quest('20 daqiqa tez yurish', "Toza havoda bo'lsa yaxshi", Stat.vit, 25),
    Quest('10 daqiqa cho\'zilish', "Bo'yin, yelka, bel, oyoq", Stat.agi, 15),
  ];

  final List<Quest> mind = [
    Quest('5 daqiqa nafas mashqi', "4 soniya kiring, 6 soniya chiqaring", Stat.sense, 20),
    Quest('Kundalikka 3 ta fikr yozing', "Bugun nima uchun minnatdorsiz?", Stat.sense, 15),
    Quest('10 daqiqa telefonsiz o\'qish', "Kitob yoki maqola", Stat.intel, 20),
  ];

  List<Quest> get all => [...body, ...mind];
  int get need => 100 + (level - 1) * 40;
  int get doneCount => all.where((q) => q.done).length;

  @override
  void initState() {
    super.initState();
    _load();
  }

  String _dayKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final today = _dayKey(DateTime.now());
    final yesterday = _dayKey(DateTime.now().subtract(const Duration(days: 1)));

    level = p.getInt('level') ?? 1;
    xp = p.getInt('xp') ?? 0;
    streak = p.getInt('streak') ?? 0;
    lastComplete = p.getString('lastComplete');
    for (final s in Stat.values) {
      stats[s] = p.getInt('stat_${s.name}') ?? 5;
    }

    final lastDay = p.getString('lastDay');
    final doneIdx = p.getStringList('done') ?? [];
    String? message;

    if (lastDay == today) {
      final quests = all;
      for (var i = 0; i < quests.length; i++) {
        quests[i].done = doneIdx.contains('$i');
      }
      bonusGiven = p.getBool('bonusGiven') ?? false;
    } else if (lastDay != null && doneIdx.length < all.length) {
      // Yangi kun: kechagi topshiriqlar to'liq bajarilmagan bo'lsa, yengil jazo.
      xp = xp >= _missedDayPenaltyXp ? xp - _missedDayPenaltyXp : 0;
      message = "[ TIZIM ] Oldingi kun topshiriqlari bajarilmadi. Jazo: -$_missedDayPenaltyXp XP";
    }

    if (lastComplete != today && lastComplete != yesterday) {
      streak = 0;
    }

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
    if (lastComplete != null) await p.setString('lastComplete', lastComplete!);
    for (final s in Stat.values) {
      await p.setInt('stat_${s.name}', stats[s]!);
    }
    await p.setString('lastDay', _dayKey(DateTime.now()));
    final quests = all;
    await p.setStringList('done', [
      for (var i = 0; i < quests.length; i++)
        if (quests[i].done) '$i',
    ]);
    await p.setBool('bonusGiven', bonusGiven);
  }

  String get rankLetter {
    if (level < 5) return 'E';
    if (level < 10) return 'D';
    if (level < 20) return 'C';
    if (level < 35) return 'B';
    if (level < 50) return 'A';
    return 'S';
  }

  String get rankName {
    switch (rankLetter) {
      case 'E':
        return "Uyg'ongan";
      case 'D':
        return 'Izquvar';
      case 'C':
        return 'Jangchi';
      case 'B':
        return 'Usta';
      case 'A':
        return "Qo'mondon";
      default:
        return 'Hukmdor';
    }
  }

  void _complete(Quest q) {
    if (q.done) return;

    final startLevel = level;
    var gotBonus = false;

    setState(() {
      q.done = true;
      stats[q.stat] = stats[q.stat]! + 1;
      xp += q.xp;

      if (doneCount == all.length && !bonusGiven) {
        bonusGiven = true;
        gotBonus = true;
        xp += _dailyBonusXp;
        final yesterday = _dayKey(DateTime.now().subtract(const Duration(days: 1)));
        streak = lastComplete == yesterday ? streak + 1 : 1;
        lastComplete = _dayKey(DateTime.now());
      }

      while (xp >= need) {
        xp -= need;
        level++;
      }
    });

    _save();

    if (level > startLevel) {
      _showLevelUp();
    } else if (gotBonus) {
      _toast('[ TIZIM ] Barcha topshiriqlar bajarildi. Bonus +$_dailyBonusXp XP');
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
          duration: const Duration(seconds: 2),
        ),
      );
  }

  void _showLevelUp() {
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
              const Text(
                'Daraja oshdi',
                style: TextStyle(color: Palette.gold, fontSize: 22, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(
                'Yangi daraja: $level\nRank: $rankLetter-rank, $rankName',
                style: const TextStyle(color: Palette.text, height: 1.5),
              ),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Davom etish'),
                ),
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
                _questPanel('Jismoniy topshiriqlar', body),
                const SizedBox(height: 16),
                _questPanel('Ruhiy topshiriqlar', mind),
                const SizedBox(height: 16),
                const Text(
                  "Bu ilova tibbiy davolash o'rnini bosmaydi. Og'riq sezsangiz mashqni to'xtating; "
                  "jiddiy ruhiy qiyinchilikda mutaxassisga murojaat qiling.",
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
    return SystemPanel(
      title: '[ TIZIM ]',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                rankLetter,
                style: const TextStyle(color: Palette.gold, fontSize: 44, fontWeight: FontWeight.w700, height: 1),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(rankName, style: const TextStyle(color: Palette.text, fontSize: 18, fontWeight: FontWeight.w600)),
                    Text('Daraja $level', style: const TextStyle(color: Palette.dim)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('$doneCount/${all.length}', style: const TextStyle(color: Palette.glow, fontSize: 18)),
                  Text('Streak: $streak kun', style: const TextStyle(color: Palette.dim, fontSize: 12)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: xp / need),
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 10,
                backgroundColor: const Color(0xFF16233B),
                valueColor: const AlwaysStoppedAnimation(Palette.line),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text('$xp / $need XP', style: const TextStyle(color: Palette.dim, fontSize: 12)),
        ],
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
                  Text('${stats[s]}', style: const TextStyle(color: Palette.text, fontSize: 22, fontWeight: FontWeight.w700)),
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

  Widget _questPanel(String title, List<Quest> quests) {
    return SystemPanel(
      title: '[ ${title.toUpperCase()} ]',
      child: Column(
        children: [for (final q in quests) _questTile(q)],
      ),
    );
  }

  Widget _questTile(Quest q) {
    final done = q.done;
    return InkWell(
      onTap: () => _complete(q),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: done ? Palette.line : Colors.transparent,
                border: Border.all(color: done ? Palette.line : Palette.dim, width: 1.5),
                borderRadius: BorderRadius.circular(2),
              ),
              child: done ? const Icon(Icons.check, size: 16, color: Palette.abyss) : null,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    q.title,
                    style: TextStyle(
                      color: done ? Palette.dim : Palette.text,
                      fontSize: 15,
                      decoration: done ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(q.hint, style: const TextStyle(color: Palette.dim, fontSize: 12)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text('+${q.xp} XP', style: TextStyle(color: done ? Palette.dim : Palette.glow, fontSize: 13)),
          ],
        ),
      ),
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
