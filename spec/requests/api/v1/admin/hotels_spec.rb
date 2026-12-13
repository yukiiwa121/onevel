require 'rails_helper'

RSpec.describe "Admin Hotels API", type: :request do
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

  let(:prefecture) do
    Prefecture.create!(
      name: "東京都",
      region: :kanto
    )
  end

  let(:valid_params) do
    {
      hotel: {
        name: "テストホテル",
        prefecture_id: prefecture.id,
        address: "東京都新宿区",
        description: "愛犬と泊まれる宿です",
        accepts_small_dogs: true,
        accepts_medium_dogs: true,
        accepts_large_dogs: true,
        accepts_giant_dogs: false
      }
    }
  end

  describe "POST /api/v1/admin/hotels" do
    context "管理者としてログインしている場合" do
      before do
        post "/api/v1/login",
             params: {
               email: admin.email,
               password: password
             },
             as: :json

        expect(response).to have_http_status(:ok)
      end

      it "宿の基本情報を登録できる" do
        expect {
          post "/api/v1/admin/hotels",
               params: valid_params
        }.to change(Hotel, :count).by(1)

        expect(response).to have_http_status(:created)

        json = JSON.parse(response.body)
        hotel = Hotel.find(json["hotel"]["id"])

        expect(json["message"]).to eq("宿を登録しました")
        expect(hotel.name).to eq("テストホテル")
        expect(hotel.prefecture_id).to eq(prefecture.id)
        expect(hotel.address).to eq("東京都新宿区")
        expect(hotel.description).to eq("愛犬と泊まれる宿です")
        expect(hotel.accepts_small_dogs).to be true
        expect(hotel.accepts_medium_dogs).to be true
        expect(hotel.accepts_large_dogs).to be true
        expect(hotel.accepts_giant_dogs).to be false
        expect(hotel.published).to be false
      end

      it "宿名が空欄の場合は登録できない" do
        valid_params[:hotel][:name] = ""

        expect {
          post "/api/v1/admin/hotels",
               params: valid_params
        }.not_to change(Hotel, :count)

        expect(response).to have_http_status(:unprocessable_content)

        json = JSON.parse(response.body)

        expect(json["error"]).to eq("宿の登録に失敗しました")
        expect(json["errors"]).to include(
          a_hash_including("field" => "hotel.name")
        )
      end

      it "住所が空欄の場合は登録できない" do
        valid_params[:hotel][:address] = ""

        expect {
          post "/api/v1/admin/hotels",
               params: valid_params
        }.not_to change(Hotel, :count)

        expect(response).to have_http_status(:unprocessable_content)

        json = JSON.parse(response.body)

        expect(json["errors"]).to include(
          a_hash_including("field" => "hotel.address")
        )
      end

      it "存在しない都道府県IDでは登録できない" do
        valid_params[:hotel][:prefecture_id] = -1

        expect {
          post "/api/v1/admin/hotels",
               params: valid_params
        }.not_to change(Hotel, :count)

        expect(response).to have_http_status(:unprocessable_content)
      end

      it "公開状態を指定しても非公開で登録される" do
        valid_params[:hotel][:published] = true

        expect {
          post "/api/v1/admin/hotels",
               params: valid_params
        }.to change(Hotel, :count).by(1)

        expect(response).to have_http_status(:created)

        json = JSON.parse(response.body)
        hotel = Hotel.find(json["hotel"]["id"])

        expect(hotel.published).to be false
      end
    end
      context "ログインしていない場合" do
      it "宿を登録できない" do
        expect {
          post "/api/v1/admin/hotels",
              params: valid_params
        }.not_to change(Hotel, :count)

        expect(response).to have_http_status(:unauthorized)

        json = JSON.parse(response.body)

        expect(json["error"]).to eq("ログインが必要です")
      end
    end

    context "一般会員としてログインしている場合" do
      before do
        post "/api/v1/login",
            params: {
              email: member.email,
              password: password
            },
            as: :json

        expect(response).to have_http_status(:ok)
      end

      it "宿を登録できない" do
        expect {
          post "/api/v1/admin/hotels",
              params: valid_params
        }.not_to change(Hotel, :count)

        expect(response).to have_http_status(:forbidden)

        json = JSON.parse(response.body)

        expect(json["error"]).to eq(
          "この操作を行う権限がありません"
        )
      end
    end

    context "宿運営者としてログインしている場合" do
      before do
        post "/api/v1/login",
            params: {
              email: operator.email,
              password: password
            },
            as: :json

        expect(response).to have_http_status(:ok)
      end

      it "宿を登録できない" do
        expect {
          post "/api/v1/admin/hotels",
              params: valid_params
        }.not_to change(Hotel, :count)

        expect(response).to have_http_status(:forbidden)

        json = JSON.parse(response.body)

        expect(json["error"]).to eq(
          "この操作を行う権限がありません"
        )
      end
    end
        context "CSRF保護が有効な場合" do
      around do |example|
        original_setting = ApplicationController.allow_forgery_protection

        begin
          ApplicationController.allow_forgery_protection = true
          example.run
        ensure
          ApplicationController.allow_forgery_protection = original_setting
        end
      end

      before do
        get "/api/v1/csrf", as: :json
        expect(response).to have_http_status(:ok)

        login_token = JSON.parse(response.body)["csrf_token"]

        post "/api/v1/login",
            params: {
              email: admin.email,
              password: password
            },
            headers: {
              "X-CSRF-Token" => login_token
            },
            as: :json

        expect(response).to have_http_status(:ok)

        get "/api/v1/csrf", as: :json
        expect(response).to have_http_status(:ok)

        @csrf_token = JSON.parse(response.body)["csrf_token"]
        expect(@csrf_token).to be_present
      end

      it "CSRFトークンがない場合は宿を登録できない" do
        expect {
          post "/api/v1/admin/hotels",
              params: valid_params
        }.not_to change(Hotel, :count)

        expect(response).to have_http_status(:unprocessable_content)

        json = JSON.parse(response.body)

        expect(json["error"]).to eq("CSRFトークンが無効です")
      end

      it "CSRFトークンが無効な場合は宿を登録できない" do
        expect {
          post "/api/v1/admin/hotels",
              params: valid_params,
              headers: {
                "X-CSRF-Token" => "invalid-token"
              }
        }.not_to change(Hotel, :count)

        expect(response).to have_http_status(:unprocessable_content)

        json = JSON.parse(response.body)

        expect(json["error"]).to eq("CSRFトークンが無効です")
      end

      it "CSRFトークンが有効な場合は宿を登録できる" do
        expect {
          post "/api/v1/admin/hotels",
              params: valid_params,
              headers: {
                "X-CSRF-Token" => @csrf_token
              }
        }.to change(Hotel, :count).by(1)

        expect(response).to have_http_status(:created)
      end
    end
  end
end