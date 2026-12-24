# davegooding.com

Personal website built with plain Jekyll and published by GitHub Pages from `master`.

## Content

| Content | Location |
| --- | --- |
| Orbital Notes editions | `_data/orbital_notes.yml` |
| Scientific publications and Astrobites articles | `_data/publications.yml` |
| Selected engineering projects | `_data/projects.yml` |
| Career timeline | `_data/work.yml` |
| Gallery | `_data/gallery.yml` |
| Professional profile and optional contact alias | `_config.yml` |
| Locally hosted posts | `_posts/` |
| Optional future book feature | `_data/book.yml` (disabled) |
| Styles | `assets/css/main.css` |

See [WRITING.md](WRITING.md) for the publication workflow and pre-publication checklist. **This repository is public; do not commit private drafts, even on feature branches.**

## Preview locally

```sh
bundle install
bundle exec jekyll serve
```

Open http://localhost:4000. Jekyll only adds GoatCounter tracking in production builds.

## Validate

```sh
ruby scripts/check_data.rb
ruby scripts/test_newsletter.rb
python3 -m unittest discover -s scripts -p 'test_*.py'
JEKYLL_ENV=production bundle exec jekyll build
python3 scripts/check_site.py
# Optional: probe live outbound links
python3 scripts/check_site.py --external
```

The `Site checks` workflow builds and validates pull requests and changes to `master` without deploying them. External-link probing runs weekly and may be started manually; authentication, throttling and transient network failures are warnings rather than definite broken links. The standard GitHub Pages deployment remains unchanged.

The newsletter's separate RSS feed is `/orbital-notes.xml`. Existing locally hosted posts retain their `/feed.xml` feed.

## Licence and content

See [LICENSE](LICENSE) for the original website software licence. Text, photographs and third-party scientific imagery may have separate rights and attribution requirements; retain the credits on the gallery and project pages and do not assume they are covered by the software licence.
