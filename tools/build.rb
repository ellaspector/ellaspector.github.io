Encoding.default_external = Encoding::UTF_8
# Builds site/**/index.html from source/pages/*.json (content + exact positions captured
# from the old Wix site) and source/media.json (local image files).
#
#   ruby tools/build.rb
#
# To change a page later you can either edit its JSON in source/pages and rebuild,
# or edit the generated HTML in site/ directly (then don't rebuild over it).
require 'json'
require 'cgi'
require 'fileutils'

ROOT = File.expand_path('..', __dir__)
SITE = File.join(ROOT, 'site')
# Changes whenever the CSS/JS change, so browsers never use an outdated cached copy.
ASSET_VERSION = %w[css/site.css js/site.js].map { |f| File.mtime(File.join(ROOT, "site", f)).to_i }.max.to_s(36)
MEDIA = JSON.parse(File.read(File.join(ROOT, 'source/media.json')))

PROJECTS = [
  ['offscreen', 'Offscreen'],
  ['in-a-broken-dream', 'In a broken dream'],
  ['happy-end', 'Happy End'],
  ['liberation-movement', 'Liberation Movement'],
  ['fire-talk-with-me', 'Fire talk with me'],
  ['arava', 'Arava'],
  ['a-story-behind-a-story', 'A story behind a story'],
  ['psulim', 'PSULIM'],
  ['downright-lie-1', 'Downright Lie']
].freeze

# Files that lived on Wix and now live in this site.
LINK_REWRITES = {
  'https://www.ellaspector.com/_files/ugd/e3fae5_a371aec9014a4d689ecd6d8069fe2a73.pdf' => '/assets/files/happy-end-catalogue.pdf',
  'https://www.ellaspector.com/_files/ugd/e3fae5_210bf408de874bb3b9b30f558c7a6e5d.pdf' => '/assets/files/zoom-2016-catalogue.pdf',
  'https://www.ellaspector.com/_files/ugd/e3fae5_2adbc63c20cf4f33adb7dfca2deed717.pdf' => '/assets/files/psulim-catalogue.pdf'
}.freeze

def h(s)
  CGI.escapeHTML(s.to_s)
end

def url_for(slug)
  slug == 'home' ? '/' : "/#{slug}"
end

def nav(slug)
  cur = ->(s) { s == slug ? ' aria-current="page"' : '' }
  in_projects = PROJECTS.any? { |s, _| s == slug }
  sub = PROJECTS.map { |s, t| %(<li><a href="/#{s}"#{cur.(s)}>#{h t}</a></li>) }.join("\n          ")
  <<~HTML
    <header class="site-header">
      <div class="inner">
        <h1 class="logo"><a href="/">ELLA SPECTOR</a></h1>
        <button class="menu-toggle" aria-label="Open menu" aria-expanded="false" aria-controls="site-nav"><span></span><span></span><span></span></button>
        <nav class="nav" id="site-nav" aria-label="Site">
          <button class="nav-close" aria-label="Close menu">&times;</button>
          <ul>
            <li><a href="/"#{cur.('home')}>Home</a></li>
            <li class="has-sub#{in_projects ? ' has-current' : ''}">
              <button type="button" aria-expanded="false" aria-haspopup="true">Projects / Installations</button>
              <ul class="submenu">
              #{sub}
              </ul>
            </li>
            <li><a href="/single-works"#{cur.('single-works')}>Single Works</a></li>
            <li><a href="/about"#{cur.('about')}>About</a></li>
            <li><a href="/contact-1"#{cur.('contact-1')}>Contact</a></li>
          </ul>
        </nav>
      </div>
    </header>
  HTML
end

def clean_html(html, mark_lead_blank)
  out = html.dup
  LINK_REWRITES.each { |from, to| out.gsub!(from, to) }
  out.gsub!('https://www.ellaspector.com/', '/')
  out.gsub!(/text-decoration-line:underline;?/, '')
  out.gsub!(/<span><\/span>/, '') while out.match?(/<span><\/span>/)
  out.gsub!(/<span( style="[^"]*")?><\/span>/, '')
  out.gsub!(/<h2[^>]*><\/h2>/, '')
  # External links open in a new tab safely.
  out.gsub!(/target="_blank"(?! rel)/, 'target="_blank" rel="noopener"')
  if mark_lead_blank
    # Blank lines Wix used to make room for an overlapping text box; hidden on phones.
    out.sub!(/\A((?:<p[^>]*>(?:&nbsp;|\s)*<\/p>)+)/) { |m| m.gsub('<p', '<p class="lead-blank"') }
  end
  out
end

def style(r, extra = {})
  x, y, w, hh = r
  s = { 'left' => "#{x}px", 'top' => "#{y}px", 'width' => "#{w}px", 'height' => "#{hh}px" }.merge(extra)
  s.map { |k, v| "#{k}:#{v}" }.join(';')
end

def overlaps?(a, b)
  ax, ay, aw, ah = a; bx, by, bw, bh = b
  ax < bx + bw && bx < ax + aw && ay < by + bh && by < ay + ah
end

def render_item(page, idx, it, items)
  r = it['r']
  ar = "--ar:#{r[2]}/#{r[3]}"
  case it['t']
  when 'text'
    lead = items.any? { |o| !o.equal?(it) && o['t'] == 'text' && overlaps?(o['r'], r) }
    %(<div class="el rt" style="#{style(r, 'height' => 'auto', 'min-height' => "#{r[3]}px")}">#{clean_html(it['html'], lead)}</div>)
  when 'img'
    src = '/' + MEDIA.fetch("#{page}##{idx}")
    # Same image placed twice on top of itself (Liberation Movement): show once on phones.
    dup = items.any? { |o| !o.equal?(it) && o['t'] == 'img' && o['id'] == it['id'] && overlaps?(o['r'], r) && o['r'][2] > r[2] }
    alt = it['alt'].to_s.match?(/\.(jpe?g|png|gif)\z/i) ? '' : it['alt'].to_s
    loading = r[1] > 900 ? ' loading="lazy"' : ''
    %(<div class="el img#{dup ? ' m-hide' : ''}" style="#{style(r)};#{ar}"><img src="#{src}" alt="#{h alt}" width="#{r[2]}" height="#{r[3]}"#{loading} decoding="async"></div>)
  when 'iframe'
    src = it['src']
    title = src.include?('youtube') ? 'YouTube video' : 'Vimeo video'
    %(<div class="el embed" style="#{style(r)};#{ar}"><iframe src="#{h src}" title="#{title}" allow="autoplay; fullscreen; picture-in-picture" allowfullscreen loading="lazy"></iframe></div>)
  when 'video'
    %(<div class="el embed" style="#{style(r)};#{ar}"><video src="/assets/video/offscreen-the-cave.mp4" autoplay muted loop playsinline controls preload="metadata"></video></div>)
  when 'insta'
    %(<a class="el insta" href="#{h it['href']}" target="_blank" rel="noopener" aria-label="Instagram" style="#{style(r)}"><img src="/assets/icons/instagram.png" alt="" width="17" height="17"></a>)
  when 'emailbtn'
    %(<a class="el email-btn" href="#{h it['href']}" style="#{style(r)}">#{h it['text']}</a>)
  else
    raise "unknown item type #{it['t']}"
  end
end

def page_html(slug, data)
  items = data['items']
  # Reading order (used on phones): top to bottom, then left to right; smaller boxes first on ties.
  order = items.each_with_index.sort_by { |it, i| [it['r'][1], it['r'][3], it['r'][0], i] }
  body = order.map { |it, i| '      ' + render_item(slug, i, it, items) }.join("\n")
  title = data['title']
  <<~HTML
    <!doctype html>
    <html lang="en">
    <head>
      <meta charset="utf-8">
      <meta name="viewport" content="width=device-width, initial-scale=1">
      <title>#{h title}</title>
      <meta name="description" content="Ella Spector — cinematic sculptor. #{h title.split(' | ').first}.">
      <meta property="og:title" content="#{h title}">
      <meta property="og:type" content="website">
      <link rel="canonical" href="https://www.ellaspector.com#{url_for(slug)}">
      <link rel="icon" href="/favicon.svg" type="image/svg+xml">
      <link rel="stylesheet" href="/css/site.css?v=#{ASSET_VERSION}">
    </head>
    <body>
      <a class="skip" href="#main">Skip to Main Content</a>
    #{nav(slug).gsub(/^/, '  ').rstrip}
      <main id="main">
        <div class="canvas" style="height:#{data['mainH']}px">
    #{body}
        </div>
      </main>
      <footer class="site-footer">
        <a class="to-top" href="#main">BACK TO TOP</a>
      </footer>
      <script src="/js/site.js?v=#{ASSET_VERSION}"></script>
    </body>
    </html>
  HTML
end

Dir[File.join(ROOT, 'source/pages/*.json')].sort.each do |file|
  slug = File.basename(file, '.json')
  data = JSON.parse(File.read(file))
  out = slug == 'home' ? File.join(SITE, 'index.html') : File.join(SITE, slug, 'index.html')
  FileUtils.mkdir_p(File.dirname(out))
  File.write(out, page_html(slug, data))
  puts "built #{out.sub(ROOT + '/', '')}"
end

# Old Wix addresses that may still be linked from elsewhere. GitHub Pages has no
# server-side redirects, so each gets a tiny page that forwards instantly.
OLD_ADDRESSES = { 'contact' => '/contact-1', 'downright-lie' => '/downright-lie-1', 'home' => '/' }.freeze
OLD_ADDRESSES.each do |from, to|
  out = File.join(SITE, from, 'index.html')
  FileUtils.mkdir_p(File.dirname(out))
  File.write(out, <<~HTML)
    <!doctype html>
    <html lang="en">
    <head>
      <meta charset="utf-8">
      <title>Ella Spector</title>
      <link rel="canonical" href="https://www.ellaspector.com#{to}">
      <meta http-equiv="refresh" content="0; url=#{to}">
      <meta name="robots" content="noindex">
    </head>
    <body><p><a href="#{to}">Continue to the page</a></p></body>
    </html>
  HTML
  puts "redirect /#{from} -> #{to}"
end

# Tell GitHub Pages to serve the files as they are (no Jekyll processing).
File.write(File.join(SITE, '.nojekyll'), '')

# The custom domain GitHub Pages serves this site at.
File.write(File.join(SITE, 'CNAME'), "www.ellaspector.com\n")
