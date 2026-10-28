#!/usr/bin/env python3
import os
import sys

query = os.environ.get ('FZF_QUERY', '')
mode = sys.argv[1] if len (sys.argv) > 1 else 'complete'

# Shift-Tab: remove one path component
if (mode == 'up'):
    path = query.rstrip ('/')
    print (path.rsplit ('/', 1)[0] + '/' if '/' in path else '')
    sys.exit (0)

if (not query):
    print (query)
    sys.exit (0)

# Special case: parent directory
if (query == '..'):
    print ('../')
    sys.exit (0)

# Split the typed path into directory and unfinished name
parent, slash, fragment = query.rpartition ('/')
directory = (parent or '/') if slash else '.'

try:
    with os.scandir (directory) as entries:
        matches = [
            (entry.name, entry.is_dir ())
            for entry in entries
            if entry.name.startswith (fragment)
        ]
except OSError:
    print (query)
    sys.exit (0)

if (not matches):
    print (query)

# An exact directory name can be completed with /
elif (any (name == fragment and is_dir for name, is_dir in matches)):
    print (query + '/')

else:
    # Longest common prefix of the matching names
    prefix = os.path.commonprefix ([name for name, _ in matches])

    if (len (prefix) <= len (fragment)):
        print (query)
    else:
        result = (parent + slash if slash else '') + prefix

        # Unique directory: append / so the next Tab enters it
        if (len (matches) == 1 and matches[0][1]):
            result += '/'

        print (result)
