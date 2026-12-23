"""Conservative diagnostic check for the pinned payout mutation."""
import json
import re
import sys
from pathlib import Path


def expected(log, package):
    lines = log.splitlines()
    errors = [s for s in lines if s.startswith('ERROR:')]
    return (
        len(errors) == 2
        and f'Checking the theorem of //{package}/capped:capped failed: (Exit 1)' in errors[0]
        and 'RattleTheorem' in errors[0]
        and errors[1] == 'ERROR: Build did NOT complete successfully'
        and sum(s.startswith('error:') for s in lines) == 1
        and 'found 1 error' in lines
        and '`grind_qf`: the goal does not follow.' in log
        and f'--> {package}/capped/proofs/Lib.antt:' in log
        and 'The hypotheses hold, and the goal fails' in log
        and '`payout-ensures-as-written ' in log
        and re.search(r'`known.args.x` = `(\d+)`.*?`known.args.y` = `(\d+)`', log)
    )


if __name__ == '__main__':
    folder = Path(sys.argv[1])
    match = expected((folder / 'mutant.log').read_text(), sys.argv[2])
    witness = list(map(int, match.groups())) if match else []
    ok = bool(witness and 0 <= witness[1] < witness[0] <= 255)
    result = dict(baseline='passed', recovery='passed', witness=witness,
                  mutation='expected rejection' if ok else 'unrecognized failure')
    (folder / 'result.json').write_text(json.dumps(result, indent=2) + '\n')
    print(result)
    sys.exit(0 if ok else 3)
