Encoding.default_external = Encoding::UTF_8
# Checks that every local link, image, video and file referenced by the site exists.
#   ruby tools/check_links.rb
ROOT = File.expand_path('..', __dir__)
SITE = File.join(ROOT, 'site')

missing = []
external = Hash.new(0)
pages = Dir[File.join(SITE, '**/*.html')]
pages.each do |page|
  html = File.read(page)
  html.scan(/(?:src|href)="([^"]+)"/).flatten.each do |ref|
    next if ref.start_with?('#', 'mailto:', 'tel:')
    if ref.start_with?('http')
      external[ref[%r{https?://[^/]+}]] += 1
      next
    end
    path = ref.split(/[?#]/).first
    target = File.join(SITE, path)
    ok = File.file?(target) || File.file?(File.join(target, 'index.html'))
    missing << "#{page.sub(SITE, '')} -> #{ref}" unless ok
  end
end

puts "Checked #{pages.size} pages."
if missing.empty?
  puts 'All local links and files resolve.'
else
  puts "MISSING (#{missing.size}):", missing
end
puts 'External hosts linked:', external.sort_by { |_, n| -n }.map { |h, n| "  #{h} (#{n})" }
exit(missing.empty? ? 0 : 1)
