"""
فاحص بسيط: بيدوّر على أي تعبير `const` جواه AppColors (ده بيعمل خطأ بناء
لأن ألوان الثيم بقت ديناميكية). شغّله: python tools/check_const.py
"""
import re, sys, pathlib

STR = re.compile(r"'(?:\\.|[^'\\])*'|\"(?:\\.|[^\"\\])*\"")
OPEN = {'(': ')', '[': ']', '{': '}'}

def strip_comments(s):
    return re.sub(r'//[^\n]*', '', s)

def match_group(s, i):
    """i على قوس فتح؛ بيرجّع مكان القوس المقفول"""
    stack = []
    n = len(s)
    j = i
    while j < n:
        c = s[j]
        if c in OPEN:
            stack.append(OPEN[c])
        elif c in ')]}':
            if not stack or stack.pop() != c:
                return -1
            if not stack:
                return j
        j += 1
    return -1

def skip_generic(s, i):
    if i < len(s) and s[i] == '<':
        d = 0
        while i < len(s):
            if s[i] == '<': d += 1
            elif s[i] == '>':
                d -= 1
                if d == 0: return i + 1
            i += 1
    return i

def check(path):
    raw = path.read_text(encoding='utf-8')
    s = STR.sub("''", strip_comments(raw))
    bad = []
    for m in re.finditer(r'\bconst\b', s):
        i = m.end()
        while i < len(s) and s[i].isspace(): i += 1
        start = i
        if i >= len(s): continue
        if s[i] in '[{':
            end = match_group(s, i)
        else:
            mm = re.match(r'[A-Za-z_][\w.]*', s[i:])
            if not mm: continue
            k = i + mm.end()
            k = skip_generic(s, k)
            while k < len(s) and s[k].isspace(): k += 1
            if k < len(s) and s[k] == '(':
                end = match_group(s, k)
            else:
                # تعريف: const Type name = ... ;
                end = s.find(';', k)
        if end == -1: continue
        if 'AppColors' in s[start:end]:
            line = s.count('\n', 0, m.start()) + 1
            bad.append(line)
    return bad

root = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else 'lib')
problems = 0
for f in sorted(root.rglob('*.dart')):
    for line in check(f):
        print(f'{f}:{line}  const جواه AppColors')
        problems += 1
print('NO PROBLEMS' if not problems else f'{problems} problem(s)')
sys.exit(1 if problems else 0)
