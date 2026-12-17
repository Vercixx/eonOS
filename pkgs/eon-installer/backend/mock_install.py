#!/usr/bin/env python3
import json
import os
import sys
import time

from eon_install import STEPS


def emit(**event):
	print(json.dumps(event), flush=True)


def main():
	json.loads(sys.stdin.readline())
	fail = os.environ.get('EON_MOCK_FAIL')
	delay = float(os.environ.get('EON_MOCK_DELAY', '1.5'))
	emit(steps=[{'id': i, 'label': label} for i, label in STEPS])
	for step, _ in STEPS:
		emit(step=step, state='start')
		for i in range(20):
			print(f'\x1b[1;32m==>\x1b[0m {step}: 0%\r\x1b[1;32m==>\x1b[0m {step}: mock line {i + 1}\r', file=sys.stderr, flush=True)
			time.sleep(delay / 20)
		if step == fail:
			emit(step=step, state='error', msg=f'Mock failure in step "{step}"')
			sys.exit(1)
	emit(state='finished')


if __name__ == '__main__':
	main()
