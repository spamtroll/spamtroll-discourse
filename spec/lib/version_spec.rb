# frozen_string_literal: true

RSpec.describe DiscourseSpamtroll::Client do
  it "derives the User-Agent from a single VERSION constant matching plugin.rb" do
    header = File.read(File.expand_path("../../plugin.rb", __dir__))
    plugin_version = header[/^# version: (\S+)/, 1]
    expect(plugin_version).to match(/\A\d+\.\d+\.\d+\z/)
    expect(described_class::VERSION).to eq(plugin_version)
    request = stub_request(:post, described_class::ENDPOINT.to_s).with(
      headers: { "User-Agent" => "SpamtrollDiscourse/#{described_class::VERSION}" },
    ).to_return(
      body: { success: true, data: { status: "safe", spam_score: 1 } }.to_json,
      headers: { "Content-Type" => "application/json" },
    )
    expect(described_class.scan({ content: "hello" }, api_key: "only-for-offline-tests"))
      .to eq(status: "safe", score: 1)
    expect(request).to have_been_requested.once
  end
end
