require 'rails_helper'

RSpec.describe "Registrations API", type: :request do
  let(:password) { "TestPassword123" }

  let(:valid_attributes) do
    {
      name: "テストユーザー",
      email: "member@example.com",
      password: password,
      password_confirmation: password
    }
  end

  let(:registration_path) { "/api/v1/register" }

  describe "POST /api/v1/register" do
    context "正常な登録情報の場合" do
      it "一般会員として登録できる" do
        expect {
          post registration_path,
               params: { user: valid_attributes },
               as: :json
        }.to change(User, :count).by(1)

        expect(response).to have_http_status(:created)
        expect(response.headers["Cache-Control"]).to eq("no-store")

        user = User.find_by!(email: valid_attributes[:email])
        json = JSON.parse(response.body)

        expect(user.role).to eq("member")

        expect(json["user"]).to eq(
          {
            "id" => user.id,
            "name" => user.name,
            "email" => user.email,
            "role" => "member"
          }
        )
      end

      it "登録後に自動ログインできる" do
        post registration_path,
             params: { user: valid_attributes },
             as: :json

        expect(response).to have_http_status(:created)

        user = User.find_by!(email: valid_attributes[:email])

        get "/api/v1/me", as: :json

        expect(response).to have_http_status(:ok)

        json = JSON.parse(response.body)

        expect(json["user"]["id"]).to eq(user.id)
        expect(json["user"]["role"]).to eq("member")
      end
    end

    context "権限を不正に指定した場合" do
      %w[admin operator].each do |role|
        it "#{role}を指定しても一般会員として登録される" do
          post registration_path,
               params: {
                 user: valid_attributes.merge(role: role)
               },
               as: :json

          expect(response).to have_http_status(:created)

          user = User.find_by!(email: valid_attributes[:email])

          expect(user.role).to eq("member")
          expect(JSON.parse(response.body)["user"]["role"]).to eq("member")
        end
      end
    end

    context "パスワード確認が不正な場合" do
      it "パスワード確認が未指定の場合は登録できない" do
        expect {
          post registration_path,
               params: {
                 user: valid_attributes.except(:password_confirmation)
               },
               as: :json
        }.not_to change(User, :count)

        expect(response).to have_http_status(:unprocessable_content)

        json = JSON.parse(response.body)

        expect(json["errors"]).to include(
          a_hash_including("field" => "password_confirmation")
        )
      end

      it "パスワード確認が空文字の場合は登録できない" do
        expect {
          post registration_path,
               params: {
                 user: valid_attributes.merge(password_confirmation: "")
               },
               as: :json
        }.not_to change(User, :count)

        expect(response).to have_http_status(:unprocessable_content)

        json = JSON.parse(response.body)

        expect(json["errors"]).to include(
          a_hash_including("field" => "password_confirmation")
        )
      end

      it "パスワード確認が一致しない場合は登録できない" do
        expect {
          post registration_path,
               params: {
                 user: valid_attributes.merge(
                   password_confirmation: "DifferentPassword123"
                 )
               },
               as: :json
        }.not_to change(User, :count)

        expect(response).to have_http_status(:unprocessable_content)

        json = JSON.parse(response.body)

        expect(json["errors"]).to include(
          a_hash_including("field" => "password_confirmation")
        )
      end
    end

    context "メールアドレスが重複している場合" do
      before do
        User.create!(valid_attributes)
      end

      it "重複登録できない" do
        expect {
          post registration_path,
               params: { user: valid_attributes },
               as: :json
        }.not_to change(User, :count)

        expect(response).to have_http_status(:unprocessable_content)

        json = JSON.parse(response.body)

        expect(json["errors"]).to include(
          a_hash_including("field" => "email")
        )
      end
    end

    context "不正な登録情報の場合" do
      it "項目別エラーを返し、ログイン状態にならない" do
        expect {
          post registration_path,
               params: {
                 user: valid_attributes.merge(
                   name: "",
                   email: "invalid"
                 )
               },
               as: :json
        }.not_to change(User, :count)

        expect(response).to have_http_status(:unprocessable_content)

        json = JSON.parse(response.body)

        expect(json["errors"]).to include(
          a_hash_including("field" => "name"),
          a_hash_including("field" => "email")
        )

        get "/api/v1/me", as: :json

        expect(response).to have_http_status(:unauthorized)
      end
    end

    context "必須パラメータが不足している場合" do
      it "userパラメータがない場合は登録できない" do
        expect {
          post registration_path,
               params: {},
               as: :json
        }.not_to change(User, :count)

        expect(response).to have_http_status(:bad_request)
      end
    end

    context "ログイン済みの場合" do
      let!(:existing_user) do
        User.create!(
          name: "既存ユーザー",
          email: "existing@example.com",
          password: password,
          password_confirmation: password
        )
      end

      before do
        post "/api/v1/login",
             params: {
               email: existing_user.email,
               password: password
             },
             as: :json
      end

      it "新規登録を拒否し、既存のログイン状態を維持する" do
        expect {
          post registration_path,
               params: { user: valid_attributes },
               as: :json
        }.not_to change(User, :count)

        expect(response).to have_http_status(:forbidden)

        get "/api/v1/me", as: :json

        expect(response).to have_http_status(:ok)
        expect(JSON.parse(response.body)["user"]["id"]).to eq(existing_user.id)
      end
    end

    context "登録後の権限制御" do
      it "一般会員は管理者APIにアクセスできない" do
        post registration_path,
             params: { user: valid_attributes },
             as: :json

        expect(response).to have_http_status(:created)

        get "/api/v1/admin/dashboard", as: :json

        expect(response).to have_http_status(:forbidden)
      end
    end

    context "保存時に重複例外が発生した場合" do
      it "422とメールアドレスのエラーを返す" do
        user = User.new(valid_attributes)

        allow(User).to receive(:new).and_return(user)
        allow(user).to receive(:save)
          .and_raise(ActiveRecord::RecordNotUnique)

        expect {
          post registration_path,
               params: { user: valid_attributes },
               as: :json
        }.not_to change(User, :count)

        expect(response).to have_http_status(:unprocessable_content)

        json = JSON.parse(response.body)

        expect(json["errors"]).to include(
          a_hash_including("field" => "email")
        )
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

    it "CSRFトークンがない登録リクエストを拒否する" do
      expect {
        post registration_path,
             params: { user: valid_attributes },
             as: :json
      }.not_to change(User, :count)

      expect(response).to have_http_status(:unprocessable_content)

      json = JSON.parse(response.body)

      expect(json["error"]).to eq("CSRFトークンが無効です")
    end

    it "有効なCSRFトークンがある場合は登録できる" do
      get "/api/v1/csrf", as: :json

      expect(response).to have_http_status(:ok)

      csrf_token = JSON.parse(response.body)["csrf_token"]

      expect(csrf_token).to be_present

      expect {
        post registration_path,
             params: { user: valid_attributes },
             headers: { "X-CSRF-Token" => csrf_token },
             as: :json
      }.to change(User, :count).by(1)

      expect(response).to have_http_status(:created)
    end
  end
end
