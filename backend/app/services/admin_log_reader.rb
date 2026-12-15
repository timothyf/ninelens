class AdminLogReader
  MAX_BYTES = 512 * 1024
  MAX_LINES = 2000

  def self.call(lines: nil)
    limit = lines.present? ? lines.to_i.clamp(1, MAX_LINES) : 500
    path = Rails.root.join("log", "#{Rails.env}.log")
    File.open(path, "rb") do |file|
      size = file.stat.size
      offset = [size - MAX_BYTES, 0].max
      file.seek(offset)
      content = file.read(MAX_BYTES).to_s
      # Discard the partial first line when the byte limit cuts through an entry.
      content = content.sub(/\A[^\n]*\n?/, "") if offset.positive?
      entries = content.force_encoding(Encoding::UTF_8).scrub.lines.map(&:chomp)
      {
        lines: entries.last(limit), environment: Rails.env.to_s,
        available: true, truncated: offset.positive? || entries.length > limit,
        fetched_at: Time.current.iso8601
      }
    end
  rescue Errno::ENOENT
    { lines: [], environment: Rails.env.to_s, available: false, truncated: false, fetched_at: Time.current.iso8601 }
  end
end
