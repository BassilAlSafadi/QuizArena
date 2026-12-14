"""Builds the Milestone 1 report (QuizArena_Milestone1.pdf).

Steps:
  1. flutter test tool/ms1_screenshots_test.dart   (renders the screenshots)
  2. python docs/milestone1/build_ms1_pdf.py       (builds the PDF)

Team details (group number, names, IDs) come from docs/milestone1/team.json.
The component lists are extracted from the Dart source, and the appendix
contains the UI-layer Dart code exactly as it is in lib/.
"""
import json
import re
from pathlib import Path

from reportlab.graphics.shapes import Drawing, Line, Polygon, Rect, String
from reportlab.lib import colors
from reportlab.lib.enums import TA_CENTER
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle
from reportlab.lib.units import cm
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.platypus import (BaseDocTemplate, Frame, Image, KeepTogether,
                                PageBreak, PageTemplate, Paragraph,
                                Preformatted, Spacer, Table, TableStyle)

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
SHOTS = HERE / 'screenshots'
OUT = HERE / 'QuizArena_Milestone1.pdf'
TEAM = json.loads((HERE / 'team.json').read_text(encoding='utf-8'))

# ---------------------------------------------------------------- fonts
FONTS = Path('C:/Windows/Fonts')
pdfmetrics.registerFont(TTFont('Body', str(FONTS / 'calibri.ttf')))
pdfmetrics.registerFont(TTFont('Body-Bold', str(FONTS / 'calibrib.ttf')))
pdfmetrics.registerFont(TTFont('Body-Italic', str(FONTS / 'calibrii.ttf')))
pdfmetrics.registerFont(TTFont('Mono', str(FONTS / 'consola.ttf')))
pdfmetrics.registerFont(TTFont('Mono-Bold', str(FONTS / 'consolab.ttf')))
pdfmetrics.registerFontFamily('Body', normal='Body', bold='Body-Bold',
                              italic='Body-Italic', boldItalic='Body-Bold')

NAVY = colors.HexColor('#1F3864')
ORANGE = colors.HexColor('#E36C0A')
PURPLE = colors.HexColor('#7040C8')
LIGHT = colors.HexColor('#EEF1F8')
GRID = colors.HexColor('#B4BCD0')

body = ParagraphStyle('body', fontName='Body', fontSize=10.5, leading=14,
                      spaceAfter=6)
small = ParagraphStyle('small', parent=body, fontSize=9, leading=11.5,
                       spaceAfter=0)
cell = ParagraphStyle('cell', parent=body, fontSize=9, leading=11.5,
                      spaceAfter=0)
cell_b = ParagraphStyle('cellb', parent=cell, fontName='Body-Bold')
head_cell = ParagraphStyle('headcell', parent=cell, fontName='Body-Bold',
                           textColor=colors.white)
h1 = ParagraphStyle('h1', parent=body, fontName='Body-Bold', fontSize=17,
                    leading=21, textColor=NAVY, spaceBefore=4, spaceAfter=10)
h2 = ParagraphStyle('h2', parent=body, fontName='Body-Bold', fontSize=13,
                    leading=16, textColor=ORANGE, spaceBefore=10,
                    spaceAfter=6)
h3 = ParagraphStyle('h3', parent=body, fontName='Body-Bold', fontSize=11.5,
                    leading=14, textColor=NAVY, spaceBefore=6, spaceAfter=4)
caption = ParagraphStyle('cap', parent=body, fontName='Body-Italic',
                         fontSize=9, leading=11, alignment=TA_CENTER,
                         textColor=colors.HexColor('#444444'), spaceAfter=0)
bullet = ParagraphStyle('bullet', parent=body, leftIndent=14,
                        bulletIndent=4, spaceAfter=3)
code_style = ParagraphStyle('code', fontName='Mono', fontSize=7.2,
                            leading=8.6)
file_head = ParagraphStyle('filehead', parent=body, fontName='Mono-Bold',
                           fontSize=9.5, textColor=colors.white,
                           backColor=NAVY, borderPadding=(3, 4, 3, 4),
                           spaceBefore=8, spaceAfter=6)


def P(text, style=body):
    return Paragraph(text, style)


def bullets(items):
    return [Paragraph(t, bullet, bulletText='\u2022') for t in items]


def table(rows, widths, header=True, zebra=True):
    data = []
    for r, row in enumerate(rows):
        style = head_cell if header and r == 0 else cell
        data.append([c if not isinstance(c, str) else Paragraph(c, style)
                     for c in row])
    t = Table(data, colWidths=widths, repeatRows=1 if header else 0)
    st = [('GRID', (0, 0), (-1, -1), 0.5, GRID),
          ('VALIGN', (0, 0), (-1, -1), 'TOP'),
          ('LEFTPADDING', (0, 0), (-1, -1), 5),
          ('RIGHTPADDING', (0, 0), (-1, -1), 5),
          ('TOPPADDING', (0, 0), (-1, -1), 3),
          ('BOTTOMPADDING', (0, 0), (-1, -1), 4)]
    if header:
        st.append(('BACKGROUND', (0, 0), (-1, 0), NAVY))
    if zebra:
        for r in range(1 if header else 0, len(rows)):
            if r % 2 == 0:
                st.append(('BACKGROUND', (0, r), (-1, r), LIGHT))
    t.setStyle(TableStyle(st))
    return t


# --------------------------------------------------- component extraction
VIEWS = ROOT / 'lib' / 'views'
CATEGORIES = {
    'Layout & structure': [
        'Scaffold', 'AppBar', 'SafeArea', 'Center', 'Column', 'Row', 'Stack',
        'Positioned', 'Expanded', 'Padding', 'SizedBox', 'Container',
        'ListView', 'GridView', 'SingleChildScrollView', 'ColoredBox',
        'ClipRRect', 'KeyedSubtree', 'Wrap', 'Spacer', 'Align', 'Flexible'],
    'Material 3 components': [
        'NavigationBar', 'NavigationDestination', 'Card', 'ListTile',
        'ElevatedButton', 'OutlinedButton', 'TextButton', 'IconButton',
        'TextField', 'DropdownButtonFormField', 'DropdownMenuItem',
        'CircleAvatar', 'Dialog', 'SnackBar', 'LinearProgressIndicator',
        'CircularProgressIndicator', 'Material', 'InkWell',
        'GestureDetector', 'Icon', 'Image', 'Text'],
    'Animation': [
        'AnimatedSwitcher', 'AnimatedContainer', 'AnimatedOpacity',
        'AnimatedBuilder', 'TweenAnimationBuilder', 'FadeTransition',
        'SlideTransition', 'ScaleTransition', 'Transform', 'Opacity'],
    'Reactive builders': ['ValueListenableBuilder', 'ListenableBuilder'],
    'Decoration & styling (from theme)': [
        'BoxDecoration', 'LinearGradient', 'BoxShadow', 'RoundedRectangleBorder',
        'CircleBorder', 'InputDecoration'],
}
CUSTOM = {}  # class name -> file
for f in VIEWS.rglob('*.dart'):
    for m in re.finditer(r'class (_?\w+) extends (StatelessWidget|StatefulWidget)',
                         f.read_text(encoding='utf-8')):
        CUSTOM[m.group(1)] = f


def used_names(path):
    src = path.read_text(encoding='utf-8')
    src = re.sub(r'^\s*import .*$', '', src, flags=re.M)
    return set(re.findall(r'\b(_?[A-Z]\w*)(?:<[^>()]*>)?(?:\.[a-z]\w*)?\(',
                          src))


def components(files):
    names = set()
    own = {CUSTOM_KEY for CUSTOM_KEY, p in CUSTOM.items() if p in files}
    for f in files:
        names |= used_names(f)
    out = []
    for cat, members in CATEGORIES.items():
        hit = [m for m in members if m in names]
        if hit:
            out.append((cat, hit))
    custom = sorted(n for n in names
                    if n in CUSTOM and n not in own
                    and not n.endswith('Screen') and n != 'LoginSuccessDialog')
    private = sorted(n for n in own if n.startswith('_'))
    if custom or private:
        out.append(('Project widgets', custom + private))
    return out


def v(*parts):
    return [VIEWS / p for p in parts]


# ---------------------------------------------------------- screen catalogue
SCREENS = [
    dict(no=1, name='Login', files=v('auth/login_screen.dart'),
         desc='Entry screen when no user is saved. Logo, e-mail and password '
              'fields (show/hide toggle), a live password-rule checklist, '
              'LOGIN button, "Continue with Google" and a link to Sign Up. '
              'The theme toggle sits in the top-right corner and the faded '
              'logo forms the background.',
         shots=[('01_login', 'Login')]),
    dict(no=2, name='Sign Up', files=v('auth/signup_screen.dart'),
         desc='Registration form: full name, e-mail, password and confirm '
              'password with the same rule checklist, SIGN UP button, Google '
              'sign-up and a link back to Login.',
         shots=[('02_signup', 'Sign Up')]),
    dict(no=3, name='Login Success dialog',
         files=v('auth/login_success_dialog.dart'),
         desc='Modal dialog shown after a successful login: an elastic '
              'scale-in check mark that closes itself after 1.3 s and then '
              'opens the main navigation.',
         shots=[('03_login_success', 'Login Success dialog')]),
    dict(no=4, name='Home (main navigation shell)',
         files=v('home/main_navigation_screen.dart', 'home/home_screen.dart'),
         desc='MainNavigationScreen hosts the four tabs (Home, Game, '
              'Leaderboard, Results) in a Material 3 NavigationBar with an '
              'animated slide/fade between tabs. The Home tab shows the '
              'greeting and avatar, a Daily Challenge banner with PLAY NOW, '
              'the current-streak card and a 2-column grid of game modes '
              '(Solo, Pass & Play, Challenge a Friend, Custom Pack). The app '
              'bar holds the theme toggle and Log out.',
         shots=[('04_home', 'Home tab')]),
    dict(no=5, name='Game tab', files=v('game/game_tab_screen.dart'),
         desc='List of game modes (Solo, Pass & Play, Multiplayer, Daily '
              'Challenge) as cards that fade and slide in one after another; '
              'tapping a card opens Game Setup for that mode.',
         shots=[('05_game_tab', 'Game tab')]),
    dict(no=6, name='Game Setup', files=v('game/game_setup_screen.dart'),
         desc='Category drop-down (loaded through CategoryRepository from the '
              'Open Trivia DB API, with a Retry state), difficulty selector '
              '(Easy / Medium / Hard), number-of-questions drop-down and START '
              'GAME. In Pass & Play mode a "Player names" section with 2-4 '
              'numbered name fields and Add Player is shown.',
         shots=[('06_game_setup_solo', 'Game Setup - Solo'),
                ('07_game_setup_pass_and_play', 'Game Setup - Pass & Play')]),
    dict(no=7, name='Game Mode (ready screen)',
         files=v('game/game_mode_screen.dart'),
         desc='Summary of the chosen options (category, difficulty, number of '
              'questions, players) before the game starts. The START GAME '
              'button changes to "GENERATING QUESTIONS..." with a progress '
              'indicator while the questions load.',
         shots=[('08_game_mode', 'Game Mode (ready)')]),
    dict(no=8, name='Question & Results',
         files=v('game/question_screen.dart'),
         desc='Question counter, score chip, progress bar, a 20-second '
              'countdown chip with its own bar, the question card and four '
              'lettered answer options (A-D). After answering, the options are '
              'coloured green/red with a feedback message. Lifelines 50/50 '
              '(removes two wrong answers) and Skip sit below. When the last '
              'question is answered the same screen shows "Quiz Completed!" '
              'with the final score and BACK TO HOME.',
         shots=[('09_question', 'Question'),
                ('10_question_answered', 'Question - answered'),
                ('11_question_result', 'Quiz completed (final score)')]),
    dict(no=9, name='Leaderboard',
         files=v('leaderboard/leaderboard_screen.dart',
                 'leaderboard/leaderboard_ranking_screen.dart'),
         desc='Empty state until somebody has played. With players it shows '
              'an animated podium for the top three (gold / silver / bronze '
              'bars that grow in) and an "Other players" list; the current '
              'player is marked "(me)".',
         shots=[('12_leaderboard_empty', 'Leaderboard - empty state'),
                ('14_leaderboard_ranking', 'Leaderboard - ranking')]),
    dict(no=10, name='Results / Match history',
         files=v('results/results_screen.dart',
                 'results/results_history_screen.dart'),
         desc='Empty state until the first game. Afterwards a summary banner '
              '(total score, games, best score, accuracy) and the game history '
              'list: each entry shows category, mode, difficulty, correct '
              'answers, date, an accuracy badge and a progress bar.',
         shots=[('13_results_empty', 'Results - empty state'),
                ('15_results_history', 'Results - match history')]),
]
SHARED = dict(name='Shared widgets', files=v(
    'widgets/auth_background.dart', 'widgets/auth_card.dart',
    'widgets/google_sign_in_button.dart', 'widgets/password_rules_hint.dart',
    'widgets/theme_toggle_button.dart'))


# ---------------------------------------------------------- page decoration
def on_page(canvas, doc):
    canvas.saveState()
    w, h = A4
    canvas.setStrokeColor(NAVY)
    canvas.setLineWidth(0.8)
    canvas.line(2 * cm, h - 1.45 * cm, w - 2 * cm, h - 1.45 * cm)
    canvas.setFont('Body', 8.5)
    canvas.setFillColor(colors.HexColor('#555555'))
    canvas.drawString(2 * cm, h - 1.25 * cm,
                      'CSE 431 & CSE 442 - Mobile Programming - Fall 2026')
    canvas.drawRightString(w - 2 * cm, h - 1.25 * cm,
                           'QUIZ ARENA - Milestone 1 Report')
    canvas.line(2 * cm, 1.45 * cm, w - 2 * cm, 1.45 * cm)
    canvas.drawCentredString(w / 2, 1.0 * cm, f'Page {doc.page}')
    canvas.restoreState()


def on_cover(canvas, doc):
    canvas.saveState()
    w, h = A4
    canvas.setFillColor(NAVY)
    canvas.rect(0, h - 0.9 * cm, w, 0.9 * cm, stroke=0, fill=1)
    canvas.setFillColor(ORANGE)
    canvas.rect(0, 0, w, 0.5 * cm, stroke=0, fill=1)
    canvas.restoreState()


# ---------------------------------------------------------------- content
story = []

# Cover
logo = ROOT / 'assets' / 'quiz_arena_logo.jpg'
story += [
    Spacer(1, 0.6 * cm),
    P('<i>AIN SHAMS UNIVERSITY - FACULTY OF ENGINEERING</i>',
      ParagraphStyle('c1', parent=body, alignment=TA_CENTER, fontSize=11)),
    P('<b>International Credit Hours Engineering Programs - iCHEP</b>',
      ParagraphStyle('c2', parent=body, alignment=TA_CENTER, fontSize=11)),
    Spacer(1, 0.4 * cm),
    P('CSE 431 &amp; CSE 442 - Mobile Programming - Fall 2026',
      ParagraphStyle('c3', parent=h1, alignment=TA_CENTER, fontSize=15)),
    Spacer(1, 0.5 * cm),
]
if logo.exists():
    story.append(Image(str(logo), width=6.5 * cm, height=6.5 * cm * 0.5,
                       kind='proportional'))
story += [
    Spacer(1, 0.4 * cm),
    P('QUIZ ARENA', ParagraphStyle('t', parent=h1, alignment=TA_CENTER,
                                   fontSize=30, leading=34,
                                   textColor=ORANGE)),
    P('<i>Trivia Challenge Platform</i> - Major Task, Option 2',
      ParagraphStyle('t2', parent=body, alignment=TA_CENTER, fontSize=13)),
    Spacer(1, 0.6 * cm),
    P('Milestone 1 Report',
      ParagraphStyle('t3', parent=h1, alignment=TA_CENTER, fontSize=20,
                     leading=24)),
    P('Full layout of the app design (Dart) - Requirement #1: UI Layout<br/>'
      'Light &amp; dark themes, phone and tablet layouts',
      ParagraphStyle('t4', parent=body, alignment=TA_CENTER, fontSize=11.5,
                     leading=15)),
    Spacer(1, 0.8 * cm),
]
info_rows = [['Group', TEAM.get('group') or '']]
if TEAM.get('instructor'):
    info_rows.append(['Instructor', TEAM['instructor']])
info_rows += [['Repository', TEAM.get('repository', '')],
              ['Date', TEAM.get('date', '')]]
story.append(table(info_rows, [3.5 * cm, 10 * cm], header=False,
                   zebra=False))
story.append(Spacer(1, 0.4 * cm))
mrows = [['#', 'Team member', 'Student ID']]
for i, m in enumerate(TEAM['members'], 1):
    mrows.append([str(i), m['name'], m.get('id', '')])
story.append(table(mrows, [1 * cm, 8.5 * cm, 4 * cm]))
story.append(PageBreak())

# Contents
story += [P('Contents', h1)]
toc = [
    '1. Introduction and Milestone 1 scope',
    '2. Design system: Material 3 light and dark themes',
    '3. Responsive layouts: phone and tablet',
    '4. Screens and navigation map',
    '5. Components used in each layout',
    '6. Screenshots of all pages (light / dark, phone / tablet)',
    '7. Requirement #1 progress and remaining work',
    'Appendix A. Dart source code of the UI layer',
]
story += bullets(toc)
story.append(PageBreak())

# 1. Introduction
story += [
    P('1. Introduction and Milestone 1 scope', h1),
    P('QUIZ ARENA is a Flutter trivia game. Players pick a category and '
      'difficulty and answer timed multiple-choice questions, earning points '
      'and streaks. It supports solo play, pass-and-play on one phone, '
      'friend challenges, leaderboards and custom question packs, and keeps '
      'working offline.'),
    P('Milestone 1 covers Requirement #1 (UI Layout). This report contains:'),
]
story += bullets([
    'the Dart code of the UI layer (Appendix A),',
    'screenshots of every page in both the light and the dark theme, on a '
    'phone (portrait) and on a tablet (landscape),',
    'the list of Flutter components used in each layout (Section 5).',
])
story += [
    P('All screenshots were rendered from the app\'s own widget code with '
      '<font face="Mono">flutter test tool/ms1_screenshots_test.dart</font>, '
      'using the app\'s themes. Network, Firebase and SQLite repositories '
      'were replaced by small in-memory fakes so that every page could be '
      'shown with sample data. Phone canvas: 392 x 850 dp; tablet canvas: '
      '1280 x 800 dp (landscape).'),
    P('Architecture of the UI layer', h2),
    P('The project follows MVVM: <b>views</b> (lib/views) &rarr; '
      '<b>view-models</b> (lib/viewmodels, Provider ChangeNotifiers) &rarr; '
      '<b>repositories</b> (lib/data/repositories) &rarr; data sources '
      '(Open Trivia DB through Dio, Firebase, SQLite). The views folder is '
      'grouped by feature:'),
    table([
        ['Folder', 'Contents'],
        ['views/auth', 'Login, Sign Up, Login Success dialog'],
        ['views/home', 'MainNavigationScreen (bottom navigation shell), '
                       'HomeScreen'],
        ['views/game', 'GameTabScreen, GameSetupScreen, GameModeScreen, '
                       'QuestionScreen'],
        ['views/leaderboard', 'LeaderboardScreen, LeaderboardRankingScreen'],
        ['views/results', 'ResultsScreen, ResultsHistoryScreen'],
        ['views/widgets', 'Shared widgets: AuthBackground, AuthCard, '
                          'GoogleSignInButton, PasswordRulesHint, '
                          'ThemeToggleButton'],
        ['core/theme', 'AppTheme (light / dark ThemeData) and themeNotifier'],
    ], [4 * cm, 13 * cm]),
    PageBreak(),
]

# 2. Design system
story += [
    P('2. Design system: Material 3 light and dark themes', h1),
    P('Both themes are defined in <font face="Mono">lib/core/theme/'
      'app_theme.dart</font> with <font face="Mono">useMaterial3: true</font> '
      'and a colour scheme generated from a purple seed colour with '
      '<font face="Mono">ColorScheme.fromSeed</font>. Widgets read colours '
      'from <font face="Mono">Theme.of(context).colorScheme</font>. '
      '<font face="Mono">MaterialApp</font> receives both themes and a '
      '<font face="Mono">themeMode</font> taken from the global '
      '<font face="Mono">themeNotifier</font>; the '
      '<font face="Mono">ThemeToggleButton</font> (sun / moon icon in every '
      'app bar and on the auth screens) switches it, and the change is '
      'animated over 350 ms.'),
    table([
        ['Token', 'Light theme', 'Dark theme'],
        ['Seed colour', '#7040C8', '#9B72F2'],
        ['Scaffold background', '#F3F1F8', '#101322'],
        ['Surface', '#F7F5FC', '#1B1E30'],
        ['App bar', '#F3F1F8, dark text, no elevation, centred title',
         '#1B1E30, white text, no elevation, centred title'],
        ['Text fields', 'Filled white, 12 dp radius, #E0DCE8 border, '
                        'primary 1.6 dp focus border',
         'Filled #292D42, 12 dp radius, no border, primary 1.6 dp focus '
         'border'],
        ['Snack bars', 'Floating', 'Floating'],
        ['Default mode', '-', 'Dark (initial value of themeNotifier)'],
    ], [4 * cm, 6.5 * cm, 6.5 * cm]),
    Spacer(1, 0.3 * cm),
    P('Theme toggle', h2),
    P('Section 6 shows every page in both themes. The same widget tree is '
      'used for both; only the ThemeData changes.'),
]
pair = []
for m in ('light', 'dark'):
    p = SHOTS / f'04_home_phone_{m}.png'
    if p.exists():
        pair.append(Image(str(p), width=5.2 * cm, height=5.2 * cm * 850 / 392))
if pair:
    t = Table([pair, [P('Home - light theme', caption),
                      P('Home - dark theme', caption)]],
              colWidths=[6 * cm, 6 * cm])
    story.append(t)
story.append(PageBreak())

# 3. Responsive
story += [
    P('3. Responsive layouts: phone and tablet', h1),
    P('Every page was rendered on two canvases: a phone in portrait '
      '(392 x 850 dp) and a tablet in landscape (1280 x 800 dp). Scrollable '
      'pages use ListView / SingleChildScrollView so that content is '
      'reachable on short landscape screens, and the auth card, setup '
      'controls and lists stretch to the available width.'),
    P('The game state of the Question screen (current question, score, '
      'remaining time, used lifelines) is kept in the State object of a '
      'StatefulWidget, so it is not lost when the device is rotated: Flutter '
      'rebuilds the same element with the new size instead of recreating it.'),
    P('Width-specific layouts (for example a 2 x 2 grid of answer options '
      'and side-by-side panes on tablets) are listed as remaining work in '
      'Section 7.'),
    PageBreak(),
]

# 4. Screens and navigation map
story += [P('4. Screens and navigation map', h1)]
rows = [['#', 'Screen', 'Dart file(s)', 'Purpose']]
for s in SCREENS:
    rows.append([str(s['no']), f"<b>{s['name']}</b>",
                 '<br/>'.join(str(f.relative_to(ROOT / 'lib')).replace('\\', '/')
                              for f in s['files']),
                 s['desc']])
story.append(table(rows, [0.7 * cm, 3 * cm, 4.6 * cm, 8.7 * cm]))
story.append(Spacer(1, 0.4 * cm))


def nav_map():
    d = Drawing(17 * cm, 9.3 * cm)
    boxes = {}

    def box(key, x, y, label, w=3.1 * cm, h=1.05 * cm, fill=LIGHT):
        d.add(Rect(x, y, w, h, rx=6, ry=6, fillColor=fill, strokeColor=NAVY,
                   strokeWidth=0.8))
        lines = label.split('\n')
        for i, line in enumerate(lines):
            d.add(String(x + w / 2, y + h / 2 + 3 - i * 10 + (len(lines) - 1) * 5,
                         line, fontName='Body-Bold', fontSize=8.5,
                         textAnchor='middle', fillColor=NAVY))
        boxes[key] = (x, y, w, h)

    def arrow(a, b, side_a='r', side_b='l'):
        ax, ay, aw, ah = boxes[a]
        bx, by, bw, bh = boxes[b]
        pts = {'r': lambda x, y, w, h: (x + w, y + h / 2),
               'l': lambda x, y, w, h: (x, y + h / 2),
               't': lambda x, y, w, h: (x + w / 2, y + h),
               'b': lambda x, y, w, h: (x + w / 2, y)}
        x1, y1 = pts[side_a](ax, ay, aw, ah)
        x2, y2 = pts[side_b](bx, by, bw, bh)
        d.add(Line(x1, y1, x2, y2, strokeColor=ORANGE, strokeWidth=1.1))
        import math
        ang = math.atan2(y2 - y1, x2 - x1)
        s = 5
        d.add(Polygon([x2, y2,
                       x2 - s * math.cos(ang - 0.4), y2 - s * math.sin(ang - 0.4),
                       x2 - s * math.cos(ang + 0.4), y2 - s * math.sin(ang + 0.4)],
                      fillColor=ORANGE, strokeColor=ORANGE))

    W = 3.1 * cm
    box('signup', 0, 7.9 * cm, 'Sign Up')
    box('login', 0, 5.9 * cm, 'Login')
    box('dialog', 0, 3.9 * cm, 'Login Success\ndialog')
    box('shell', 4.4 * cm, 3.9 * cm, 'Main Navigation\n(bottom bar)',
        fill=colors.HexColor('#FCE9DA'))
    box('home', 4.4 * cm, 7.9 * cm, 'Home tab')
    box('game', 8.6 * cm, 7.9 * cm, 'Game tab')
    box('lb', 4.4 * cm, 1.9 * cm, 'Leaderboard tab')
    box('res', 4.4 * cm, 0, 'Results tab')
    box('setup', 8.6 * cm, 5.9 * cm, 'Game Setup')
    box('mode', 8.6 * cm, 3.9 * cm, 'Game Mode\n(ready)')
    box('q', 12.8 * cm, 3.9 * cm, 'Question')
    box('done', 12.8 * cm, 1.9 * cm, 'Quiz Completed\n(score)')
    arrow('login', 'signup', 't', 'b')
    arrow('login', 'dialog', 'b', 't')
    arrow('dialog', 'shell')
    arrow('shell', 'home', 't', 'b')
    arrow('shell', 'lb', 'b', 't')
    arrow('lb', 'res', 'b', 't')
    arrow('home', 'game')
    arrow('home', 'setup', 'r', 'l')
    arrow('game', 'setup', 'b', 't')
    arrow('setup', 'mode', 'b', 't')
    arrow('mode', 'q')
    arrow('q', 'done', 'b', 't')
    arrow('done', 'shell', 'l', 'r')
    return d


story += [KeepTogether([P('Navigation map', h2), nav_map(),
                        P('Arrows show the Navigator routes between pages. '
                          'Home, Game, Leaderboard and Results are tabs of '
                          'the same bottom navigation bar; Home and Game both '
                          'open Game Setup for the chosen mode.', small)]),
          PageBreak()]

# 5. Components
story += [P('5. Components used in each layout', h1),
          P('Extracted from the Dart source of each page. "Project widgets" '
            'are the reusable widgets defined in lib/views/widgets and private '
            'helper widgets defined inside the page file.')]
for s in SCREENS + [SHARED]:
    rows = [['Category', 'Components']]
    for cat, names in components(s['files']):
        rows.append([f'<b>{cat}</b>', ', '.join(names)])
    title = (f"{s['no']}. {s['name']}" if 'no' in s else s['name'])
    story.append(KeepTogether([P(title, h3),
                               table(rows, [4.3 * cm, 12.7 * cm])]))
story.append(PageBreak())

# 6. Screenshots
story += [P('6. Screenshots of all pages', h1),
          P('Each page shows the phone layout (portrait) and the tablet '
            'layout (landscape), each in the light and the dark theme.')]
first = True
for s in SCREENS:
    for sid, label in s['shots']:
        if not first:
            story.append(PageBreak())
        first = False
        story.append(P(f"6.{s['no']} {label}", h2))
        pw = 6.3 * cm
        ph = pw * 850 / 392
        row1 = [Image(str(SHOTS / f'{sid}_phone_{m}.png'), width=pw, height=ph)
                for m in ('light', 'dark')]
        tw = 8.3 * cm
        th = tw * 800 / 1280
        row2 = [Image(str(SHOTS / f'{sid}_tablet_{m}.png'), width=tw,
                      height=th) for m in ('light', 'dark')]
        t = Table([row1, [P('Phone - light', caption), P('Phone - dark', caption)],
                   row2, [P('Tablet (landscape) - light', caption),
                          P('Tablet (landscape) - dark', caption)]],
                  colWidths=[8.5 * cm, 8.5 * cm])
        t.setStyle(TableStyle([('ALIGN', (0, 0), (-1, -1), 'CENTER'),
                               ('VALIGN', (0, 0), (-1, -1), 'MIDDLE'),
                               ('TOPPADDING', (0, 0), (-1, -1), 2),
                               ('BOTTOMPADDING', (0, 0), (-1, -1), 2)]))
        story.append(t)
story.append(PageBreak())

# 7. Progress
story += [
    P('7. Requirement #1 progress and remaining work', h1),
    P('Status of the Requirement #1 items and the Option 2 screen list at '
      'the time of Milestone 1.'),
    table([
        ['Item', 'Status', 'Notes'],
        ['At least 7 screens', 'Done',
         '10 pages (Section 4) plus the login success dialog.'],
        ['Splash & Authentication', 'Partial',
         'Login, Sign Up and Google sign-in are built. Splash screen with '
         'loading animation, password recovery and guest mode are still to '
         'be added.'],
        ['Home', 'Done (UI)',
         'Daily challenge banner, streak card and game modes are laid out; '
         'the streak value is still static text.'],
        ['Game Setup', 'Done', 'Category from the API, difficulty, number of '
         'questions, 2-4 player names for Pass & Play.'],
        ['Question', 'Done', 'Four options, countdown timer, score, 50/50 and '
         'Skip lifelines.'],
        ['Results & Review', 'Partial',
         'Final score and match history are shown; a per-question review '
         '(chosen vs. correct answer, time taken) is still to be added.'],
        ['Leaderboards & Profile', 'Partial',
         'Ranking podium and list are built; global / weekly tabs, '
         'challenges, accuracy charts, profile and settings are to be '
         'added.'],
        ['Question Packs', 'To do', 'Create / edit / share custom packs.'],
        ['Material 3 light & dark themes', 'Done',
         'AppTheme.light() / AppTheme.dark() with a toggle on every page.'],
        ['Theme choice saved and restored', 'To do',
         'themeNotifier starts in dark mode; the choice is not yet saved.'],
        ['Colours / text styles only from the theme', 'Partial',
         'Most colours come from colorScheme; some accent colours and text '
         'sizes are still set inside widgets and will be moved into the '
         'theme.'],
        ['Phone and tablet / landscape layouts', 'Partial',
         'Pages adapt to the width; tablet-specific layouts (2 x 2 answer '
         'grid, wider multi-column pages) are to be added.'],
        ['Rotation keeps state', 'Done', 'State is held in StatefulWidgets.'],
        ['Voice commands on main screens', 'To do',
         'Planned with Requirement #4 (TTS + speech recognition).'],
    ], [5 * cm, 2.3 * cm, 9.7 * cm]),
    PageBreak(),
]

# Appendix: code
story += [P('Appendix A. Dart source code of the UI layer', h1),
          P('The files below are copied unchanged from the repository '
            '(entry point, app widget, theme and all views). Line numbers are '
            'added for reference.')]
code_files = ([ROOT / 'lib/main.dart', ROOT / 'lib/app.dart']
              + sorted((ROOT / 'lib/core/theme').glob('*.dart'))
              + [f for s in SCREENS for f in s['files']]
              + SHARED['files'])
seen = set()
WRAP = 118
for f in code_files:
    if f in seen:
        continue
    seen.add(f)
    rel = str(f.relative_to(ROOT)).replace('\\', '/')
    lines = f.read_text(encoding='utf-8').rstrip().split('\n')
    out = []
    for n, line in enumerate(lines, 1):
        line = line.replace('\t', '  ')
        first_chunk = True
        while True:
            prefix = f'{n:4d}  ' if first_chunk else '      '
            out.append(prefix + line[:WRAP])
            line = line[WRAP:]
            first_chunk = False
            if not line:
                break
    story.append(P(f'{rel}  ({len(lines)} lines)', file_head))
    # Split into chunks so long files flow across pages.
    for i in range(0, len(out), 60):
        story.append(Preformatted('\n'.join(out[i:i + 60]), code_style))

# ------------------------------------------------------------------ build
doc = BaseDocTemplate(str(OUT), pagesize=A4, leftMargin=2 * cm,
                      rightMargin=2 * cm, topMargin=1.9 * cm,
                      bottomMargin=1.8 * cm,
                      title='QUIZ ARENA - Milestone 1 Report',
                      author=', '.join(m['name'] for m in TEAM['members']),
                      subject='CSE 431 & CSE 442 Mobile Programming - '
                              'Milestone 1 (Requirement #1 UI Layout)')
frame = Frame(doc.leftMargin, doc.bottomMargin, doc.width, doc.height,
              id='f', leftPadding=0, rightPadding=0, topPadding=0,
              bottomPadding=0)
doc.addPageTemplates([PageTemplate('cover', [frame], onPage=on_cover),
                      PageTemplate('normal', [frame], onPage=on_page)])
# switch to the normal template after the cover
from reportlab.platypus.doctemplate import NextPageTemplate  # noqa: E402
story.insert(1, NextPageTemplate('normal'))
doc.build(story)
print('Wrote', OUT)
