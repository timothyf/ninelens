require "rails_helper"
require "tempfile"

RSpec.describe AdminLogReader do
  around do |example|
    Tempfile.create("admin-logs") do |file|
      @file = file
      example.run
    end
  end

  before do
    allow(File).to receive(:open).and_call_original
    allow(File).to receive(:open).with(Rails.root.join("log", "test.log"), "rb") do |&block|
      File.open(@file.path, "rb", &block)
    end
  end

  it "returns only the requested latest lines in chronological order" do
    @file.write("first\nsecond\nthird\n")
    @file.flush
    expect(described_class.call(lines: 2)).to include(lines: %w[second third], truncated: true, available: true)
  end

  it "caps both bytes and lines and repairs invalid UTF-8" do
    @file.binmode
    @file.write(("entry\n" * 100_000) + "bad\xff\n")
    @file.flush
    result = described_class.call(lines: 100_000)
    expect(result[:lines].size).to eq(2000)
    expect(result[:lines].last).to eq("bad\uFFFD")
    expect(result[:truncated]).to be(true)
  end

  it "handles a missing file" do
    allow(File).to receive(:open).with(Rails.root.join("log", "test.log"), "rb").and_raise(Errno::ENOENT)
    expect(described_class.call).to include(lines: [], available: false)
  end
end
