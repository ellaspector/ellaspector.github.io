Encoding.default_external = Encoding::UTF_8
# Downloads every image used on the old Wix site.
#
#   ruby tools/download_media.rb            -> web images into site/assets/img (framed exactly like Wix, at 2x)
#   ruby tools/download_media.rb originals  -> full-size originals into backup/originals (not deployed)
#
# Writes source/media.json mapping each image placement to its local file.
require 'json'
require 'fileutils'

ROOT = File.expand_path('..', __dir__)
PAGES = Dir[File.join(ROOT, 'source/pages/*.json')].sort
mode = ARGV[0] || 'web'

def curl(url, dest)
  return true if File.exist?(dest) && File.size(dest) > 0
  FileUtils.mkdir_p(File.dirname(dest))
  ok = system('curl', '-sfL', '--retry', '3', '-o', dest, url)
  warn "FAILED #{url}" unless ok
  ok
end

jobs = []
media = {}
PAGES.each do |file|
  page = File.basename(file, '.json')
  data = JSON.parse(File.read(file))
  n = 0
  data['items'].each_with_index do |it, idx|
    next unless it['t'] == 'img'
    n += 1
    id = it['id']
    orig_ext = id[/\.(\w+)$/, 1].downcase
    if mode == 'originals'
      jobs << ["https://static.wixstatic.com/media/#{id}", File.join(ROOT, 'backup/originals', id.gsub('~', '_'))]
      next
    end
    w, h = it['r'][2], it['r'][3]
    if orig_ext == 'gif'
      rel = "assets/img/#{page}/#{format('%02d', n)}.gif"
      url = "https://static.wixstatic.com/media/#{id}"
    else
      rel = "assets/img/#{page}/#{format('%02d', n)}.jpg"
      crop = it['crop'].to_s.empty? ? '' : "#{it['crop']}/"
      url = "https://static.wixstatic.com/media/#{id}/v1/#{crop}fill/w_#{w * 2},h_#{h * 2},al_c,q_85/img.jpg"
    end
    media["#{page}##{idx}"] = rel
    jobs << [url, File.join(ROOT, 'site', rel)]
  end
end

jobs.uniq!
queue = Queue.new
jobs.each { |j| queue << j }
failed = 0
threads = 6.times.map do
  Thread.new do
    while (j = (queue.pop(true) rescue nil))
      failed += 1 unless curl(*j)
    end
  end
end
threads.each(&:join)

File.write(File.join(ROOT, 'source/media.json'), JSON.pretty_generate(media)) if mode != 'originals'
puts "#{mode}: #{jobs.size} files, #{failed} failed"
