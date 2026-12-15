require "rails_helper"

RSpec.describe "Api::Admin::Logs", type: :request do
  it "requires authentication and administrator access before reading logs" do
    expect(AdminLogReader).not_to receive(:call)
    get api_admin_logs_path
    expect(response).to have_http_status(:unauthorized)

    get api_admin_logs_path, headers: user_headers(create_user(role: "viewer"))
    expect(response).to have_http_status(:forbidden)
  end

  it "returns recent logs with caching disabled" do
    allow(AdminLogReader).to receive(:call).with(lines: "200").and_return({ lines: ["example"], available: true })
    get api_admin_logs_path, params: { lines: 200 }, headers: user_headers(create_user(role: "administrator"))
    expect(response).to have_http_status(:ok)
    expect(json_body.dig("data", "lines")).to eq(["example"])
    expect(response.headers["Cache-Control"]).to include("no-store")
  end

  it "returns a useful error without exposing filesystem details" do
    allow(AdminLogReader).to receive(:call).and_raise(Errno::EACCES, "/private/path")
    get api_admin_logs_path, headers: user_headers(create_user(role: "administrator"))
    expect(response).to have_http_status(:service_unavailable)
    expect(response.body).not_to include("/private/path")
  end
end
