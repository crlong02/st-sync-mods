# ST SYNC Mods: website

A static site for GitHub Pages. No build step. It is three files plus your screenshots:

- `index.html`: the page (layout, styles, and the code that reads GitHub releases)
- `data.js`: everything the site says. **This is the only file you normally edit.**
- `images/`: screenshots
- `.nojekyll`: tells GitHub Pages to serve the files as they are

## 1. Fill in your details
Open `data.js` and set:

```js
github: { owner: "your-github-username", repo: "st-sync-mods" },
kofi: "https://ko-fi.com/yourname",
```

The yellow "Preview mode" bar disappears once `owner` is set, and the version numbers switch to real ones from GitHub.

## 2. Publish it with GitHub Pages
1. Put these files in a `docs/` folder in the repo (or the repo root).
2. Repo **Settings → Pages → Build and deployment**: Source "Deploy from a branch", branch `main`, folder `/docs` (or `/root`).
3. The site appears at `https://<username>.github.io/<repo>/` within a minute or two.
4. Optional custom domain: add it under Settings → Pages and create a CNAME record at your DNS provider.

## 3. Name your releases so the site finds them
Each mod in `data.js` has a `tagPrefix`. When you make a GitHub Release, give it a tag that starts with that prefix and attach the zip:

| Mod | Tag example | Attach |
|---|---|---|
| Gauges + Gauge Dash | `gauges-v0.14` | `gauges-10p-v0.14-usb.zip` |
| Status Bar Icons | `statusbar-icons-v1.6` | `statusbar-icons-10p-v1.6-usb.zip` |
| Mod Manager | `mod-manager-v6.5` | `mod-manager-10p-v6.5-usb.zip` |
| Mods button | `menubar-mods-v1.3` | `menubar-mods-10p-v1.3-usb.zip` |
| Custom Settings | `custom-settings-v3` | `custom-settings-10p-v3-usb.zip` |
| ST Gauge Box | `gauge-box-v0.7.3` | `st-gauge-box-v0.7.3.zip` (firmware, wiring, parts list, STLs) |
| Backup & Restore | `toolkit-v1.0` | `st-sync-toolkit-v1.0.zip` |

The site picks the newest **published** release per prefix (drafts and pre-releases are skipped) and makes its first `.zip` the Download button. The release's description shows as release notes on the mod's page. To publish a new version you only make a new release; the site doesn't need editing.

GitHub CLI shortcut:
```
gh release create gauges-v0.15 gauges-10p-v0.15-usb.zip --title "Gauges v0.15" --notes "- What changed"
```

## 4. Add screenshots
Drop images in `images/` and list them on the mod in `data.js`:

```js
images: [
  { src: "images/gauges-statusbar.jpg", caption: "Boost, ethanol and trans temp next to the clock" },
  { src: "images/gauge-dash.jpg", caption: "Gauge Dash" }
],
```

Portrait photos (about 3:4) fit the frames best. Until a mod has images, it shows "Screenshot coming soon" placeholders. Check photos for anything you don't want public, like a VIN, your Wi-Fi name or a home address on the nav screen.

## 5. Gauge box documentation
The ST Gauge Box page and card link to these files in the repo (set in `data.js` under the gauge box's `docs`):

- `docs/gauge-box/README.md`: build guide (main button)
- `docs/gauge-box/wiring.md`
- `docs/gauge-box/firmware.md`
- `docs/gauge-box/enclosure.md`

Create those files, or change the paths. A full `https://` URL also works. Any other mod can get a `docs` list the same way.

## 6. Developer guide link
The site links to `docs/mod-manager-toggle.md` in the repo. Copy the Mod Manager toggle guide there, or change `developer.link` in `data.js` to any URL.

## Notes
- GitHub allows 60 unauthenticated API requests per hour per visitor IP. The site makes one per visit and caches it for 10 minutes. If the request fails, the buttons fall back to the Releases page.
- To add a mod: copy one of the entries in `mods`, give it a new `id` and `tagPrefix`, and pick an `icon` (gauge, statusbar, wrench, menu, grid, chip, shield).
