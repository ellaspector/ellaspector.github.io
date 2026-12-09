# ellaspector.com

A static copy of the old Wix site. It has the same pages, addresses, text, images, layout and videos, and doesn't depend on Wix.

## What's here

| Folder | What it is |
|---|---|
| `site/` | **The website.** This is the folder you upload to the host. |
| `site/assets/img/` | Every image, framed exactly as on Wix (2× resolution for sharp screens) |
| `site/assets/files/` | The 3 PDF catalogues that were stored on Wix |
| `site/assets/video/offscreen-the-cave.mp4` | The Offscreen video (the only video Wix hosted itself) |
| `source/pages/*.json` | Each page's content and layout, captured from Wix |
| `tools/` | Scripts that rebuild the pages, download media and check links |
| `backup/originals/` | Full-size originals of all 107 images (602 MB). This is a backup and isn't uploaded. |

All other videos are still embedded from your Vimeo and YouTube accounts, so nothing changes there.

## Preview on your computer

```bash
cd "/Users/ellaspector/Documents/Claude Projects/ellaspector.com"
ruby -run -e httpd site -p 8080
```

Then open http://localhost:8080.

## How it is published (GitHub Pages, free, no badge)

This whole project folder is a GitHub repository named `<your-username>.github.io`. Every time you push changes, `.github/workflows/pages.yml` publishes the `site` folder automatically. Naming the repository `<your-username>.github.io` makes the site live at the address root, so links like `/about` work before the domain is connected.

GitHub Pages can't do server redirects, so the old Wix addresses `/contact`, `/downright-lie` and `/home` are small pages that forward visitors instantly (made by `tools/build.rb`).

To publish a change: edit, run `ruby tools/build.rb`, then in **GitHub Desktop** write a short summary, click **Commit to main**, then **Push origin**. The site updates within a minute or two.

## Connect the domain (only after you're happy with the GitHub copy)

1. On GitHub: repository **Settings → Pages → Custom domain** → `www.ellaspector.com` → Save.
2. At the company that holds ellaspector.com (check Wix **Settings → Domains**; if Wix holds it you can keep it there and only change DNS, or transfer it out):
   - `www` → **CNAME** record pointing to `<your-username>.github.io`
   - `@` (the bare domain) → four **A** records: `185.199.108.153`, `185.199.109.153`, `185.199.110.153`, `185.199.111.153`
3. When GitHub shows the domain as verified, tick **Enforce HTTPS**.
4. **Then** cancel the Wix premium plan. Move any Wix email or other Wix services first.

## Changing content later

- Small text edits: edit the HTML in `site/<page>/index.html` directly.
- After you edit `source/pages/*.json`, run `ruby tools/build.rb` to rebuild every page. This overwrites any direct HTML edits.
- Run `ruby tools/check_links.rb` to confirm nothing is broken.
- Optional: upload `site/assets/video/offscreen-the-cave.mp4` to Vimeo and swap the `<video>` on the Offscreen page for a Vimeo embed, like the other videos.
