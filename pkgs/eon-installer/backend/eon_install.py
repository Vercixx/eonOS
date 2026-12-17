#!/usr/bin/env python3
import asyncio
import json
import os
import re
import shlex
import shutil
import sys
from pathlib import Path
from types import SimpleNamespace

STEPS = [
	('disk', 'Partitioning disk'),
	('base', 'Installing base system'),
	('desktop', 'Installing eonOS desktop'),
	('user', 'Creating your account'),
	('boot', 'Installing bootloader'),
	('configure', 'Configuring system'),
]
PACKAGES = ['eon-desktop', 'pipewire-jack', 'tesseract-data-eng']
SERVICES = ['NetworkManager', 'bluetooth', 'greetd']
USER_SERVICES = ['ydotool']
GROUPS = ['video', 'i2c', 'input']
NON_LATIN = {'am', 'ara', 'bg', 'by', 'ge', 'gr', 'il', 'in', 'ir', 'kg', 'kz', 'la', 'mk', 'mn', 'rs', 'ru', 'th', 'ua'}
MOUNTPOINT = Path('/mnt')
# Same limit as minDiskBytes in qml/Installer.qml
MIN_DISK_BYTES = 32 * 10**9


def emit(out, **event):
	out.write(json.dumps(event) + '\n')


def validate(cfg):
	if not re.fullmatch(r'[a-z_][a-z0-9_-]{0,31}', cfg['username']):
		raise ValueError('Invalid username')
	if not re.fullmatch(r'[A-Za-z0-9][A-Za-z0-9-]{0,62}', cfg['hostname']):
		raise ValueError('Invalid computer name')
	if not cfg['password']:
		raise ValueError('Empty password')
	for key in ('timezone', 'locale', 'keyboard'):
		if not re.fullmatch(r'[A-Za-z0-9_+./@-]+', cfg[key]):
			raise ValueError(f'Invalid {key}')
	with open(cfg['disk'], 'rb') as disk:
		if disk.seek(0, os.SEEK_END) < MIN_DISK_BYTES:
			raise ValueError(f'eonOS cannot be installed on this disk. {MIN_DISK_BYTES // 10**9} GB of space is required.')


def xkb(layout):
	if layout in NON_LATIN:
		return f'us,{layout}', 'grp:alt_shift_toggle'
	return layout, ''


def write_keyboard(cfg):
	layouts, options = xkb(cfg['keyboard'])
	xorg = MOUNTPOINT / 'etc/X11/xorg.conf.d/00-keyboard.conf'
	xorg.parent.mkdir(parents=True, exist_ok=True)
	xorg.write_text(
		'Section "InputClass"\n'
		'        Identifier "system-keyboard"\n'
		'        MatchIsKeyboard "on"\n'
		f'        Option "XkbLayout" "{layouts}"\n'
		+ (f'        Option "XkbOptions" "{options}"\n' if options else '')
		+ 'EndSection\n'
	)
	hypr = MOUNTPOINT / 'home' / cfg['username'] / '.config/hypr/custom/general.lua'
	with hypr.open('a') as f:
		f.write(f'\nhl.config({{ input = {{ kb_layout = "{layouts}", kb_options = "{options}" }} }})\n')


def seed_greeter(user):
	rel = Path('var/lib/ii-greeter/users', user)
	shutil.copy(MOUNTPOINT / 'usr/share/ii/quickshell/ii/assets/images/default_wallpaper.png', MOUNTPOINT / rel / 'wallpaper.png')
	(MOUNTPOINT / rel / 'config.json').write_text(json.dumps({'background': {'wallpaperPath': f'/{rel}/wallpaper.png'}}))


def console_keymap(layout):
	return layout if any(Path('/usr/share/kbd/keymaps').rglob(f'{layout}.map.gz')) else 'us'


def install(cfg, step):
	from archinstall.lib.args import ArchConfig, Arguments
	from archinstall.lib.disk.default_layouts import suggest_single_disk_layout
	from archinstall.lib.disk.device_handler import device_handler
	from archinstall.lib.disk.filesystem import FilesystemHandler
	from archinstall.lib.hardware import SysInfo
	from archinstall.lib.installer import Installer
	from archinstall.lib.models.bootloader import BootloaderConfiguration
	from archinstall.lib.models.device import DiskLayoutConfiguration, DiskLayoutType, FilesystemType
	from archinstall.lib.plugins import plugins

	plugins['eon'] = SimpleNamespace(on_pacstrap=lambda packages: [*packages, '--noprogressbar'])

	user = cfg['username']
	config = ArchConfig.from_config({
		'hostname': cfg['hostname'],
		'timezone': cfg['timezone'],
		'locale_config': {'sys_lang': cfg['locale'], 'sys_enc': 'UTF-8', 'kb_layout': console_keymap(cfg['keyboard'])},
		'users': [{'username': user, '!password': cfg['password'], 'sudo': True, 'groups': GROUPS}],
	}, Arguments(silent=True))
	boot = BootloaderConfiguration.get_default(SysInfo.has_uefi())

	step('disk')
	device = device_handler.get_device(Path(cfg['disk']))
	if device is None:
		raise ValueError(f'Disk not found: {cfg["disk"]}')
	layout = asyncio.run(suggest_single_disk_layout(device, FilesystemType.EXT4, separate_home=False))
	disk_config = DiskLayoutConfiguration(DiskLayoutType.Default, [layout])
	FilesystemHandler(disk_config).perform_filesystem_operations()

	step('base')
	with Installer(MOUNTPOINT, disk_config, kernels=['linux'], silent=True) as installation:
		installation.mount_ordered_layout()
		installation.sanity_check(skip_ntp=True)
		installation.minimal_installation(hostname=config.hostname, locale_config=config.locale_config)

		step('desktop')
		installation.add_additional_packages(PACKAGES)

		step('user')
		installation.create_users(config.auth_config.users)

		step('boot')
		preset = MOUNTPOINT / 'etc/mkinitcpio.d/linux.preset'
		preset.write_text(preset.read_text().replace('/usr/share/systemd/bootctl/splash-arch.bmp', '/usr/share/eon/splash.bmp'))
		installation.add_bootloader(boot.bootloader, boot.uki, boot.removable)

		step('configure')
		installation.set_timezone(config.timezone)
		installation.activate_time_synchronization()
		installation.enable_service(SERVICES)
		installation.arch_chroot(f'systemctl --global enable {" ".join(USER_SERVICES)}')
		installation.arch_chroot(f'usermod -s /usr/bin/fish {shlex.quote(user)}')
		installation.arch_chroot(f'install -d -m2750 -o {shlex.quote(user)} -g greeter /var/lib/ii-greeter/users/{shlex.quote(user)}')
		seed_greeter(user)
		installation.arch_chroot(f'chown -R {shlex.quote(user)}:greeter /var/lib/ii-greeter/users/{shlex.quote(user)}')
		write_keyboard(cfg)
		installation.genfstab()


def main():
	out = os.fdopen(os.dup(1), 'w', buffering=1)
	os.dup2(2, 1)
	sys.stdout.reconfigure(line_buffering=True)
	cfg = json.loads(sys.stdin.readline())
	emit(out, steps=[{'id': i, 'label': label} for i, label in STEPS])

	current = None

	def step(name):
		nonlocal current
		current = name
		emit(out, step=name, state='start')

	try:
		validate(cfg)
		install(cfg, step)
	except Exception as err:
		emit(out, step=current, state='error', msg=str(err))
		sys.exit(1)
	emit(out, state='finished')


if __name__ == '__main__':
	main()
