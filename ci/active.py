#!/usr/bin/env python3
"""Показывает, какие job-ы и шаги реально сработают при заданных переменных.

    python3 ci/active.py <workflow.yml> VAR=значение [VAR=значение ...]

Понимает только те условия, которые мы сами пишем в шаблоне:
    if: vars.NAME == 'value'   и   if: vars.NAME != 'value'
Остальные if: считаются всегда истинными.
"""
import sys, re

def load_vars(args):
    v = {}
    for a in args:
        if '=' in a:
            k, val = a.split('=', 1)
            v[k] = val
    return v

def cond_ok(cond, v):
    if not cond:
        return True
    c = cond.strip()
    c = re.sub(r'^\$\{\{\s*', '', c)
    c = re.sub(r'\s*\}\}$', '', c)
    c = c.strip()
    for m in re.finditer(r"vars\.([A-Z_]+)\s*(==|!=)\s*'([^']*)'", c):
        name, op, val = m.group(1), m.group(2), m.group(3)
        have = v.get(name, '')
        if op == '==' and have != val:
            return False
        if op == '!=' and have == val:
            return False
    if 'vars.' in c and not re.search(r"vars\.([A-Z_]+)\s*(==|!=)\s*'", c):
        return True
    return True

def main():
    path = sys.argv[1]
    v = load_vars(sys.argv[2:])
    lines = open(path, encoding='utf-8').read().split('\n')
    job = None
    job_if = None
    out = []
    pending_step_if = None
    for i, line in enumerate(lines):
        m = re.match(r'^  ([a-z0-9-]+):\s*$', line)
        if m:
            job = m.group(1); job_if = None; pending_step_if = None
            # ищем if: на уровне job-а в следующих строках до первого шага
            for j in range(i+1, min(i+12, len(lines))):
                mj = re.match(r'^    if:\s*(.+)$', lines[j])
                if mj:
                    job_if = mj.group(1); break
                if lines[j].strip().startswith('- '):
                    break
            continue
        ms = re.match(r'^\s+- name:\s*(.+)$', line)
        if ms:
            name = ms.group(1).strip().strip('"')
            step_if = None
            for j in range(i+1, min(i+8, len(lines))):
                mi = re.match(r'^\s+if:\s*(.+)$', lines[j])
                if mi:
                    step_if = mi.group(1); break
                if re.match(r'^\s+- name:', lines[j]):
                    break
            active = cond_ok(job_if, v) and cond_ok(step_if, v)
            out.append((job, name, active, job_if, step_if))
    for job, name, active, ji, si in out:
        if active:
            print(f'{job}\t{name}')
    print(f'# активно job/шагов: {sum(1 for _,_,a,_,_ in out if a)} из {len(out)}', file=sys.stderr)

main()
