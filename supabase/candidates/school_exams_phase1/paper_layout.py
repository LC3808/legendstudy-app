"""Typeset reviewed local fragments only. Never compile raw OCR or external input."""
import re
from decimal import Decimal
from essay_lab.school_content_v2 import inline_math


def latex(s):
    """Small shared subset for reviewed polynomial/integral questions. Fail closed."""
    if not re.fullmatch(r'[a-zA-Z0-9 ".,()+*/^_<>={}\[\]\x27-]+', s):
        raise ValueError('Unknown notation')
    s = s.replace('"', '').replace('<=', r'\leq ').replace('>=', r'\geq ')
    s = s.replace('{', r'\{').replace('}', r'\}')
    s = s.replace('(f(x)+1)/x', r'\frac{f(x)+1}{x}')
    s = re.sub(r'(\d+)/(\d+)', r'\\frac{\1}{\2}', s)
    s = re.sub(r'integral_(?:\((-\d+)\)|(\d+))\^([a-z0-9])',
               lambda m: r'\int_{'+(m[1] or m[2])+'}^{'+m[3]+'} ', s)
    for a, b in [('alpha', r'\alpha '), ('beta', r'\beta '), ('infinity', r'\infty '), ('dif ', r'\,d')]:
        s = s.replace(a, b)
    while 'abs(' in s:
        i = s.rindex('abs(')
        depth = 1
        for j in range(i+4, len(s)):
            depth += (s[j] == '(')-(s[j] == ')')
            if not depth:
                break
        if depth:
            raise ValueError('Unclosed absolute value')
        s = s[:i]+'|'+s[i+4:j]+'|'+s[j+1:]
    if 'integral' in s or re.search(r'(?<![a-zA-Z])/(?!s)', s):
        raise ValueError(s)
    return inline_math(s)


def fragment(blocks):
    pieces = []
    for b in blocks:
        s = b['content']
        if b['kind'] == 'math':
            if latex(s) != b['latex']:
                raise ValueError('Math drift')
            pieces.append('$'+s+'$')
        elif b['kind'] == 'text' and not any(ch in s for ch in '#$[]\\'):
            pieces.append(s)
        else:
            raise ValueError('Unsafe fragment')
    return ''.join(pieces)


def layout(items):
    parts = []
    previous = None
    for q in items:
        p, n = q['page'], q['number']
        if previous is not None:
            if previous != p:
                parts.append('#v(.35fr)\n#pagebreak()')
            else:
                parts.append('#v(1fr)\n#line(length:100%,stroke:.4pt+rgb("bccbcd"))\n#v(2mm)')
        previous = p
        stem = fragment(q['stem'])
        if '각각 $x_' in stem:
            stem = stem.replace('각각 $x_', '각각 #linebreak() $x_')
        parts.append(f'#grid(columns:(10mm,1fr,13mm), [#text(fill:teal,size:14pt,weight:"bold")[{int(n):02}]], [{stem}],align(right)[#text(size:9pt,fill:teal)[{Decimal(q["points"]):.1f}점]])')
        if q['graph']:
            parts.append(f'#align(center,image("assets/plot{int(n)}.png",height:{int(q["graph"]["height_mm"])}mm))')
        body = q['conditions'] or q.get('statements')
        if body:
            parts.append('#block(width:100%,inset:8pt,stroke:.5pt+rgb("a8bdbd"),radius:3pt)[#set text(size:10.5pt)\n'+'\n\n'.join(map(fragment, body))+']')
        if [c['id'] for c in q['choices']] != list('12345'):
            raise ValueError('Check choices')
        options = []
        for label, option in zip('①②③④⑤', q['choices']):
            value = option['text']
            if re.fullmatch('[ㄱ-ㅎ, ]+', value):
                value = value.replace(',', ', ')
            else:
                if latex(value) != option['latex']:
                    raise ValueError('Choice drift')
                value = '$'+value+'$'
            options.append('['+label+'  '+value+']')
        parts.append('#v(2mm)\n#pad(left:10mm)[#grid(columns:(1fr,)*5,'+','.join(options)+')]')
    return '\n'.join(parts)
