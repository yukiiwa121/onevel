require 'rails_helper'

RSpec.describe "Sessions API", type: :request do
  let(:password) { "TestPassword123" }

  let(:admin) do
    User.create!(
      name: "テスト管理者",
      email: "admin@example.com",
      password: password,
      password_confirmation: password,
      role: :admin
    )
  end

  describe "POST /api/v1/login" do
    context "正しいログイン情報の場合" do
      it "管理者としてログインできる" do
        post "/api/v1/login",
             params: {
               email: admin.email,
               password: password
             },
             as: :json
             
        expect(response).to have_http_status(:ok)

        json = JSON.parse(response.body)

        expect(json["user"]["id"]).to eq(admin.id)
        expect(json["user"]["role"]).to eq("admin")
        expect(json["user"]).not_to have_key("password_digest")
      end
    end

    context "誤ったパスワードの場合" do
      it "ログインが拒否される" do
        post "/api/v1/login",
             params: {
               email: admin.email,
               password: "WrongPassword123"
             },
             as: :json

        expect(response).to have_http_status(:unauthorized)

        get "/api/v1/me", as: :json

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe "GET /api/v1/me" do
    context "ログイン済みの場合" do
      it "ログイン中のユーザー情報を取得できる" do
        post "/api/v1/login",
             params: {
               email: admin.email,
               password: password
             },
             as: :json

        expect(response).to have_http_status(:ok)

        get "/api/v1/me", as: :json

        expect(response).to have_http_status(:ok)

        json = JSON.parse(response.body)

        expect(json["user"]["id"]).to eq(admin.id)
        expect(json["user"]["name"]).to eq(admin.name)
        expect(json["user"]["email"]).to eq(admin.email)
        expect(json["user"]["role"]).to eq("admin")
        expect(json["user"]).not_to have_key("password_digest")
      end
    end
  end
  describe "DELETE /api/v1/logout" do
  context "管理者としてログインしている場合" do
    it "ログアウト後は管理者ダッシュボードにアクセスできない" do
      post "/api/v1/login",
           params: { email: admin.email, password: password },
           as: :json

      expect(response).to have_http_status(:ok)

      get "/api/v1/admin/dashboard", as: :json

      expect(response).to have_http_status(:ok)

      delete "/api/v1/logout", as: :json

      expect(response).to have_http_status(:ok)

      get "/api/v1/me", as: :json

      expect(response).to have_http_status(:unauthorized)

      get "/api/v1/admin/dashboard", as: :json

      expect(response).to have_http_status(:unauthorized)
    end
  end
end
describe "CSRF protection" do
  around do |example|
    original_setting = ApplicationController.allow_forgery_protection

    begin
      ApplicationController.allow_forgery_protection = true

      example.run
    ensure
      ApplicationController.allow_forgery_protection = original_setting
    end
  end

  it "CSRFトークンがないログインリクエストを拒否する" do
    post "/api/v1/login",
         params: { email: admin.email, password: password },
         as: :json

    expect(response).to have_http_status(422)

    json = JSON.parse(response.body)

    expect(json["error"]).to eq("CSRFトークンが無効です")

    get "/api/v1/me", as: :json

    expect(response).to have_http_status(:unauthorized)
  end
end
end