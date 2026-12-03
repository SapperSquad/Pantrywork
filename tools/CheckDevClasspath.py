#!/usr/bin/env python
"""Cross-check build.gradle's dev-run classpath against the jars actually on disk.

WHY THIS EXISTS
---------------
Gradle's `runtimeOnly files('tools/work/jars/foo.jar')` does NOT fail when the path
does not exist. The entry is simply dropped from the resolved classpath, FML never
discovers that mod, and `runServer` boots happily WITHOUT it. Every suite assertion
scoped to that mod then becomes unanswerable, and CountSuite scores an unanswerable
line as "expected" rather than "failed" - so a dev boot missing a dozen mods can
still read as a clean run.

That is exactly what had happened by 0.11.0: the Phase 1 refresh moved 13 jars to
new versions in tools/work/jars, build.gradle kept pointing at the old filenames,
and nothing compared the two. Found by hand; it must never need finding by hand again.

WHAT IT CHECKS
--------------
  1. Every 'tools/work/jars/<file>' path in build.gradle exists on disk.      [FATAL]
  2. Every jar on disk is either pinned in build.gradle or explicitly waived  [WARN]
     in WAIVED below (Farmer's Delight resolves from Modrinth maven instead).
  3. No two pinned paths are the same mod at two different versions.          [FATAL]

Exit 0 = clean. Exit 1 = at least one FATAL. Warnings never fail the run: a jar on
disk that nothing loads is a judgment call (see cloth-config at 0.11.0), not a bug.

USAGE
    python -I tools/CheckDevClasspath.py                 # modern leg, default paths
    python -I tools/CheckDevClasspath.py build.gradle tools/work/jars
"""
import os
import re
import sys

# Jars deliberately present on disk but not pinned in build.gradle.
# Farmer's Delight is resolved from Modrinth maven via the farmers_delight_version
# property, so it is BOTH on disk (as the generator's measurement base) and on the
# classpath (from maven). Keep the two in step by hand; see check 4 below.
WAIVED = ("FarmersDelight-",)


def mod_key(filename):
    """Collapse a jar filename to something stable across version bumps."""
    stem = filename[:-4] if filename.lower().endswith(".jar") else filename
    # cut at the first run of digits that looks like a version
    stem = re.split(r"[-_+]+(?:neoforge|NEOFORGE|NEO-FORGE|mc)?[-_+]*v?\d", stem)[0]
    return stem.lower().strip("-_+.")


def main(argv):
    gradle_path = argv[1] if len(argv) > 1 else "build.gradle"
    jars_dir = argv[2] if len(argv) > 2 else os.path.join("tools", "work", "jars")

    if not os.path.isfile(gradle_path):
        print("FATAL  no such file: %s" % gradle_path)
        return 1
    if not os.path.isdir(jars_dir):
        print("FATAL  no such directory: %s" % jars_dir)
        return 1

    with open(gradle_path, encoding="utf-8") as fh:
        gradle = fh.read()

    # Only count real classpath entries, not filenames inside comments.
    pinned = []
    for line in gradle.splitlines():
        if line.lstrip().startswith("//"):
            continue
        pinned.extend(re.findall(r"tools/work/jars/([^'\"]+\.jar)", line))

    on_disk = sorted(f for f in os.listdir(jars_dir) if f.lower().endswith(".jar"))
    fatal = []
    warn = []

    # 1. pinned paths that do not exist
    for rel in pinned:
        if not os.path.isfile(os.path.join(jars_dir, rel)):
            by_key = [f for f in on_disk if mod_key(f) == mod_key(rel)]
            hint = (" -> on disk: %s" % ", ".join(by_key)) if by_key else \
                   " -> nothing on disk looks like this mod"
            fatal.append("pinned but MISSING: %s%s" % (rel, hint))

    # 2. jars on disk that nothing pins
    pinned_set = set(pinned)
    for f in on_disk:
        if f in pinned_set or f.startswith(WAIVED):
            continue
        warn.append("on disk but UNPINNED (nothing loads it): %s" % f)

    # 3. same mod pinned twice at different versions
    seen = {}
    for rel in pinned:
        seen.setdefault(mod_key(rel), set()).add(rel)
    for key, files in sorted(seen.items()):
        if len(files) > 1:
            fatal.append("mod %r pinned at %d versions at once: %s"
                         % (key, len(files), ", ".join(sorted(files))))

    # 4. the maven-resolved Farmer's Delight must match the jar on disk
    prop_path = os.path.join(os.path.dirname(gradle_path) or ".", "gradle.properties")
    if os.path.isfile(prop_path):
        with open(prop_path, encoding="utf-8") as fh:
            props = fh.read()
        m = re.search(r"^farmers_delight_version=(.+)$", props, re.M)
        fd_disk = [f for f in on_disk if f.startswith("FarmersDelight-")]
        if m and fd_disk:
            want = "FarmersDelight-%s.jar" % m.group(1).strip()
            if want not in fd_disk:
                fatal.append(
                    "farmers_delight_version=%s resolves %s from maven, but the jar set "
                    "holds %s - the dev boot would load a DIFFERENT Farmer's Delight than "
                    "the payload was generated from"
                    % (m.group(1).strip(), want, ", ".join(fd_disk)))

    print("%s: %d pinned jar paths; %s: %d jars" %
          (gradle_path, len(pinned), jars_dir, len(on_disk)))
    print()
    print("== FATAL")
    for line in fatal:
        print("  " + line)
    if not fatal:
        print("  none")
    print()
    print("== WARNINGS (not failures)")
    for line in warn:
        print("  " + line)
    if not warn:
        print("  none")
    print()
    print("SUMMARY  %d fatal, %d warning(s)" % (len(fatal), len(warn)))
    return 1 if fatal else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
