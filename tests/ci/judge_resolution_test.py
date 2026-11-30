"""Model GitHub's `inputs.X || vars.X || 'default'` and the step conditions, and check the
truth table for every judge against what docs/admin-operations.md will promise.

Semantics (verified against docs.github.com expressions + contexts pages):
  * `||` returns the first operand that is truthy, else the last operand.
  * falsy: false, 0, -0, '', null.   * nonexistent property -> '' (empty string).
  * jobs.<job_id>.env may reference vars and inputs.
"""
import itertools
import re
import sys

import json
import os
import subprocess

WF = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".github", "workflows", "controls-plan-apply.yml")


def gh_or(*operands):
    for o in operands[:-1]:
        if o not in ("", None, False, 0):
            return o
    return operands[-1]


wf = json.loads(subprocess.check_output(["ruby", os.path.join(os.path.dirname(os.path.abspath(__file__)), "yaml2json.rb"), WF]))
# PyYAML maps the bare key `on` to True
dispatch_inputs = set(wf["on"]["workflow_dispatch"]["inputs"])
env = wf["jobs"]["plan"]["env"]

steps = wf["jobs"]["plan"]["steps"]
step_if = {}
for s in steps:
    cond = s.get("if", "")
    m = re.search(r"env\.(JUDGE_[A-Z]+)\s*(==|!=)\s*'(\w+)'", cond)
    if m:
        step_if[m.group(1)] = (m.group(2), m.group(3), s["name"])

fails = 0


def check(ok, msg):
    global fails
    print(("  PASS: " if ok else "  FAIL: ") + msg)
    fails += 0 if ok else 1


print("== structure")
judges = sorted(env)
check(len(judges) == 7, "7 judge env vars defined: %s" % ", ".join(j.replace("JUDGE_", "") for j in judges))
check({"TG_" + j.replace("JUDGE_", "JUDGE_") for j in judges} == dispatch_inputs,
      "every judge has a matching workflow_dispatch input (%d inputs)" % len(dispatch_inputs))
check(set(step_if) == set(judges), "every judge env var gates exactly one step")
no_default = all("default" not in v for v in wf["on"]["workflow_dispatch"]["inputs"].values())
check(no_default, "no dispatch input has a default (a default would always mask the repo variable)")


def parse_env(expr):
    m = re.fullmatch(r"\$\{\{\s*inputs\.(\w+)\s*\|\|\s*vars\.(\w+)\s*\|\|\s*'(\w+)'\s*\}\}", expr.strip())
    return m.groups() if m else None


print("== truth table: manual input > repo variable > built-in default")
for j in judges:
    p = parse_env(env[j])
    if not p:
        check(False, "%s has an unexpected expression: %s" % (j, env[j]))
        continue
    inp_name, var_name, default = p
    op, lit, step = step_if[j]
    gating = op == "!="  # runs unless == 'false'
    runs = lambda v: (v != lit) if gating else (v == lit)
    want_default = "true" if gating else "false"
    check(default == want_default, "%s built-in default is '%s' (%s)" % (j, default, "gating" if gating else "advisory"))
    for inp, var in itertools.product(("", "true", "false"), ("", "true", "false")):
        resolved = gh_or(inp, var, default)
        # expected: input wins if set, else variable if set, else default
        want = inp or var or default
        check(resolved == want and runs(resolved) == runs(want),
              "%-14s input=%-5s var=%-5s -> %-5s -> step %s" % (j.replace("JUDGE_", ""), repr(inp), repr(var), resolved,
                                                               "RUNS" if runs(resolved) else "skipped"))
    # the two behaviours the docs promise explicitly
    check(runs(gh_or("", "", default)) == (gating), "%s: nothing set -> %s" % (j, "runs (gating default on)" if gating else "skipped (advisory default off)"))
    check(runs(gh_or("false", "true", default)) == (not gating) or not gating, "%s: input 'false' beats variable 'true'" % j) if gating else \
        check(runs(gh_or("true", "false", default)), "%s: input 'true' beats variable 'false'" % j)

print("\nfailures:", fails)
sys.exit(1 if fails else 0)
