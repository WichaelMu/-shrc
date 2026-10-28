#!/usr/bin/env python3
"""Interactive directory browser / recursive fuzzy finder for classic Vim + fzf.

Usage: fzf-path.py MODE IGNORE_FILE SESSION_DIR [SELECTED_ENTRY]

SESSION_DIR contains: cwd (directory being browsed), base (original Vim cwd),
mode ("dir" for immediate children, "all" for recursive traversal).

The Python script produces either a list of candidates, a new fzf query, a new
prompt, or an fzf action expression depending on MODE.
"""
import fnmatch
import os
from pathlib import Path
import shlex
import sys


def load_state():
    session = Path(sys.argv[3])
    current = Path((session / 'cwd').read_text().strip()).resolve()
    base = Path((session / 'base').read_text().strip()).resolve()
    try:
        mode = (session / 'mode').read_text().strip()
    except FileNotFoundError:
        mode = 'dir'
    return session, current, base, mode if mode in ('dir', 'all') else 'dir'


def store_dir(session, directory):
    (session / 'cwd').write_text(str(directory.resolve()) + '\n')


def ignored_rules():
    try:
        return [line.strip() for line in Path(sys.argv[2]).read_text().splitlines()
                if line.strip() and not line.lstrip().startswith('#')]
    except FileNotFoundError:
        return []


RULES = []


def is_ignored(path, is_dir, base):
    # Plain globs match any basename; slash patterns match a path suffix.
    # Directory-only rules (trailing '/') are evaluated before descending.
    rel = os.path.relpath(path, base).replace(os.sep, '/').rstrip('/')
    name = path.name
    for rule in RULES:
        dir_only = rule.endswith('/')
        glob = rule.rstrip('/')
        if not glob or (dir_only and not is_dir):
            continue
        if '/' not in glob:
            if fnmatch.fnmatchcase(name, glob):
                return True
        elif glob.startswith('/'):
            if fnmatch.fnmatchcase(rel, glob.lstrip('/')):
                return True
        else:
            parts = rel.split('/')
            if any(fnmatch.fnmatchcase('/'.join(parts[i:]), glob)
                   for i in range(len(parts))):
                return True
    return False


def sort_key(value):
    return (value.casefold(), value)


def children(current, base):
    """One level only: hidden directories first, then files, alphabetically."""
    directories, files = [], []
    try:
        with os.scandir(current) as items:
            for entry in items:
                try:
                    is_dir = entry.is_dir()
                except OSError:
                    continue
                path = Path(entry.path)
                if is_ignored(path, is_dir, base):
                    continue
                (directories if is_dir else files).append(
                    entry.name + ('/' if is_dir else ''))
    except OSError:
        return []
    return sorted(directories, key=sort_key) + sorted(files, key=sort_key)


def recursive_entries(current, base):
    """Walk from the active browse directory, skipping ignored subtrees.

    Results are relative to that directory; directories are always marked '/'.
    Do not recurse into symlinks, to avoid cycles and surprising huge scans.
    """
    dirs, files = [], []
    stack = [current]
    while stack:
        parent = stack.pop()
        try:
            with os.scandir(parent) as items:
                entries = list(items)
        except OSError:
            continue
        for entry in entries:
            try:
                is_dir = entry.is_dir()
                path = Path(entry.path)
                if is_ignored(path, is_dir, base):
                    continue
                rel = path.relative_to(current).as_posix()
                if is_dir:
                    dirs.append(rel + '/')
                    if not entry.is_symlink():
                        stack.append(path)
                else:
                    files.append(rel)
            except (OSError, ValueError):
                continue
    return sorted(dirs, key=sort_key) + sorted(files, key=sort_key)


def match_names(directory, fragment, base):
    return [entry for entry in children(directory, base)
            if entry.rstrip('/').startswith(fragment)]


def complete(query, selection, session, current, base, mode):
    # Unique fuzzy match: Tab enters a directory even when the query only
    # matches some middle characters. Tab never opens a file.
    if os.environ.get('FZF_MATCH_COUNT') == '1' and selection:
        candidate = (current / selection.rstrip('/')).resolve()
        if selection.endswith('/') and candidate.is_dir() and not is_ignored(candidate, True, base):
            store_dir(session, candidate)
            return ''
        if candidate.is_file():
            return selection

    if not query:
        return ''

    # A typed relative path (including ../ and ../../) is resolved against
    # the current directory rather than Vim's original working directory.
    if query.endswith('/'):
        candidate = (current / query).resolve()
        if candidate.is_dir() and not is_ignored(candidate, True, base):
            store_dir(session, candidate)
            return ''

    if query in ('.', '..'):
        candidate = (current / query).resolve()
        if candidate.is_dir():
            store_dir(session, candidate)
            return ''

    parent, sep, fragment = query.rpartition('/')
    target = (current / parent).resolve() if sep else current
    if not target.is_dir():
        return query
    matches = match_names(target, fragment, base)
    if not matches:
        return query

    # An exact directory match takes precedence over names sharing its prefix.
    exact = next((value for value in matches
                  if value.endswith('/') and value[:-1] == fragment), None)
    if exact is not None:
        store_dir(session, target / exact[:-1])
        return ''

    common = os.path.commonprefix([value.rstrip('/') for value in matches])
    if mode == 'dir' and len(matches) == 1 and matches[0].endswith('/'):
        store_dir(session, target / matches[0][:-1])
        return ''
    if len(common) > len(fragment):
        return (parent + '/' if sep else '') + common
    return query


def up(query, session, current):
    if query:
        stripped = query.rstrip('/')
        return stripped.rsplit('/', 1)[0] + '/' if '/' in stripped else ''
    store_dir(session, current.parent)
    return ''


def prompt(current, base, mode):
    rel = os.path.relpath(current, base)
    location = './' if rel == '.' else rel.rstrip('/') + '/'
    return ('[ALL] ' if mode == 'all' else '[DIR] ') + location + ' > '


def shell_command(operation):
    return shlex.join([sys.executable, str(Path(__file__).resolve()), operation,
                       str(Path(sys.argv[2]).resolve()), sys.argv[3]])


def reload_actions(clear_query=False):
    parts = []
    if clear_query:
        parts.append('change-query()')
    parts.extend(('reload(' + shell_command('list') + ')',
                  'transform-prompt(' + shell_command('prompt') + ')'))
    return '+'.join(parts)


def enter(selection, session, current, base):
    if selection.endswith('/'):
        candidate = (current / selection[:-1]).resolve()
        if candidate.is_dir() and not is_ignored(candidate, True, base):
            store_dir(session, candidate)
            return reload_actions(clear_query=True)
    return 'accept'


def toggle(session, mode):
    (session / 'mode').write_text('dir\n' if mode == 'all' else 'all\n')
    # Preserve the current query so toggling does not throw away the search.
    return reload_actions()


def main():
    if len(sys.argv) < 4:
        raise SystemExit('usage: fzf-path.py OPERATION IGNORE_FILE SESSION_DIR [ENTRY]')
    operation = sys.argv[1]
    session, current, base, mode = load_state()
    global RULES
    RULES = ignored_rules()
    query = os.environ.get('FZF_QUERY', '')

    if operation == 'list':
        results = children(current, base) if mode == 'dir' else recursive_entries(current, base)
        for name in results:
            print(name)
    elif operation == 'tab':
        print(complete(query, sys.argv[4] if len(sys.argv) > 4 else '',
                       session, current, base, mode))
    elif operation == 'up':
        print(up(query, session, current))
    elif operation == 'prompt':
        print(prompt(current, base, mode))
    elif operation == 'enter':
        selection = sys.argv[4] if len(sys.argv) > 4 else ''
        print(enter(selection, session, current, base))
    elif operation == 'toggle':
        print(toggle(session, mode))
    else:
        raise SystemExit('invalid operation: ' + operation)


if __name__ == '__main__':
    main()
