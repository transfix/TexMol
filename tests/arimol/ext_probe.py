"""A probe extension (tests/arimol/run.sh): ARIMOL_EXTENSIONS=ext_probe, with this directory on
the host's --python-path. On arimol's first frame it shows, in the status line, that it ran in
arimol's context and what the data browser holds."""

import arimol


def setup(host):
    frames = []

    def first_frame(dt):
        if frames:
            return
        frames.append(dt)
        arimol.status("ext_probe: %d frame, %d datasets" % (len(frames), len(arimol.datasets())))

    host.on_frame(first_frame)
