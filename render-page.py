#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
#
# Write <site>/index.html from templates/index.html: the logo, the key
# fingerprint, and a table of the packages read from the repository's
# own Packages index, so the page can never list a version apt does not
# have.
#
# usage: render-page.py <site-dir> <site-url> <fingerprint>
import html
import os
import re
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
# Debug symbols are served, but are not something to install by hand.
HIDDEN = re.compile(r"-dbgsym$")


def vkey(v):
    # Good enough for the plain dotted versions these projects release.
    return [int(x) for x in re.findall(r"\d+", v)]


def packages(site):
    seen = {}
    for root, _, files in os.walk(os.path.join(site, "dists")):
        if "Packages" not in files:
            continue
        with open(os.path.join(root, "Packages"), encoding="utf-8") as f:
            for stanza in f.read().split("\n\n"):
                fields = dict(re.findall(r"^([A-Za-z-]+): (.*)$", stanza, re.M))
                name = fields.get("Package")
                if not name or HIDDEN.search(name):
                    continue
                p = seen.setdefault(name, {"versions": set(), "latest": None, "desc": ""})
                v = fields["Version"]
                p["versions"].add(v)
                if p["latest"] is None or vkey(v) > vkey(p["latest"]):
                    p["latest"] = v
                    p["desc"] = fields.get("Description", "")
    if not seen:
        sys.exit("render-page.py: no packages in the index")
    rows = []
    for name in sorted(seen):
        p = seen[name]
        rows.append(
            "    <tr><td>%s</td><td>%s</td><td>%d</td><td>%s</td></tr>"
            % (html.escape(name), html.escape(p["latest"]), len(p["versions"]), html.escape(p["desc"]))
        )
    return "\n".join(rows)


def main():
    site, url, fpr = sys.argv[1:4]
    fpr = re.sub(r"\s+", "", fpr).upper()
    if not re.fullmatch(r"[0-9A-F]{40}", fpr):
        sys.exit("render-page.py: not a fingerprint: " + fpr)

    def read(name):
        with open(os.path.join(HERE, "templates", name), encoding="utf-8") as f:
            return f.read().strip()

    mark = read("mark.svg")
    out = read("index.html") + "\n"
    subst = {
        "@SITE_URL@": html.escape(url),
        "@FINGERPRINT@": " ".join(fpr[i:i + 4] for i in range(0, 40, 4)),
        "@MARK28@": mark.replace("SIZE", "28"),
        "@MARK22@": mark.replace("SIZE", "22"),
        "@GITHUB_ICON@": read("github.svg"),
        "@PACKAGES@": packages(site),
        "@DATE@": time.strftime("%Y-%m-%d", time.gmtime()),
    }
    for k, v in subst.items():
        out = out.replace(k, v)
    left = re.findall(r"@[A-Z0-9_]+@", out)
    if left:
        sys.exit("render-page.py: unfilled placeholders: " + " ".join(sorted(set(left))))
    with open(os.path.join(site, "index.html"), "w", encoding="utf-8") as f:
        f.write(out)


main()
