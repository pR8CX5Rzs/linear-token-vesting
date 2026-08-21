#!/usr/bin/env python3
import argparse
import os
import subprocess
import sys
from pathlib import Path


def main() -> int:
    parser = argparse.ArgumentParser(description='Compile every Solidity source into ABI and bytecode.')
    parser.add_argument('--check', action='store_true', help='Label the run as a check.')
    parser.add_argument('--out', default='build', help='Output directory.')
    parser.add_argument('--solc', default=os.environ.get('SOLC_BIN', 'solc'), help='Compiler binary.')
    args = parser.parse_args()

    out_dir = Path(args.out)
    out_dir.mkdir(parents=True, exist_ok=True)
    sources = sorted(Path('contracts').glob('*.sol'))
    if not sources:
        print('no solidity sources found', file=sys.stderr)
        return 2

    for source in sources:
        command = [args.solc, '--bin', '--abi', str(source), '-o', str(out_dir), '--overwrite']
        try:
            result = subprocess.run(command, capture_output=True, text=True)
        except FileNotFoundError:
            print(f'compiler not found: {args.solc}', file=sys.stderr)
            return 127
        if result.returncode != 0:
            print(result.stderr, end='', file=sys.stderr)
            return result.returncode

    label = 'checked' if args.check else 'compiled'
    print(f'{label} {len(sources)} source(s) into {out_dir}')
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
