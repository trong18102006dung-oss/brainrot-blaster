#!/usr/bin/env python3
"""Quick shape validator for TaskSpec and Handoff JSON. No runtime/engine QA."""
import json
import pathlib
import sys

SPEC_REQUIRED = {
    'task_id': str, 'title': str, 'owner_role': str, 'goal': str,
    'scope': list, 'out_of_scope': list, 'inputs': list, 'source_of_truth': list,
    'allowed_paths': list, 'forbidden_actions': list, 'dependencies': list,
    'risk_level': str, 'acceptance_criteria': list, 'verification': list,
    'evidence_required': list, 'handoff_to': str, 'state': str
}
HANDOFF_REQUIRED = {
    'task_id': str, 'from_role': str, 'to_role': str, 'status': str,
    'changed_files': list, 'tests': list, 'evidence': list,
    'remaining_work': list, 'blockers': list
}


def validate(path):
    file = pathlib.Path(path)
    data = json.loads(file.read_text(encoding='utf-8'))
    required = SPEC_REQUIRED if 'allowed_paths' in data else HANDOFF_REQUIRED
    errors = [f'{name}: expected {typ.__name__}' for name, typ in required.items()
              if not isinstance(data.get(name), typ)]
    if data.get('status') == 'VERIFIED' and not data.get('evidence'):
        errors.append('VERIFIED requires evidence entries')
    if data.get('task_id') and not data['task_id'].startswith('TASK-'):
        errors.append('task_id must begin with TASK-')
    return errors


def main():
    if len(sys.argv) < 2:
        print('Usage: validate_contracts.py TASK_SPEC.json [HANDOFF.json...]')
        return 2
    any_errors = False
    for arg in sys.argv[1:]:
        try:
            errors = validate(arg)
        except (OSError, json.JSONDecodeError) as e:
            errors = [str(e)]
        print(f'{arg}: ' + ('PASS (shape only)' if not errors else 'FAIL: ' + '; '.join(errors)))
        any_errors = any_errors or bool(errors)
    return 1 if any_errors else 0


if __name__ == '__main__':
    raise SystemExit(main())
