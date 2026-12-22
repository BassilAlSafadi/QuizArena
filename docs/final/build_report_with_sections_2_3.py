"""Builds the final report: docs/final/QuizArena_Final_Report.pdf

Run:  python docs/final/build_report.py

Screenshots come from docs/final/screenshots (app/ = emulator, vscode/ =
the editor). Commit explanations come from commits.py. Code excerpts are read
from the source files at build time, the test list from test_results.json and
the version control activity from `git log origin/main`.
"""
import json
import subprocess
import textwrap
from collections import Counter
from pathlib import Path

from reportlab.graphics.shapes import Drawing, Line, Polygon, Rect, String
from reportlab.lib import colors
from reportlab.lib.enums import TA_CENTER
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle
from reportlab.lib.units import cm
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.platypus import (BaseDocTemplate, CondPageBreak, Frame, Image,
                                KeepTogether, PageBreak, PageTemplate,
                                Paragraph, Preformatted, Spacer, Table,
                                TableStyle)
from reportlab.platypus.tableofcontents import TableOfContents

from commits import EXPLANATIONS

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
SHOTS = HERE / 'screenshots'
MS1 = ROOT / 'docs' / 'milestone1' / 'screenshots'
TEAM = json.loads((ROOT / 'docs' / 'milestone1' / 'team.json').read_text(encoding='utf-8'))
TESTS = json.loads((HERE / 'test_results.json').read_text(encoding='utf-8'))
OUT = HERE / 'QuizArena_Final_Report.pdf'

FONTS = Path('C:/Windows/Fonts')
for name, file in [('Body', 'calibri.ttf'), ('Body-Bold', 'calibrib.ttf'),
                   ('Body-Italic', 'calibrii.ttf'), ('Mono', 'consola.ttf')]:
    pdfmetrics.registerFont(TTFont(name, str(FONTS / file)))
pdfmetrics.registerFontFamily('Body', normal='Body', bold='Body-Bold',
                              italic='Body-Italic', boldItalic='Body-Bold')

NAVY = colors.HexColor('#1F3864')
ORANGE = colors.HexColor('#E36C0A')
LIGHT = colors.HexColor('#EEF1F8')
GRID = colors.HexColor('#B4BCD0')
TODO = colors.HexColor('#FFF2B3')
WIDTH = A4[0] - 4 * cm

body = ParagraphStyle('body', fontName='Body', fontSize=10.5, leading=14, spaceAfter=6)
cell = ParagraphStyle('cell', parent=body, fontSize=9, leading=11.5, spaceAfter=0)
head = ParagraphStyle('head', parent=cell, fontName='Body-Bold', textColor=colors.white)
h1 = ParagraphStyle('h1', parent=body, fontName='Body-Bold', fontSize=17, leading=21,
                    textColor=NAVY, spaceBefore=12, spaceAfter=10)
h2 = ParagraphStyle('h2', parent=body, fontName='Body-Bold', fontSize=12.5, leading=16,
                    textColor=ORANGE, spaceBefore=10, spaceAfter=5)
h3 = ParagraphStyle('h3', parent=body, fontName='Body-Bold', fontSize=11, leading=14,
                    textColor=NAVY, spaceBefore=6, spaceAfter=3)
caption = ParagraphStyle('cap', parent=body, fontName='Body-Italic', fontSize=9,
                         leading=11, alignment=TA_CENTER, spaceAfter=0,
                         textColor=colors.HexColor('#444444'))
source = ParagraphStyle('source', parent=caption, alignment=0, spaceBefore=4, spaceAfter=7)
bullet = ParagraphStyle('bullet', parent=body, leftIndent=14, bulletIndent=4, spaceAfter=3)
code = ParagraphStyle('code', fontName='Mono', fontSize=7.4, leading=9.2,
                      backColor=LIGHT, borderPadding=6, spaceBefore=6, spaceAfter=10)
todo = ParagraphStyle('todo', parent=body, backColor=TODO, borderPadding=8,
                      spaceBefore=10, spaceAfter=14)
title = ParagraphStyle('title', parent=body, fontName='Body-Bold', fontSize=26,
                       leading=32, textColor=NAVY, alignment=TA_CENTER)


def P(text, style=body):
    return Paragraph(text, style)


def bullets(*items):
    return [Paragraph(i, bullet, bulletText='•') for i in items]


def steps(*items):
    return [Paragraph(t, bullet, bulletText=f'{n}.') for n, t in enumerate(items, 1)]


def sub(text):
    return [CondPageBreak(4 * cm), P(text, h2)]


def minor(text):
    return [CondPageBreak(3 * cm), P(text, h3)]


def placeholder(text):
    return P(f'<b>TO BE ADDED BY THE TEAM:</b> {text}', todo)


def table(rows, widths):
    data = [[P(str(c), head if r == 0 else cell) for c in row]
            for r, row in enumerate(rows)]
    t = Table(data, colWidths=[w * cm for w in widths], repeatRows=1)
    t.setStyle(TableStyle([
        ('BACKGROUND', (0, 0), (-1, 0), NAVY),
        ('GRID', (0, 0), (-1, -1), 0.5, GRID),
        ('ROWBACKGROUNDS', (0, 1), (-1, -1), [colors.white, LIGHT]),
        ('VALIGN', (0, 0), (-1, -1), 'TOP'),
        ('TOPPADDING', (0, 0), (-1, -1), 3), ('BOTTOMPADDING', (0, 0), (-1, -1), 4),
    ]))
    return [t, Spacer(1, 10)]


def status(rows):
    """Requirement checklist: (what the brief asks, status, note)."""
    return table([['Requirement in the brief', 'Status', 'Where / note']] + rows,
                 [6, 1.8, 9.2])


def excerpt(path, start, end=None, lines=None):
    """Source lines from the first line containing [start] to the next line
    containing [end] (or [lines] lines). Fails the build if not found."""
    src = (ROOT / path).read_text(encoding='utf-8-sig').splitlines()
    first = next((i for i, l in enumerate(src) if start in l), None)
    if first is None:
        raise SystemExit(f'{path}: start not found: {start}')
    if lines:
        last = first + lines - 1
    else:
        last = next((i for i in range(first, len(src)) if end in src[i]), None)
        if last is None:
            raise SystemExit(f'{path}: end not found: {end}')
    text = textwrap.dedent('\n'.join(src[first:last + 1]))
    wrapped = []
    for line in text.splitlines():
        indent = ' ' * (len(line) - len(line.lstrip()) + 4)
        wrapped += textwrap.wrap(line, 108, subsequent_indent=indent,
                                 drop_whitespace=True, replace_whitespace=False) or ['']
    block = [Preformatted('\n'.join(wrapped), code),
             P(f'{path}, lines {first + 1}–{last + 1}', source)]
    if len(wrapped) <= 45:  # short excerpts stay on one page
        return [KeepTogether(block)]
    return [CondPageBreak(4 * cm)] + block


figure_no = [0]


def figures(items, per_row=3, height=9.4):
    """items: (path, caption). Images keep their aspect ratio."""
    out = []
    col = WIDTH / per_row
    for start in range(0, len(items), per_row):
        images, captions = [], []
        for path, text in items[start:start + per_row]:
            img = Image(str(path))
            scale = min((col - 8) / img.imageWidth, height * cm / img.imageHeight)
            img.drawWidth, img.drawHeight = img.imageWidth * scale, img.imageHeight * scale
            figure_no[0] += 1
            images.append(img)
            captions.append(P(f'Figure {figure_no[0]}. {text}', caption))
        pad = per_row - len(images)
        t = Table([images + [''] * pad, captions + [''] * pad], colWidths=[col] * per_row)
        t.setStyle(TableStyle([('ALIGN', (0, 0), (-1, -1), 'CENTER'),
                               ('VALIGN', (0, 0), (-1, -1), 'TOP'),
                               ('LEFTPADDING', (0, 0), (-1, -1), 3),
                               ('RIGHTPADDING', (0, 0), (-1, -1), 3)]))
        out += [KeepTogether([t, Spacer(1, 10)])]
    return out


def shot(name, text):
    return (SHOTS / f'{name}.png', text)


def app(name, text):
    return (SHOTS / 'app' / f'{name}.png', text)


def vscode(name, text, *notes):
    """A VS Code screenshot followed by an explanation of its lines."""
    out = [CondPageBreak(12 * cm)]
    out += figures([(SHOTS / 'vscode' / f'{name}.png', f'VS Code: {text}')],
                   per_row=1, height=13.2)
    return out + bullets(*notes)


def flow(items):
    """Vertical flow chart: list of (title, detail)."""
    step, box = 42, 30
    d = Drawing(WIDTH, step * len(items))
    y = step * len(items) - box - 4
    for i, (name, text) in enumerate(items):
        d.add(Rect(20, y, WIDTH - 40, box, fillColor=LIGHT, strokeColor=NAVY, rx=5, ry=5))
        d.add(String(32, y + 11, name, fontName='Body-Bold', fontSize=10, fillColor=NAVY))
        d.add(String(160, y + 11, text, fontName='Body', fontSize=9))
        if i < len(items) - 1:
            x = WIDTH / 2
            d.add(Line(x, y, x, y - 7, strokeColor=ORANGE, strokeWidth=1.5))
            d.add(Polygon([x - 4, y - 6, x + 4, y - 6, x, y - 12],
                          fillColor=ORANGE, strokeColor=ORANGE))
        y -= step
    return [d, Spacer(1, 10)]


class Report(BaseDocTemplate):
    def afterFlowable(self, flowable):
        if isinstance(flowable, Paragraph) and flowable.style.name in ('h1', 'h2'):
            level = 0 if flowable.style.name == 'h1' else 1
            key = f'k{id(flowable)}'
            self.canv.bookmarkPage(key)
            self.canv.addOutlineEntry(flowable.getPlainText(), key, level, closed=level == 0)
            self.notify('TOCEntry', (level, flowable.getPlainText(), self.page, key))


def footer(canvas, doc):
    canvas.saveState()
    canvas.setFont('Body', 8.5)
    canvas.setFillColor(colors.HexColor('#666666'))
    canvas.drawString(2 * cm, 1.1 * cm, 'Quiz Arena – Final Report')
    canvas.drawRightString(A4[0] - 2 * cm, 1.1 * cm, str(doc.page))
    canvas.restoreState()


def section(text):
    return [PageBreak(), P(text, h1)]


def git(*args):
    return subprocess.run(['git', *args], cwd=ROOT, capture_output=True, text=True,
                          encoding='utf-8', check=True).stdout


# Git author names -> team members (merge commit included).
AUTHORS = {
    'Seif eldin Elhusseiny awad': 'Seif Elhusseiny',
    'Solly2005': 'Bassil Adnan Al Safadi',
    'Bassil Al Safadi': 'Bassil Adnan Al Safadi',
    'omarsaher': 'Omar Saher',
    'Ahmed khalil': 'Ahmed Khalil',
    'Ali k': 'Ali Khaled Elemam',
}
LOG = [line.split('|', 3) for line in
       git('log', '--reverse', '--date=short', '--pretty=%h|%ad|%an|%s',
           'origin/main').splitlines()]
COMMITS = [(h, d, AUTHORS.get(a, a), s) for h, d, a, s in LOG]
missing = [h for h, *_ in COMMITS if h not in EXPLANATIONS]
if missing:
    raise SystemExit(f'commits.py has no explanation for {missing}')


def safe(text):
    return text.replace('&', '&amp;').replace('<', '&lt;').replace('>', '&gt;')


story = []

# ------------------------------------------------------------- cover
logo = Image(str(HERE / 'faculty_logo.png'))
logo.drawWidth, logo.drawHeight = 8 * cm, 8 * cm * logo.imageHeight / logo.imageWidth
story += [Spacer(1, 2 * cm), logo, Spacer(1, 1.6 * cm),
          P('Quiz Arena', title),
          P('Final Project Report', ParagraphStyle('sub', parent=caption, fontSize=13, leading=18)),
          P('CSE 431 / CSE 442 Mobile Programming, Fall 2026',
            ParagraphStyle('sub2', parent=caption, fontSize=11, leading=16)),
          Spacer(1, 1.6 * cm)]
names = Table([['Name', 'ID']] + [[m['name'], m['id']] for m in TEAM['members']],
              colWidths=[8 * cm, 4 * cm])
names.setStyle(TableStyle([
    ('FONTNAME', (0, 0), (-1, -1), 'Body'), ('FONTNAME', (0, 0), (-1, 0), 'Body-Bold'),
    ('FONTSIZE', (0, 0), (-1, -1), 13), ('LEADING', (0, 0), (-1, -1), 18),
    ('TEXTCOLOR', (0, 0), (-1, 0), colors.white), ('BACKGROUND', (0, 0), (-1, 0), NAVY),
    ('GRID', (0, 0), (-1, -1), 0.5, GRID), ('ALIGN', (1, 0), (1, -1), 'CENTER'),
    ('TOPPADDING', (0, 0), (-1, -1), 5), ('BOTTOMPADDING', (0, 0), (-1, -1), 7),
]))
story += [names, PageBreak()]

# ------------------------------------------------------------- contents
toc = TableOfContents()
toc.levelStyles = [
    ParagraphStyle('toc0', parent=body, fontName='Body-Bold', fontSize=10.5,
                   leading=13.5, spaceBefore=3, spaceAfter=0),
    ParagraphStyle('toc1', parent=body, fontSize=9, leading=11, leftIndent=16,
                   spaceAfter=0),
]
story += [P('Contents', ParagraphStyle('contents', parent=h1)), toc]

# ============================================================= 1
story += section('1. Introduction')
story += [P('Quiz Arena is a trivia challenge application for Android, written in Flutter. '
            'A player signs in with email and password or with Google, or continues as a '
            'guest, chooses a mode, a category, a difficulty and a number of questions, and '
            'answers timed multiple-choice questions by touch or by voice. Questions are '
            'generated by Google Gemini, with Open Trivia DB and a local question bank as '
            'fallbacks. Games are stored on the device first and uploaded to Cloud Firestore.'),
          P(f'Source repository: {TEAM["repository"]}')]
story += table([['Area', 'Technology'],
                ['UI and state', 'Flutter (Material 3, light and dark themes), Provider, MVVM'],
                ['Networking', 'Dio with five interceptors, connectivity_plus'],
                ['Question sources', 'Gemini API, Open Trivia DB, custom question packs'],
                ['Cloud', 'Firebase Authentication, Cloud Firestore, Google Sign-In'],
                ['Local data', 'SQLCipher (sqflite_sqlcipher), flutter_secure_storage'],
                ['Device features', 'flutter_tts, speech_to_text, local notifications']],
               [4, 13])
story += sub('1.1 How to build and run')
story += [P('The project needs Flutter 3.50 or newer (the dependency <font face="Mono">timezone '
            '0.11.2</font> requires Dart 3.10). The Gemini key is kept in '
            '<font face="Mono">env/dev.json</font>, which is not committed.'),
          Preformatted('flutter pub get\n'
                       'cp env/dev.example.json env/dev.json      # add the Gemini API key\n'
                       'flutter run --dart-define-from-file=env/dev.json\n'
                       'flutter analyze\n'
                       'flutter test\n'
                       'flutter test integration_test -d emulator-5554', code)]
story += sub('1.2 User guide')
story += steps(
    '<b>Open the app.</b> A splash screen is shown while the services start.',
    '<b>Sign in.</b> Create an account (nickname of 3 to 15 characters, email, password), use '
    'the Google button, or press <b>Continue as guest</b>. <b>Forgot password?</b> sends a '
    'reset e-mail. The session is remembered at the next launch.',
    '<b>Choose a mode</b> on the Home tab or the Game tab: Solo, Pass &amp; Play, Challenge a '
    'Friend, Custom Pack or the Daily Challenge.',
    '<b>Set up the game.</b> Pick a category, a difficulty and 5 to 50 questions. In Pass '
    '&amp; Play also enter two to four player names; the players take turns.',
    '<b>Press Start Game</b> on the setup screen and again on the summary screen.',
    '<b>Answer</b> by tapping an option or by saying its letter or text. Each question has '
    '20 seconds, counted from the end of the spoken question. 50/50 and Skip can each be '
    'used once per player.',
    '<b>Finish.</b> The score and a review of every answer are shown. The game appears on the '
    'Results tab, where it can be opened again.',
    '<b>Other controls.</b> The sun or moon icon changes the theme, the microphone icon on '
    'the main screens takes a spoken command ("leaderboard", "solo", "dark mode"), and the '
    'Profile tab holds statistics, the nickname and the settings.')

# ============================================================= 2
story += section('2. Survey of Similar Apps')
story += [placeholder('The project brief requires a survey of similar apps with the '
                      'advantages and disadvantages of each, written by the team (an '
                      'AI-generated survey scores zero for Requirement #6). Install three or '
                      'four trivia apps, use them, and fill in the table below with your own '
                      'observations and screenshots.')]
story += table([['App', 'What it offers', 'Advantages', 'Disadvantages', 'What we took or avoided']]
               + [[' ', '', '', '', '']] * 4, [2.8, 3.6, 3.5, 3.5, 3.6])

# ============================================================= 3
story += section('3. Literature Review')
story += [P('The target topic is client–server communication in mobile games: REST APIs, '
            'token-based sessions, rate limiting and leaderboard design.')]
story += sub('3.1 REST and HTTP')
story += [P('Fielding [1] defines REST as an architectural style with stateless interactions, '
            'cacheable responses and a uniform interface, and RFC 9110 [2] defines the '
            'methods and status codes HTTP clients rely on. Quiz Arena follows the usual '
            'division: GET retrieves trivia, POST submits a generation request, and status '
            'codes drive error handling. Open Trivia DB [6] shows a common departure: it '
            'reports some failures in a response_code field, so the client must inspect the '
            'body as well as the status. Because requests are stateless, anything the server '
            'must remember between them has to be identified in each request, which is the '
            'role of the tokens discussed next.')]
story += sub('3.2 Token-based sessions')
story += [P('The OAuth 2.0 framework [9] separates proving who a user is from using an issued '
            'access token on later calls, and RFC 6750 [10] describes the bearer token, which '
            'any holder can present. A bearer token therefore has to be protected in transit '
            'and kept out of logs. Firebase Authentication applies the same idea with a '
            'short-lived ID token, valid for one hour, renewed with a long-lived refresh '
            'token [11]; in Quiz Arena the Firebase SDK manages both. The Open Trivia session '
            'token [6] is different in purpose. It does not identify a person: it lets the '
            'server remember which questions a client has already received. The client must '
            'request it, attach it, and renew or reset it when the server says it is missing '
            'or used up.')]
story += sub('3.3 Rate limiting and retries')
story += [P('RFC 6585 [3] introduces status 429 (Too Many Requests) with an optional '
            'Retry-After header. A client can react in two ways: before the fact, by spacing '
            'its own requests so that it stays under the published limit, and after the fact, '
            'by waiting and trying again. Brooker [4] shows that clients retrying on the same '
            'schedule keep colliding, and that adding random jitter to exponential backoff '
            'spreads the load. Quiz Arena does both: a request spacer keeps Open Trivia calls '
            'five seconds apart, and the retry interceptor applies backoff with jitter.')]
story += [P('Retrying is only safe when repeating an operation does no harm. Helland [12] '
            'observes that messages between systems may be lost and retried, and that '
            'operations should therefore be idempotent, having the same effect when performed '
            'more than once. This matters for score uploads: if the reply is lost after the '
            'server has applied a score, the client sends it again.')]
story += sub('3.4 Latency in games')
story += [P('Claypool and Claypool [5] report that the effect of latency depends on the '
            'precision and the deadline of the player action. Pantel and Wolf [13] studied '
            'the same problem experimentally with a racing simulator, a genre where delay is '
            'felt quickly. A quiz answer is a low-precision action with a deadline of seconds, '
            'so latency matters little while answering. The risk is the wait before a game, '
            'which the app covers with a progress state, and the design loads the whole '
            'question set before the timer starts, so no network call happens while the '
            'player is being timed.')]
story += sub('3.5 Offline-first data and synchronisation')
story += [P('Kleppmann et al. [7] argue that software should keep working on the local copy '
            'of the data and treat the network as optional. Shapiro et al. [14] describe '
            'conflict-free replicated data types, whose replicas converge without '
            'coordination because of how their operations are defined. Quiz Arena does not '
            'implement CRDTs, but it borrows the idea of choosing merge rules that do not '
            'depend on arrival order: a finished game is an immutable record with a '
            'device-generated identifier, and the weekly value is the maximum of the scores.')]
story += sub('3.6 Leaderboard design and integrity')
story += [P('A leaderboard is a read-heavy ranked list. Dedicated stores offer it directly; '
            'Redis, for example, recommends sorted sets, which keep members ordered by score '
            '[15]. In a document database such as Firestore the usual alternative is one '
            'document per player holding a pre-computed value, queried with an order and a '
            'limit. Quiz Arena takes this approach, so reading the top 50 does not require '
            'summing every game.')]
story += [P('The harder problem is trust. Yan and Randell [16] classify online cheating by '
            'the vulnerability exploited, the consequence and the identity of the cheater, '
            'and Yahyavi and Kemme [17] note that designs which move authority to the clients '
            'can lower infrastructure cost but are more exposed to cheating. Without server '
            'code, Quiz Arena computes scores on the client. Security rules can restrict who '
            'writes a document [8], but they do not prove that a score was earned. This is '
            'the main trade-off of staying on the free Firebase plan without Cloud '
            'Functions.')]
story += sub('3.7 Analysis of the HTTP protocol as used by the app')
story += table([['Request', 'Method', 'Sent', 'Received'],
                ['Gemini generateContent', 'POST', 'x-goog-api-key header; JSON body with the prompt and response schema',
                 'JSON with the question array in candidates[0]; errors use HTTP status codes and an error object'],
                ['Open Trivia api_token.php', 'GET', 'command=request, or command=reset with the token',
                 'JSON with response_code and token'],
                ['Open Trivia api.php', 'GET', 'amount, type, difficulty, encode=url3986, category, token',
                 'JSON with response_code and results; API errors can arrive with HTTP 200'],
                ['Open Trivia api_category.php', 'GET', 'No parameters', 'Category identifiers and names']],
               [4, 1.6, 5.4, 6])
story += [P('A successful generation observed earlier in development with gemini-3.8-flash '
            'took about 12 seconds:'),
          Preformatted(
              '00:30:39.912 --> POST .../models/gemini-3.8-flash:generateContent\n'
              '00:30:52.374 <-- 200', code),
          P('On 22 December 2026 the service was overloaded. The application log shows the '
            'retry and fallback behaviour (abridged, token masked):'),
          Preformatted(
              '14:24:16.444 --> POST .../models/gemini-3.8-flash:generateContent\n'
              '14:24:18.491 <-- ERROR badResponse 503\n'
              '14:24:19.207 --> POST .../models/gemini-3.8-flash:generateContent\n'
              '14:25:04.242 <-- ERROR receiveTimeout\n'
              '14:25:05.579 --> POST .../models/gemini-3.8-flash:generateContent\n'
              '14:25:51.215 <-- ERROR receiveTimeout\n'
              '14:25:56.259 --> GET  opentdb.com/api.php?amount=1&difficulty=easy&token=***\n'
              '14:25:57.256 <-- 200\n'
              '14:26:01.259 --> GET  opentdb.com/api.php?amount=2&difficulty=medium&token=***\n'
              '14:26:02.200 <-- 200\n'
              '14:26:06.260 --> GET  opentdb.com/api.php?amount=2&difficulty=hard&token=***\n'
              '14:26:07.330 <-- 200', code),
          P('Three points follow from the log. A 503 and a timeout are retried twice, as '
            'designed. The Open Trivia requests are spaced five seconds apart by the rate '
            'limiter. The price is waiting time: the player waited about 111 seconds for '
            'questions, mostly on two 45-second timeouts. These are single observations, not '
            'a benchmark.')]

# ============================================================= 4
story += section('4. Architecture')
story += [P('The application follows MVVM. Data flows from views to view-models, then to '
            'repositories, then to data sources. Repositories hide where data comes from.')]
story += flow([('Views', 'splash, auth, home, game, leaderboard, results, profile, packs, challenges'),
               ('View-models', 'one ChangeNotifier per screen that has state or rules'),
               ('Repositories', 'auth, question, category, match, leaderboard, challenge, pack'),
               ('Data sources', 'Gemini and Open Trivia DB (Dio), Firebase, SQLCipher')])
story += table([['Folder', 'Contents'],
                ['lib/core', 'Configuration, dependency wiring, errors, game rules, network, services, theme, validators'],
                ['lib/data', 'Models, DAOs, remote data sources, repositories, sync service'],
                ['lib/viewmodels', 'Quiz game, result, loader, setup, home, leaderboard, history, profile, packs, challenges'],
                ['lib/views', 'Screens and shared widgets'],
                ['test, integration_test, scripts', 'Automated tests and the ADB test script']],
               [4.5, 12.5])
story += [P('Screens that only call one repository method (sign-in, sign-up, password reset, '
            'log out) call the repository directly, without a view-model.')]
story += sub('4.1 Start-up')
story += [P('<font face="Mono">main()</font> restores the saved preferences first, so that '
            'even the splash screen uses the chosen theme. It then starts Firebase, the '
            'database, the synchroniser, voice and notifications while the splash is visible. '
            'A failure of voice or notifications is caught so that the app still starts.')]
story += excerpt('lib/main.dart', 'Future<void> main()', end='Provider<VoiceService>.value(value: voice),')
story += sub('4.2 Dependency wiring with Provider')
story += [P('<font face="Mono">AppDependencies.create()</font> is the only place where the data '
            'classes are constructed, so each class receives what it needs through its '
            'constructor and tests can pass fakes instead.')]
story += excerpt('lib/core/di/app_dependencies.dart', 'static Future<AppDependencies> create()', lines=30)

# ============================================================= 5
story += section('5. UI Design')
story += [P('The screenshots in this section were captured on an Android emulator on '
            '22 December 2026.')]
story += sub('5.1 Splash and sign-in')
story += [P('The splash screen is followed by the login screen, or by the Home tab when a '
            'session is saved. The login screen checks the password rules live and offers '
            'Google Sign-In, guest mode and password recovery.')]
story += figures([app('splash', 'Splash screen'), app('login', 'Login')], per_row=2, height=11)
story += sub('5.2 Home and game setup')
story += [P('A bottom navigation bar holds five tabs: Home, Game, Leaderboard, Results and '
            'Profile. Home shows the daily challenge, the day streak computed from the saved '
            'games and the game mode cards. The same screen is shown in both themes.')]
story += figures([app('home', 'Home, dark theme'), app('home_light', 'Home, light theme'),
                  app('setup', 'Game setup')], height=10.5)
story += sub('5.3 Answering and results')
story += [P('The question screen shows the question number, the score, the progress and '
            'countdown bars, the question, four options and the two lifelines. The review '
            'after the game lists the chosen answer, the correct answer and the time taken.')]
story += figures([app('question', 'A question (phone, portrait)'),
                  app('results', 'Final score and answer review')], per_row=2, height=11)
story += sub('5.4 Wider screens')
story += [P('A phone held in landscape is too short for one column, so the question and '
            'countdown move to the left and the answers to a 2x2 grid on the right. On a '
            'tablet the bottom bar becomes a navigation rail and the mode cards form one row.')]
story += figures([app('question_landscape', 'A question in landscape')], per_row=1, height=7.4)
story += figures([app('tablet_home', 'Home on a tablet-sized display (800 x 1280 dp)')],
                 per_row=1, height=11)
story += sub('5.5 Leaderboard, history and profile')
story += figures([app('leaderboard', 'Global and weekly leaderboard'),
                  app('history', 'Totals and game history'),
                  app('profile', 'Statistics, accuracy chart and settings')], height=10.5)

# ============================================================= 6
story += section('6. Requirement 1: UI Layout')
story += status([
    ['At least 7 screens', 'Done', 'Splash, login, sign-up, password recovery, home, game tab, setup, summary, question, leaderboard, results, review, profile, packs, pack editor, challenges'],
    ['Custom Material 3 light and dark themes', 'Done', 'core/theme/app_theme.dart, app_colors.dart'],
    ['Theme choice saved and restored', 'Done', 'data/local/app_storage.dart'],
    ['Colours and text styles only from the theme', 'Done', 'No Colors.* or inline TextStyle in lib/views'],
    ['Phone and tablet/landscape layouts', 'Done', 'One column, 2x2 grid, side by side, navigation rail'],
    ['Rotation keeps state', 'Done', 'Checked by a widget test'],
    ['Voice on the main screens', 'Done', 'Spoken commands; not exercised with a real microphone for this report'],
])
story += sub('6.1 Themes')
story += vscode('app_theme', 'lib/core/theme/app_theme.dart',
    '<b>Lines 9-17 and 19-27:</b> <font face="Mono">light()</font> and '
    '<font face="Mono">dark()</font> differ only in their colours. Both call the same builder, '
    'so every component is styled once.',
    '<b>Lines 29-37:</b> <font face="Mono">_build</font> takes the seed colour, the surfaces and '
    'an <font face="Mono">AppColors</font> set with the success, danger and accent colours '
    'that Material 3 has no slot for.',
    '<b>Lines 38-42:</b> <font face="Mono">ColorScheme.fromSeed</font> derives a complete '
    'Material 3 palette from one purple seed.')
story += sub('6.2 Saving the theme')
story += vscode('app_storage', 'lib/data/local/app_storage.dart',
    '<b>Line 19:</b> a saved e-mail or the guest flag counts as a session.',
    '<b>Lines 25-32:</b> the saved theme name is turned back into a '
    '<font face="Mono">ThemeMode</font> (dark when nothing is saved), and a listener is added '
    'that saves every later change (lines 43-44).',
    '<b>Lines 34-40:</b> the session and player name are restored before the first screen.',
    '<b>Lines 48-61:</b> the local account store, used only when Firebase is not configured. '
    'Passwords are kept as SHA-256 hashes and nicknames are compared without regard to case.')
story += sub('6.3 Phone, tablet and landscape')
story += vscode('question_layout', 'lib/views/game/question_screen.dart, the answer options',
    '<b>Lines 303-310:</b> on a narrow screen the options form one column. Options removed by '
    '50/50 are left out.',
    '<b>Lines 311-313:</b> in the grid a removed option leaves an empty cell, so the other '
    'answers do not move under the player\'s finger.',
    '<b>Lines 314-328:</b> two rows of two cells. <font face="Mono">IntrinsicHeight</font> and '
    '<font face="Mono">stretch</font> give both cells of a row the same height.')
story += [P('The side-by-side arrangement for short landscape screens was added after this '
            'screenshot (which therefore has earlier line numbers):')]
story += excerpt('lib/views/game/question_screen.dart', 'if (sideBySide) {', lines=17)
story += excerpt('lib/views/widgets/responsive.dart', '/// True on tablets', end='MediaQuery.sizeOf(context).height < 500;')
story += sub('6.4 Navigation shell')
story += [P('The five tabs live in one screen. Only the selected index changes; '
            '<font face="Mono">AnimatedSwitcher</font> then fades and slides the new tab in. '
            'The index is a shared <font face="Mono">ValueNotifier</font>, so voice commands and '
            'notification taps can switch tabs too.')]
story += excerpt('lib/views/navigation.dart', '/// Selected bottom-navigation tab.', end='static const profile = 4;')

# ============================================================= 7
story += section('7. Requirement 2: Mobile Technology')
story += status([
    ['One configured Dio client', 'Done', 'core/network/dio_client.dart'],
    ['Dev/prod configuration with --dart-define', 'Done', 'core/config/app_config.dart'],
    ['Logging, header, error-mapping and retry interceptors', 'Done', 'Plus a rate limit interceptor'],
    ['Session token requested, attached and renewed', 'Done', 'HeaderTokenInterceptor'],
    ['Encoded questions decoded in the model layer', 'Done', 'url3986, QuestionParser'],
    ['API responses cached in SQLite', 'Done', 'api_cache and cached_questions'],
    ['Firebase Authentication and Firestore', 'Done', 'Email/password, Google, password reset'],
    ['Own offline queue', 'Done', 'pending_changes, pending_scores, SyncService'],
    ['Friend challenges and shared packs', 'Done', 'Screens added; not tried with two online accounts for this report'],
])
story += sub('7.1 Environment configuration')
story += [P('All network settings come from compile-time values given with '
            '<font face="Mono">--dart-define</font>; empty values fall back to defaults. '
            'Production uses shorter timeouts and does not log.')]
story += excerpt('lib/core/config/app_config.dart', 'static const _env', end='triviaMinInterval: const Duration(seconds: 5),')
story += [P('The key is not in the repository, but any value given with '
            '<font face="Mono">--dart-define</font> is compiled into the APK and could be '
            'extracted from it.')]
story += sub('7.2 The client and the interceptor chain')
story += vscode('dio_client', 'lib/core/network/dio_client.dart',
    '<b>Lines 23-29:</b> one set of options holds the timeouts and headers.',
    '<b>Lines 31-35:</b> a second Dio without interceptors requests tokens; otherwise the '
    'token request would pass through the token interceptor and recurse. Tests inject their '
    'own transport here.',
    '<b>Lines 44-54:</b> the interceptors run in the order they are added. Logging is added '
    'only in development builds (line 47).')
story += table([['Order', 'Interceptor', 'Responsibility'],
                ['1', 'Header / token', 'Adds the Gemini API key header; requests, renews and resets the Open Trivia session token'],
                ['2', 'Rate limit', 'Keeps Open Trivia requests at least 5 seconds apart'],
                ['3', 'Logging (development only)', 'Method, URL and status, with the token masked'],
                ['4', 'Retry', 'Exponential backoff with jitter for timeouts, 408, 429 and 5xx; honours Retry-After'],
                ['5', 'Error mapping', 'Turns transport and API errors into typed application exceptions']],
               [1.4, 4, 11.6])
story += sub('7.3 Header and token interceptor')
story += vscode('header_token', 'lib/core/network/interceptors/header_token_interceptor.dart',
    '<b>Lines 40-48:</b> a Gemini request is rejected before reaching the network when no key '
    'is configured; otherwise the key goes in a header, not in the URL.',
    '<b>Lines 49-52:</b> an Open Trivia question request gets the session token, requested the '
    'first time it is needed (<font face="Mono">??=</font>).',
    '<b>Lines 65-68:</b> response codes 3 (token not found) and 4 (all questions used) are '
    'handled once per request.',
    '<b>Lines 70-77:</b> code 4 resets the token, code 3 requests a new one, and the original '
    'request is repeated.')
story += sub('7.4 Rate limiting')
story += [P('<font face="Mono">RequestSpacer</font> forms a queue out of futures. Each caller '
            'waits for the previous one, sleeps for whatever remains of the five seconds and '
            'releases the next, so concurrent requests are serialised.')]
story += excerpt('lib/core/network/request_spacer.dart', 'Future<void> acquire()', lines=14)
story += sub('7.5 Retry with backoff')
story += vscode('retry', 'lib/core/network/interceptors/retry_interceptor.dart',
    '<b>Lines 24-36:</b> only failures that may succeed later are retried: timeouts, 408, 429 '
    'and server errors. A 404 or a bad key is not.',
    '<b>Lines 38-43:</b> a Retry-After header wins (capped at 30 s); otherwise the delay is '
    '600 ms doubled per attempt, plus up to 250 ms of random jitter.',
    '<b>Lines 46-59:</b> Open Trivia reports its rate limit as code 5 with HTTP 200, so the '
    'success path retries it too.')
story += sub('7.6 Error mapping')
story += [P('Screens never see a <font face="Mono">DioException</font>. The last interceptor '
            'converts it into a subclass of <font face="Mono">AppException</font> with a '
            'message that can be shown to the player.')]
story += excerpt('lib/core/network/interceptors/error_mapping_interceptor.dart',
                 'static AppException map(DioException e)', end="return const NetworkException('Could not reach the server.');")
story += sub('7.7 Generating and validating questions')
story += [P('The difficulty of every question is planned on the device: Easy spans levels 1 '
            'to 3, Medium 2 to 4 and Hard 3 to 5, rising over the quiz.')]
story += excerpt('lib/data/models/difficulty_plan.dart', 'static List<int> levels', end='(start + (end - start) * i / (count - 1)).round(),')
story += excerpt('lib/data/remote/gemini_api.dart', 'final response = await _dio.post(', end='return QuestionParser.fromGeminiText')
story += [P('<font face="Mono">QuizQuestion.fromJson</font> is the single gate for question '
            'data from any source. It rejects empty text, other than four options, duplicate '
            'options and an index outside 0 to 3.')]
story += excerpt('lib/data/models/quiz_question.dart', 'factory QuizQuestion.fromJson', end='difficultyLevel: d is int ? d.clamp(1, 5) : 1,')
story += sub('7.8 The fallback chain')
story += vscode('question_repository', 'lib/data/repositories/question_repository.dart',
    '<b>Lines 63-75:</b> Gemini first. An unusable answer (ParseException) earns one more '
    'attempt; any other error moves on.',
    '<b>Lines 78-87:</b> Open Trivia DB, skipped when there is no connection.',
    '<b>Lines 89-99:</b> offline: unused questions from the SQLite bank, then a saved response '
    'for the same settings or category.',
    '<b>After line 99:</b> only when everything fails does the screen receive an error.')
story += [P('The daily challenge loads ten General Knowledge questions once per day and '
            'reuses that set for the rest of the day on the device.')]
story += excerpt('lib/data/repositories/question_repository.dart', '/// The daily challenge: fixed settings', end='return set;')
story += sub('7.9 Firebase Authentication')
story += vscode('auth_google', 'lib/data/repositories/auth_repository.dart, Google sign-in',
    '<b>Lines 128-132:</b> the Google account yields an ID token, which is exchanged for a '
    'Firebase credential.',
    '<b>Lines 135-138:</b> the display name is turned into a free nickname of at most 15 '
    'characters.',
    '<b>Lines 139-140:</b> the session is opened and the profile is queued for upload.',
    '<b>Lines 142-149:</b> errors become readable messages; cancelling is not reported as a '
    'failure.')
story += [P('For e-mail sign-up the nickname can only be checked once the account exists, '
            'because the security rules let signed-in players read profiles. A taken nickname '
            'deletes the new account and asks for another.')]
story += excerpt('lib/data/repositories/auth_repository.dart', 'final cred = await FirebaseAuth.instance', end='return null;')
story += sub('7.10 Firestore data model and security rules')
story += table([['Collection', 'Content', 'Write rule'],
                ['players', 'Nickname, email', 'Owner only'],
                ['scores', 'One document per finished game', 'Create by the owner'],
                ['leaderboard_global', 'Total score and games per player', 'Owner only; public read'],
                ['leaderboard_weekly/{week}/players', 'Best score of the ISO week', 'Owner only; public read'],
                ['challenges and attempts', 'Exact question set; first attempt per player', 'Signed-in users; attempt by owner'],
                ['packs', 'Shared question packs', 'Signed-in users may create']],
               [5.6, 6.6, 4.8])
story += excerpt('firestore.rules', "rules_version = '2';", lines=14)
story += [P('Any signed-in user can read the players collection, which includes e-mail '
            'addresses. That rule should be tightened before real use.')]
story += sub('7.11 Friend challenges and shared packs')
story += [P('A challenge stores the whole question set, so the friend receives the same '
            'questions. The attempt document is named after the player and the transaction '
            'refuses a second one.')]
story += excerpt('lib/data/remote/firestore_data_source.dart', 'Future<bool> submitChallengeAttempt', end='return true;')
story += excerpt('lib/viewmodels/quiz_result_view_model.dart', 'final friend = setup.friend;', end="ChallengeOutcome.waiting => 'Your score was sent to")
story += [P('A pack is validated before it is saved. Sharing publishes it to Firestore; '
            'importing copies it into SQLite, so it can be played offline.')]
story += excerpt('lib/data/repositories/pack_repository.dart', 'static String? packError', end='return null;')

# ============================================================= 8
story += section('8. Requirement 3: Database Integration')
story += status([
    ['All tables of option 2 with relationships and indexes', 'Done', 'data/local/database/app_database.dart'],
    ['Efficient queries for screens and reports', 'Done', 'Results, leaderboard, profile and streak read SQLite'],
    ['No repeated cached question until all are used', 'Done', 'CachedQuestionsDao'],
    ['Conflict strategy', 'Done', 'Device identifiers, unique index, best weekly score'],
    ['Database encrypted when inactive', 'Done', 'SQLCipher; game data is no longer copied to SharedPreferences'],
    ['State management with Provider or Bloc', 'Done', 'Provider'],
])
story += sub('8.1 Schema')
story += table([['Table', 'Key and main columns', 'Purpose'],
                ['api_cache', 'cache_key; body, fetched_at', 'Cached API responses'],
                ['pending_changes', 'id; type, payload, attempts, last_error', 'Queue of profile updates and challenge attempts'],
                ['players', 'id; nickname, email, is_guest', 'Player records'],
                ['categories', 'id; trivia_id, unique name', 'Category records'],
                ['cached_questions', 'id; category_id, question, options, correct_index, used', 'Offline question bank'],
                ['question_packs', 'id; owner_id, title, remote_id', 'Custom packs'],
                ['pack_questions', 'id; pack_id, position, question, options', 'Questions of a pack'],
                ['matches', 'id; player_id, score, week_id, challenge_id, synced', 'Match history'],
                ['match_answers', 'id; match_id, chosen_answer, is_correct, time_taken_ms', 'Each answer with its time'],
                ['pending_scores', 'match_id; player_id, score, attempts, last_error', 'Scores waiting for upload']],
               [3.6, 7.6, 5.8])
story += [P('Relationships: players 1-n matches 1-n match_answers; matches 1-0..1 '
            'pending_scores; players 1-n question_packs 1-n pack_questions; categories 1-n '
            'cached_questions. Foreign keys are switched on for every connection.')]
story += vscode('app_database', 'lib/data/local/database/app_database.dart',
    '<b>Lines 168-183:</b> one row per player per finished game, keyed by an identifier '
    'generated on the device.',
    '<b>Lines 184-187:</b> indexes for the two frequent queries, history by date and weekly '
    'best by score.',
    '<b>Lines 189-191:</b> the partial unique index allows one attempt per player per '
    'challenge without restricting ordinary games.',
    '<b>Lines 193-204:</b> answers are deleted with their match, and a position can be stored '
    'only once.')
story += sub('8.2 Encryption')
story += vscode('db_key', 'lib/data/local/database/db_key_provider.dart',
    '<b>Lines 19-20:</b> the saved key is reused.',
    '<b>Lines 22-25:</b> on first launch 32 bytes from a secure random generator are stored '
    'through flutter_secure_storage, which uses the Android Keystore. The key is neither in '
    'the source code nor next to the database file.')
story += sub('8.3 Offline question rotation')
story += vscode('cached_questions', 'lib/data/local/database/cached_questions_dao.dart',
    '<b>Lines 48-61:</b> inside one transaction, pick random questions that are unused.',
    '<b>Lines 63-76:</b> when too few remain, a new cycle starts: the flags are cleared except '
    'for the questions just picked, and the batch is completed.',
    '<b>Lines 78-81:</b> the chosen questions are marked as used.')
story += sub('8.4 Saving a finished game')
story += vscode('matches_dao', 'lib/data/local/database/matches_dao.dart',
    '<b>Lines 25-54:</b> the match, its answers and the upload entry are written in one '
    'transaction, so there is never a saved game that the upload queue has forgotten.',
    '<b>Lines 30-37:</b> a repeated identifier is reported as a duplicate, and a second try '
    'at a challenge as already played.',
    '<b>Lines 42-51:</b> games of signed-in players are queued for upload.')
story += sub('8.5 Synchronisation')
story += vscode('sync_service', 'lib/data/sync/sync_service.dart',
    '<b>Lines 69-71:</b> nothing happens while a run is active, without Firebase or offline.',
    '<b>Lines 73-82:</b> queued profile updates and challenge attempts are sent first.',
    '<b>Lines 83-99:</b> each score is removed from the queue only after the server accepted '
    'it; a failure is counted and recorded, and the loop stops if the connection is lost.')
story += sub('8.6 Conflict strategy and its justification')
story += table([['Conflict', 'Rule', 'Why'],
                ['Upload repeated after a lost connection', 'The match UUID is the Firestore document id; if the document exists nothing is added', 'The client cannot know whether the first attempt arrived'],
                ['Second attempt at a challenge', 'First completed attempt wins (unique index locally, transaction remotely)', 'Stops a player replaying known questions for a better score'],
                ['Weekly score', 'Keep the maximum', 'The result does not depend on the order in which uploads arrive'],
                ['Profile edited twice', 'Last write wins, with merge', 'Only the owner writes it, and the newest nickname is the wanted one']],
               [4.4, 6.8, 5.8])
story += excerpt('lib/data/remote/firestore_data_source.dart', 'return _db.runTransaction((tx) async {', end='if (existing.exists) return;')
story += excerpt('lib/data/remote/firestore_data_source.dart', "final best = (weekly.data()?['bestScore']", end="'bestScore': score > best ? score : best,")

# ============================================================= 9
story += section('9. Requirement 4: Quality Enhancement Features')
story += status([
    ['Question and options read aloud', 'Done', 'VoiceService'],
    ['Answer by voice (letter, "option B" or answer text)', 'Done', 'voice_answer_parser.dart'],
    ['Daily reminder and streak warning', 'Done', 'NotificationService'],
    ['Challenge received and result ready notifications', 'Done', 'ChallengeWatcher; only while the app is open or resumed'],
    ['Tapping a notification opens the related screen', 'Done', 'openNotification(); tap not repeated on the emulator for this report'],
    ['MVVM layers', 'Done', 'Screens with state or rules have a view-model'],
    ['Nickname 3-15 characters and unique', 'Done', 'validators.dart, AuthRepository'],
    ['Unique pass-and-play names, 5-50 questions', 'Done', 'validators.dart'],
    ['Custom question rules', 'Done', 'Pack editor'],
    ['Time bonus, streak bonus, lifelines, turns', 'Done', 'core/game/scoring.dart, QuizGameViewModel'],
])
story += sub('9.1 Text to speech and speech recognition')
story += vscode('voice_service', 'lib/core/services/voice_service.dart',
    '<b>Lines 29-33:</b> the previous question is stopped; with voice off, the countdown '
    'starts at once.',
    '<b>Lines 36-45:</b> the question and the visible options are spoken, and '
    '<font face="Mono">onSpoken</font> then starts the countdown, so listening time is not '
    'lost.',
    '<b>Lines 46-51:</b> a session number discards late callbacks of an earlier question; a '
    'refused microphone leaves the game usable by touch.',
    '<b>Lines 53-59:</b> only the final transcript is parsed, and hidden options are ignored.')
story += [P('The parser tries four rules from the most certain to the least: the exact '
            'answer, a letter after removing filler words, an option contained in a '
            'sentence, and a partial match that points to only one option.')]
story += excerpt('lib/core/utils/voice_answer_parser.dart', 'int? parseVoiceAnswer(', end='if (partial.length == 1) return partial.first;')
story += [P('The microphone button of the main screens uses a second parser for commands. The '
            'order of the list matters, so "daily challenge" wins over "challenge".')]
story += excerpt('lib/core/utils/voice_command_parser.dart', 'const _phrases', end="VoiceCommand.game: ['games', 'game', 'play'],")
story += sub('9.2 Notifications')
story += vscode('notifications', 'lib/core/services/notification_service.dart',
    '<b>Lines 44-46:</b> when a tap started the app, its payload is kept until a screen can '
    'handle it.',
    '<b>Lines 59-72:</b> the daily challenge is scheduled for 18:00 and repeats by matching the '
    'time of day.',
    '<b>Lines 76-85:</b> the streak warning is set 20 hours after a game. Reusing the '
    'identifier replaces the previous warning, so playing again pushes it back.')
story += figures([shot('12_notification', 'Daily challenge notification (captured earlier in the project)')],
                 per_row=1, height=8)
story += [P('The free Firebase plan has no Cloud Functions, so there is no server push. '
            '<font face="Mono">ChallengeWatcher</font> checks Firestore when the app opens, '
            'resumes and once a minute, and remembers what it has already announced.')]
story += excerpt('lib/core/services/challenge_watcher.dart', 'Future<void> check() async {', end='await AppStorage.setNotifiedChallenges(shown);')
story += excerpt('lib/views/navigation.dart', '/// Opens the screen a tapped notification', end='_push(context, const ChallengesScreen(showSent: true));')
story += sub('9.3 Game logic')
story += [P('All rules of a running quiz are in <font face="Mono">QuizGameViewModel</font>; the '
            'screen only draws its state and forwards taps. Being free of widgets, it can be '
            'unit tested.')]
story += vscode('game_view_model', 'lib/viewmodels/quiz_game_view_model.dart',
    '<b>Lines 136-145:</b> an answer is accepted only while playing, after any handover, once, '
    'and not on a removed option.',
    '<b>Lines 147-164:</b> stop the clock, update the streak, compute the points, record the '
    'answer with its time and move on after a short pause.',
    '<b>Lines 166-169:</b> 50/50 can be used once by each player.')
story += vscode('scoring', 'lib/core/game/scoring.dart',
    '<b>Lines 8-11:</b> 10 points per correct answer, up to 5 for speed and up to 10 for a run '
    'of correct answers.',
    '<b>Lines 14-20:</b> the time bonus is proportional to the seconds left; the streak bonus '
    'grows by 2 for each further correct answer.',
    '<b>Lines 33-37:</b> 50/50 shuffles the three wrong indexes and removes two, so the correct '
    'answer can never disappear.')
story += [P('In Pass &amp; Play the player is chosen by the question number, and a handover '
            'screen hides the question until the next player confirms.')]
story += excerpt('lib/viewmodels/quiz_game_view_model.dart', 'void _prepareTurn()', end="onTurnStarted?.call();")
story += [P('The day streak counts consecutive calendar days with a game.')]
story += excerpt('lib/core/game/day_streak.dart', 'int currentStreak', end='return streak;')
story += sub('9.4 Data validation')
story += table([['Input', 'Rule', 'Used by'],
                ['Password', 'At least 8 characters, a capital letter and a special character', 'Login, sign-up'],
                ['Nickname', '3 to 15 characters, unique', 'Sign-up, profile'],
                ['Number of questions', '5 to 50 (chosen from a list)', 'Game setup'],
                ['Pass and play names', '2 to 4, not empty, unique ignoring case', 'Game setup'],
                ['Custom question', 'Text, four different options, one correct answer', 'Pack editor'],
                ['API question data', 'Four distinct options and a valid index', 'QuizQuestion.fromJson'],
                ['Database', 'correct_index between 0 and 3', 'CHECK constraint']],
               [4, 9, 4])
story += vscode('validators', 'lib/core/utils/validators.dart',
    '<b>Lines 23-31:</b> the uniqueness check receives the lookup as a function, so the same '
    'rule works online, offline and in tests.',
    '<b>Lines 33-49:</b> question count and pass-and-play names.')

# ============================================================= 10
story += section('10. Navigation Scenarios')
story += [P('Screens are pushed with <font face="Mono">Navigator</font> and '
            '<font face="Mono">MaterialPageRoute</font>; the four tabs switch inside '
            'MainNavigationScreen.')]
story += table([['From', 'Action', 'To', 'Method'],
                ['App start', 'Services ready', 'Main screen or Login', 'splash replaced'],
                ['Login', 'Sign-up link / Forgot password?', 'Sign-up / Password recovery', 'push'],
                ['Login', 'Correct credentials', 'Success dialog, then main screen', 'showDialog, pushReplacement'],
                ['Login', 'Continue as guest', 'Main screen', 'pushReplacement'],
                ['Home or Game tab', 'Solo or Pass & Play card', 'Game setup', 'push'],
                ['Home or Game tab', 'Custom Pack / Challenge card', 'Packs / Challenges', 'push'],
                ['Home', 'Daily challenge', 'Game summary', 'push'],
                ['Packs', 'New pack or edit', 'Pack editor', 'push'],
                ['Game setup', 'Start with valid input', 'Game summary', 'push'],
                ['Game summary', 'Start with questions loaded', 'Question', 'push'],
                ['Question', 'Last question answered', 'Score and review', 'state change, same screen'],
                ['Score and review', 'Back to Home', 'Main screen', 'popUntil first route'],
                ['Results', 'A game in the history', 'Answer review', 'push'],
                ['Notification', 'Tap', 'Daily game, Game tab or Challenges', 'openNotification'],
                ['Home or Profile', 'Log out', 'Login, history cleared', 'pushAndRemoveUntil']],
               [3.4, 4.6, 5, 4])

story += minor('Scenario: a first solo game')
story += steps('Sign up, then log in; the Home tab greets the player by nickname.',
               'Open the Game tab, choose Solo, keep Medium and 10 questions.',
               'Confirm the summary; wait while the questions are generated.',
               'Answer ten questions, using 50/50 on a hard one.',
               'Return home and open Results to see the game, then Leaderboard to see the total.')
story += minor('Scenario: playing without a connection')
story += steps('Turn on aeroplane mode after at least one game has been played in a category.',
               'Start a game in the same category. The message "Offline - playing saved '
               'questions." appears.',
               'Finish the game. It is saved in SQLite with an upload entry.',
               'Turn the connection back on while signed in. SyncService uploads the score.')

# ============================================================= 11
story += section('11. Requirement 5: Testing')
story += status([
    ['Unit tests: models, repositories, view-models, interceptors, core logic', 'Done', 'Including scoring, streaks, 50/50, game states and challenge comparison'],
    ['Mocked API, no internet needed', 'Done', 'FakeAdapter and fake repositories'],
    ['Widget tests', 'Done', 'test/widget'],
    ['Integration tests of main workflows', 'Done', 'Both passed on an emulator on 22 December 2026'],
    ['ADB script that installs, tests and logs', 'Done', 'scripts/run-tests.ps1; the run of 22 December ends in PASS'],
    ['README with execution instructions', 'Done', 'README.md'],
])
story += sub('11.1 Test plan')
story += table([['Level', 'What is checked', 'How it is isolated'],
                ['Unit', 'Parsing, validators, difficulty plan, interceptors, DAOs, conflict rules, game rules', 'Fake HTTP adapter; in-memory SQLite through sqflite_common_ffi'],
                ['Unit', 'Repositories and view-models', 'Fake APIs, stores and sync trigger'],
                ['Widget', 'Login validation, game setup, theme, layouts, rotation, splash, guest mode', 'Flutter test bindings, fake repository'],
                ['Integration', 'A solo game is saved and queued; cached play when offline', 'Emulator, fake voice and notifications'],
                ['Manual', 'The screens of Section 5', 'ADB input on an emulator']],
               [2.6, 7.6, 6.8])
story += [P('Not exercised for this report, on the emulator or otherwise: account sign-up and '
            'login against Firebase, Google Sign-In, the password reset e-mail, challenges and '
            'pack sharing between two accounts, a spoken answer through a real microphone, and '
            'tapping a notification.')]
story += sub('11.2 How the API is mocked')
story += vscode('fake_adapter', 'test/unit/fake_adapter.dart',
    '<b>Lines 11-20:</b> a test scripts replies and transport failures in order.',
    '<b>Lines 22-27:</b> every request is recorded and answered from the queue. The real '
    'interceptors run while nothing leaves the machine.')
story += [P('The expired-token case: a token, a reply with code 3, a new token, then questions. '
            'The test checks that the last request carried the new token.')]
story += excerpt('test/unit/network_test.dart', "test('recovers when the token is missing", end="expect(adapter.requests.last.queryParameters['token'], 'NEW');")
story += sub('11.3 Game rule and layout tests')
story += vscode('game_logic_test', 'test/unit/game_logic_test.dart',
    '<b>Lines 41-55:</b> wrong answers score nothing, speed raises the bonus, and the streak '
    'bonus is capped.',
    '<b>Lines 59-63:</b> 50/50 is checked for 20 random seeds and all four correct positions.')
story += vscode('layout_test', 'test/widget/layout_and_start_test.dart',
    '<b>Lines 66-72:</b> on a phone-sized surface the options share a left edge and are stacked.',
    '<b>Lines 74-91:</b> on tablet and landscape sizes they form a 2x2 grid. A further check, '
    'that the fourth answer is on screen without scrolling, was added after this capture.',
    '<b>Line 94 onwards:</b> rotating during a question keeps the countdown.')
story += sub('11.4 Scoreboard')
by_file = {}
for t in TESTS['tests']:
    by_file.setdefault(t['file'], []).append(t)
rows = [['File', 'Run', 'Passed', 'Failed']]
for f, ts in by_file.items():
    ok = sum(t['result'] == 'Passed' for t in ts)
    rows.append([f, len(ts), ok, len(ts) - ok])
total = len(TESTS['tests'])
passed = sum(t['result'] == 'Passed' for t in TESTS['tests'])
rows.append(['<b>Total</b>', f'<b>{total}</b>', f'<b>{passed}</b>', f'<b>{total - passed}</b>'])
story += [P(f'<font face="Mono">flutter test</font> with Flutter {TESTS["flutter"]} on '
            f'{TESTS["date"]}: <b>{passed} of {total} tests passed</b>. '
            '<font face="Mono">flutter analyze</font> reported no errors or warnings and 44 '
            'informational notices about deprecated APIs.')]
story += table(rows, [10, 2.3, 2.3, 2.4])
story += sub('11.5 List of test cases')
number = 0
rows = [['ID', 'Test case', 'Result']]
for f, ts in by_file.items():
    rows.append(['', f'<b>{f}</b>', ''])
    for t in ts:
        number += 1
        rows.append([f'TC{number:02d}', safe(t['name']), t['result']])
rows.append(['', '<b>integration_test/solo_game_flow_test.dart</b>', ''])
for n, name in enumerate([
        'solo game saves result history and queues leaderboard score',
        'solo game loads cached questions when remote APIs are offline'], 1):
    rows.append([f'IT{n:02d}', name, 'Passed'])
story += table(rows, [1.5, 13.3, 2.2])
story += sub('11.6 Automated test script')
story += [P('<font face="Mono">scripts/run-tests.ps1</font> finds adb and a connected device, '
            'runs the unit and widget tests, builds and installs the APK, launches the app, '
            'collects logcat, runs the integration tests and writes a transcript to '
            '<font face="Mono">test-results/</font>.'),
          Preformatted('powershell -ExecutionPolicy Bypass -File scripts\\run-tests.ps1 '
                       '-Flutter C:\\flutter-stable\\bin\\flutter.bat', code)]
story += vscode('run_tests', 'scripts/run-tests.ps1',
    '<b>Lines 29-40:</b> Windows PowerShell 5.1 treats text on the error stream as a '
    'terminating error, which stopped an earlier run. The preference is relaxed here and '
    'only the exit code decides.',
    '<b>Lines 42-54:</b> every step is labelled and stops the script when it fails.',
    '<b>Lines 56-59:</b> the whole run is recorded in a log file.')

# ============================================================= 12
story += section('12. Known Bugs and Limitations')
story += table([['#', 'Area', 'Problem'],
                ['1', 'Networking', 'When Gemini stalls, timeouts are retried and the player waited about 111 seconds in one observed case before the fallback questions appeared.'],
                ['2', 'Security', 'Scores are computed on the client and could be forged; the Gemini key is inside the APK.'],
                ['3', 'Privacy', 'Signed-in users can read other players\' e-mail addresses.'],
                ['4', 'Notifications', 'Challenge notifications are only raised while the app is open or when it is resumed.'],
                ['5', 'Daily challenge', 'The question set is fixed per device and day, not shared by all players.'],
                ['6', 'Voice', 'The microphone permission is requested during the first question, while the countdown runs.'],
                ['7', 'Branding', 'The launcher icon and native launch screen are the Flutter defaults, and permission dialogs show the name quiz_arena.'],
                ['8', 'Code', 'flutter analyze lists 44 notices about deprecated APIs.'],
                ['9', 'Verification', 'The features listed at the end of Section 11.1 have not been tried end to end.']],
               [1, 3, 13])

# ============================================================= 13
story += section('13. Requirement 6: Version Control Activity')
days = [d for _, d, _, _ in COMMITS]
story += [P(f'{len(COMMITS)} commits between {min(days)} and {max(days)} on the main branch '
            f'of the remote repository. Repository: {TEAM["repository"]}')]
per_day = Counter(days)
chart = Drawing(WIDTH, 130)
step = WIDTH / len(per_day)
for i, (d, n) in enumerate(sorted(per_day.items())):
    height = 90 * n / max(per_day.values())
    chart.add(Rect(i * step + 8, 22, step - 16, height, fillColor=NAVY, strokeColor=None))
    chart.add(String(i * step + step / 2, 26 + height, str(n), fontName='Body-Bold',
                     fontSize=9, textAnchor='middle'))
    chart.add(String(i * step + step / 2, 8, d[5:], fontName='Body', fontSize=8.5,
                     textAnchor='middle'))
story += [chart, P('Commits per day (month-day, 2026)', caption), Spacer(1, 8)]
story += [P('The changes made after the last commit listed below, including the completion '
            'of the missing screens and features described in this report, are in the working '
            'copy and are not yet committed.')]
story += [placeholder('Commit and push the current work, add the screenshot of the GitHub '
                      'activity page, give the instructor access to the private repository, '
                      'and create the tags MS1, MS2 and Final (there are no tags yet).')]
story += sub('13.1 What each commit did')
story += table([['Date and hash', 'Author', 'Commit message', 'What the commit did']]
               + [[f'{d}<br/>{h}', a, safe(s), safe(EXPLANATIONS[h])] for h, d, a, s in COMMITS],
               [2.1, 2.6, 4, 8.3])

# ============================================================= 14
story += section('14. Contribution Sheet')
story += [P('Each member was assigned one of the five technical requirements. The table sets '
            'the assignment beside what the Git history of the main branch records. Git counts '
            'commits, not effort, so the numbers are not a measure of how much each member '
            'did. Names in Git: Ali Khaled appears as "Ali k" (nickname "Dancing Hyena"), and '
            'Ahmed Khalil as "Ahmed khalil" (nickname "akhalil"). Requirement 6 (survey and '
            'version control) was not assigned to one member.')]
CONTRIBUTIONS = [
    ('Seif Elhusseiny', 'Requirement 1: UI layout',
     'First version of the user interface',
     'Created the repository and uploaded the first version of the app as a single '
     'main.dart: sign-in and sign-up, login dialog, theme toggle, home, game tab, game '
     'setup, question screen, leaderboard, results and a first category request. These '
     'screens were the starting point that commit eb394ae later split into lib/views. Commit '
     '79ee3fe uploads a later single-file version at the repository root, which the app does '
     'not build from.'),
    ('Bassil Adnan Al Safadi', 'Requirement 2: Mobile technology',
     'Project structure, networking, Firebase, Google Sign-In',
     'Reorganised the project into the MVVM folders and added the Dio client and '
     'interceptors, the question sources, configuration and dependency wiring (eb394ae). '
     'Connected the Firebase project and security rules, added Google sign-in, fixed build '
     'errors, resolved merges, added the Milestone 1 report and merged the two pull '
     'requests.'),
    ('Omar Saher', 'Requirement 3: Database integration',
     'Encrypted database, DAOs, synchronisation',
     'Added the SQLCipher database with its version 2 schema and key provider, the data '
     'access objects, MatchRepository and score synchronisation, the history view-model and '
     'the database tests. Also resolved dependency and merge conflicts and connected the '
     'Firebase settings.'),
    ('Ahmed Khalil', 'Requirement 4: Quality features',
     'Voice, notifications, validation',
     'Added the voice and notification packages, VoiceService and NotificationService, the '
     'input validators, the voice answer parser with tests, spoken questions and answers on '
     'the question screen, and the Android permissions and build settings they need.'),
    ('Ali Khaled Elemam', 'Requirement 5: Testing',
     'Unit, widget and integration tests, test script',
     'Wrote the unit tests for models, repositories and view-models, the widget tests, the '
     'two integration tests, the ADB test script and the test report.'),
]
hashes = {}
for h, _, a, _ in COMMITS:
    hashes.setdefault(a, []).append(h)
ids = {m['name']: m['id'] for m in TEAM['members']}
story += table([['Member', 'ID', 'Assigned requirement', 'Commits', 'Main work recorded in Git']]
               + [[n, ids[n], req, len(hashes[n]), summary]
                  for n, req, summary, _ in CONTRIBUTIONS],
               [3.6, 2.1, 3.9, 1.6, 5.8])
for n, req, _, detail in CONTRIBUTIONS:
    days_of = [d for _, d, a, _ in COMMITS if a == n]
    story += minor(f'{n} ({ids[n]}) - {req}')
    story += [P(safe(detail)),
              P(f'{len(hashes[n])} commits, {min(days_of)} to {max(days_of)}: '
                f'{", ".join(hashes[n])}.')]

# ============================================================= 15
story += [CondPageBreak(7 * cm), P('15. Conclusion', h1)]
story += [P('Quiz Arena delivers a trivia application with generated questions, two fallbacks '
            'for poor conditions, cloud accounts, an encrypted local database, offline upload, '
            'custom packs, friend challenges, voice input and reminders, and layouts for '
            f'phones and tablets, supported by {passed} passing unit and widget tests and two '
            'integration tests. The main open points are the long wait when the AI service '
            'stalls, server-side protection of scores, and end-to-end checks of the features '
            'that need two online accounts or a real microphone.')]
story += sub('Demo video')
story += [placeholder('Unlisted YouTube link to the 2-minute demonstration video.')]

# ------------------------------------------------------------- references
story += section('References')
for i, ref in enumerate([
        'R. T. Fielding, <i>Architectural Styles and the Design of Network-based Software '
        'Architectures</i>, PhD dissertation, University of California, Irvine, 2000.',
        'R. Fielding, M. Nottingham and J. Reschke, “HTTP Semantics”, RFC 9110, IETF, 2022. '
        'https://www.rfc-editor.org/rfc/rfc9110',
        'M. Nottingham and R. Fielding, “Additional HTTP Status Codes”, RFC 6585, IETF, 2012. '
        'https://www.rfc-editor.org/rfc/rfc6585',
        'M. Brooker, “Exponential Backoff and Jitter”, AWS Architecture Blog, 2015. '
        'https://aws.amazon.com/blogs/architecture/exponential-backoff-and-jitter/',
        'M. Claypool and K. Claypool, “Latency and player actions in online games”, '
        '<i>Communications of the ACM</i>, 49(11), pp. 40–45, 2006. doi:10.1145/1167838.1167860',
        'Open Trivia Database, “Trivia API”. https://opentdb.com/api_config.php',
        'M. Kleppmann, A. Wiggins, P. van Hardenberg and M. McGranaghan, “Local-first software: '
        'you own your data, in spite of the cloud”, <i>Onward! 2019</i>. doi:10.1145/3359591.3359737',
        'Google, “Cloud Firestore Security Rules”. https://firebase.google.com/docs/firestore/security/get-started',
        'D. Hardt (ed.), “The OAuth 2.0 Authorization Framework”, RFC 6749, IETF, 2012. '
        'https://www.rfc-editor.org/rfc/rfc6749',
        'M. Jones and D. Hardt, “The OAuth 2.0 Authorization Framework: Bearer Token Usage”, '
        'RFC 6750, IETF, 2012. https://www.rfc-editor.org/rfc/rfc6750',
        'Google, “Manage User Sessions”, Firebase Authentication documentation. '
        'https://firebase.google.com/docs/auth/admin/manage-sessions',
        'P. Helland, “Idempotence is not a medical condition”, <i>ACM Queue</i>, 10(4), 2012. '
        'https://queue.acm.org/detail.cfm?id=2187821',
        'L. Pantel and L. C. Wolf, “On the impact of delay on real-time multiplayer games”, '
        '<i>Proc. NOSSDAV 2002</i>, pp. 23–29.',
        'M. Shapiro, N. Preguiça, C. Baquero and M. Zawirski, “Conflict-free replicated data '
        'types”, <i>SSS 2011</i>, LNCS 6976, pp. 386–400. doi:10.1007/978-3-642-24550-3_29',
        'Redis, “Redis leaderboard”, documentation. '
        'https://redis.io/docs/latest/develop/use-cases/leaderboard/',
        'J. Yan and B. Randell, “A systematic classification of cheating in online games”, '
        '<i>Proc. NetGames 2005</i>, pp. 1–9. doi:10.1145/1103599.1103606',
        'A. Yahyavi and B. Kemme, “Peer-to-peer architectures for massively multiplayer online '
        'games: A survey”, <i>ACM Computing Surveys</i>, 46(1), article 9, 2013.',
], 1):
    story.append(P(f'[{i}] {ref}'))

doc = Report(str(OUT), pagesize=A4, title='Quiz Arena – Final Report',
             author=', '.join(m['name'] for m in TEAM['members']))
frame = Frame(2 * cm, 1.8 * cm, WIDTH, A4[1] - 3.6 * cm, id='f')
doc.addPageTemplates([PageTemplate(id='cover', frames=[frame], autoNextPageTemplate='page'),
                      PageTemplate(id='page', frames=[frame], onPage=footer)])
doc.multiBuild(story)
print('wrote', OUT)
