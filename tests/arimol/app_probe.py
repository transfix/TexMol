"""A probe program in arimol's context (tests/arimol/run.sh), as bin/arimol --app runs one:
ariglx run --python-path share/arimol/python app_probe.py. It loads arimol, adds a function the
document's programs call, and on the first frame has a program call it and show the answer in the
status line."""

import arimol

host = arimol.start()


@host.function("probe-label")
def probe_label(x):
    return "app_probe: twice %d = %d" % (x, 2 * x)


shown = []


def first_frame(dt):
    if not shown:
        shown.append(dt)
        host.run_program('(state-set "app.status" (probe-label 21))')


host.on_frame(first_frame)
host.run()
