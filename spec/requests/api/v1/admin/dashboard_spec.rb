
require 'rails_helper'

RSpec.describe "Admin Dashboard API", type: :request do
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

  let(:member) do
    User.create!(
      name: "テスト会員",
      email: "member@example.com",
      password: password,
      password_confirmation: password,
      role: :member
    )
  end

  let(:operator) do
    User.create!(
      name: "テスト運営者",
      email: "operator@example.com",
      password: password,
      password_confirmation: password,
      role: :operator
    )
  end

  describe "GET /api/v1/admin/dashboard" do
    context "管理者としてログインしている場合" do
      it "管理者ダッシュボードにアクセスできる" do
        post "/api/v1/login",
             params: { email: admin.email, password: password },
             as: :json

        expect(response).to have_http_status(:ok)

        get "/api/v1/admin/dashboard", as: :json

        expect(response).to have_http_status(:ok)
        expect(response.headers["Cache-Control"]).to include("no-store")

        json = JSON.parse(response.body)

        expect(json["message"]).to eq(
          "管理者ダッシュボードへのアクセスが許可されました"
        )
      end
    end

    context "ログインしていない場合" do
      it "管理者ダッシュボードにアクセスできない" do
        get "/api/v1/admin/dashboard", as: :json

        expect(response).to have_http_status(:unauthorized)

        json = JSON.parse(response.body)

        expect(json["error"]).to eq("ログインが必要です")
      end
    end

    context "一般会員としてログインしている場合" do
      it "管理者ダッシュボードにアクセスできない" do
        post "/api/v1/login",
             params: { email: member.email, password: password },
             as: :json

        expect(response).to have_http_status(:ok)

        get "/api/v1/admin/dashboard", as: :json

        expect(response).to have_http_status(:forbidden)

        json = JSON.parse(response.body)

        expect(json["error"]).to eq("この操作を行う権限がありません")
      end
    end

    context "宿運営者としてログインしている場合" do
      it "管理者ダッシュボードにアクセスできない" do
        post "/api/v1/login",
             params: { email: operator.email, password: password },
             as: :json

        expect(response).to have_http_status(:ok)

        get "/api/v1/admin/dashboard", as: :json

        expect(response).to have_http_status(:forbidden)

        json = JSON.parse(response.body)

        expect(json["error"]).to eq("この操作を行う権限がありません")
      end
    end
  end
end
