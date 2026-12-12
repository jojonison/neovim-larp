"""Create a separate GNOME Terminal profile without changing the default."""
from gi.repository import Gio
import uuid
import subprocess
import shutil

profiles = Gio.Settings.new('org.gnome.Terminal.ProfilesList')
ids = profiles.get_strv('list')
def profile(key):
    return Gio.Settings.new_with_path('org.gnome.Terminal.Legacy.Profile',
        '/org/gnome/terminal/legacy/profiles:/:' + key + '/')

if any(profile(key).get_string('visible-name') == 'Gruvbox' for key in ids):
    raise SystemExit('Gruvbox already exists. Leaving it unchanged.')
key = str(uuid.uuid4())
p = profile(key)
p.delay()
p.set_string('visible-name', 'Gruvbox')
font = 'JetBrainsMono Nerd Font Mono'
if shutil.which('fc-list') and font in subprocess.check_output(
        ['fc-list', ':', 'family'], text=True).replace(',', '\n').splitlines():
    p.set_boolean('use-system-font', False)
    p.set_string('font', font + ' 11')
p.set_boolean('use-theme-colors', False)
p.set_boolean('use-theme-transparency', False)
p.set_boolean('use-transparent-background', True)
p.set_int('background-transparency-percent', 15)
p.set_string('background-color', '#282828')
p.set_string('foreground-color', '#ebdbb2')
p.set_boolean('cursor-colors-set', True)
p.set_string('cursor-background-color', '#fabd2f')
p.set_string('cursor-foreground-color', '#282828')
p.set_boolean('highlight-colors-set', True)
p.set_string('highlight-background-color', '#504945')
p.set_string('highlight-foreground-color', '#fbf1c7')
p.set_strv('palette', ['#'+c for c in """
282828 cc241d 98971a d79921 458588 b16286 689d6a a89984
928374 fb4934 b8bb26 fabd2f 83a598 d3869b 8ec07c ebdbb2""".split()])
p.apply()
profiles.set_strv('list', ids + [key])
Gio.Settings.sync()
print(key, profiles.get_string('default'), p.get_int('background-transparency-percent'))
