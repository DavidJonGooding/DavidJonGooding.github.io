# Writing a post

## 1. Create the file

Posts are Markdown files in `_posts/`, named `YYYY-MM-DD-short-slug.md`. The slug becomes the URL:

    _posts/2026-10-12-why-laser-ranging.md  →  /writing/why-laser-ranging/

Start the file with this front matter:

```yaml
---
title: Why laser ranging
description: One sentence. Shown on the index, in Google results and in link previews.
tags: [engineering]        # optional
math: true                 # optional: enables $$ ... $$ and \( ... \) equations
image: /images/posts/why-laser-ranging/cover.png   # optional: social preview image (1200×630)
---
```

Then write in normal Markdown. Useful extras:

- Images: put them in `images/posts/<slug>/` and use `![Alt text](/images/posts/<slug>/fig1.png)`. A line of italics directly under an image renders as a caption.
- Footnotes: `a claim[^1]`, then `[^1]: The source.` at the bottom.
- Code: fenced blocks with a language, e.g. ```` ```python ````.
- Tables: GitHub-style pipe tables.

## 2. Work on it privately (optional)

**This GitHub repository is public.** Jekyll not rendering a draft is not a privacy boundary: committed files, feature branches and pull requests can be visible to anyone. Keep unpublished writing in a private document, local folder or private repository outside this site.

For purely local previews, use a local clone's ignored `_drafts/` folder with no date in the filename, then:

    bundle exec jekyll serve --drafts

Open http://localhost:4000. The ignored folder and CI check are safeguards, not guarantees of confidentiality; never force-add private drafts or sensitive material. When ready for public review, copy only the approved text into `_posts/` with a date prefix.

## 3. Publish

Commit the approved post to a feature branch and open a pull request. After the Site checks pass and the pull request is merged to `master`, GitHub Pages rebuilds. The post appears on the home page, at `/writing/`, in `feed.xml` and in the sitemap automatically.

To write straight from the browser: on GitHub, go to the `_posts/` folder, click **Add file → Create new file**, name it as above, then choose to create a new branch and open a pull request.

## Adding an Orbital Notes edition

LinkedIn remains the publication and subscription platform. After publishing there:

1. Copy the actual article link (a `/pulse/` URL), not its accompanying LinkedIn post.
2. Create a short, original description for the website and identify the publication date.
3. Use the helper from the repository root:

```sh
ruby scripts/newsletter.rb add \
  --title "Article title" \
  --date 2026-12-21 \
  --description "A short summary." \
  --url "https://www.linkedin.com/pulse/article-title/"
```

Use `--dry-run` to preview the output without saving. The helper strips LinkedIn tracking parameters, creates a stable article identifier, prevents duplicate editions and sorts by date. You can specify `--id` explicitly. For a cover image already approved for public use, place it in `images/` and pass `--image /images/example.jpg --image-alt "Meaningful description" --image-width 1200 --image-height 630` using its actual dimensions.

Alternatively, edit `_data/orbital_notes.yml` directly:

```yaml
  - id: article-title
    title: "Article title"
    date: "2026-12-21"
    description: "A short summary."
    url: "https://www.linkedin.com/pulse/article-title/"
```

Keep `id` unchanged once published: it is used for the RSS GUID and analytics. Every new entry is checked for complete metadata, canonical LinkedIn links and duplicate identifiers. Run `ruby scripts/newsletter.rb check`, commit the metadata to a feature branch and open a pull request.

After merging, GitHub Pages updates the Writing page, two recent homepage editions and the [Orbital Notes RSS feed](https://davegooding.com/orbital-notes.xml) from that same data file. No scraping or duplicated article body is needed.

### Analytics

In GoatCounter, the click events are named:

- `orbital-notes-subscribe` — clicks to the newsletter page, **not confirmed subscriptions**.
- `orbital-notes-article-<id>` — clicks to each LinkedIn article.
- `astrobites-article-<slug>` — clicks to the Astrobites archive articles from Writing.

Events use the existing production-only analytics script. No new analytics vendor or cookies are added. See [GoatCounter events](https://www.goatcounter.com/help/events).

## Preparing a future book feature

The optional book feature is disabled by default in `_data/book.yml`. Only after a public announcement is approved, add a public `title`, short `description` and optional `url`, then change `enabled` to `true`. The approved details will appear on the homepage and Writing page. Private titles, drafts and dates should remain outside the public repository.

## Adding to the gallery

1. Put the image in `images/gallery/`. Aim for about 1600 px on the long edge, saved as JPEG at around 80% quality.
2. Add an entry to `_data/gallery.yml`. The order in the file is the order on the page:

```yaml
- src: /images/gallery/station-dusk.jpg
  width: 1600
  height: 1067
  caption: First light
  place: Somewhere dark
  year: 2026
  credit: Photo — Jane Smith   # only if you didn't take it
```

Check the image doesn't show anything the list below rules out, such as site details, equipment close-ups or screens.

## Before publishing: checklist

The site is personal, but the subject matter overlaps with dual-use and export-controlled areas. Check every post:

- [ ] Nothing that isn't already public: stay at the level of published papers, public talks or textbook physics.
- [ ] No station coordinates or site details beyond what's publicly listed (e.g. ILRS station names).
- [ ] No link budgets, laser or detector parameters, measured precision specs, or performance figures for real systems.
- [ ] No customer, partner or prospect names, and no unreleased commercial or funding details.
- [ ] No tracking data or results for specific non-cooperative, military or unidentified objects.
- [ ] Not written on behalf of Foundational, and no company branding.
- [ ] If in doubt, run it past export compliance first.
