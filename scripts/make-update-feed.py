"""Writes update.json, the small file installed apps read to find a release.

Usage: make-update-feed.py <tag> <owner/repository> <apk>... > update.json

It has the same shape as GitHub's "latest release" answer, so one reader in the
app understands both.
"""
import json
import os
import sys


def feed(tag, repository, files):
    base = f'https://github.com/{repository}/releases'
    return {
        'tag_name': tag,
        'html_url': f'{base}/tag/{tag}',
        'assets': [
            {
                'name': os.path.basename(f),
                'browser_download_url': f'{base}/download/{tag}/{os.path.basename(f)}',
                'size': os.path.getsize(f),
            }
            for f in files
        ],
    }


if __name__ == '__main__':
    print(json.dumps(feed(sys.argv[1], sys.argv[2], sys.argv[3:]), indent=1))
