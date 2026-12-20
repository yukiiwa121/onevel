require 'rails_helper'

RSpec.describe "Api::V1::Prefectures", type: :request do
  describe "GET /api/v1/prefectures" do
    let!(:tokyo) do
      Prefecture.create!(name: "東京都", region: :kanto)
    end

    let!(:hokkaido) do
      Prefecture.create!(name: "北海道", region: :hokkaido)
    end

    let!(:kanagawa) do
      Prefecture.create!(name: "神奈川県", region: :kanto)
    end

    let!(:okinawa) do
      Prefecture.create!(name: "沖縄県", region: :kyusyu_okinawa)
    end

    it "未ログインでも都道府県一覧を取得できる" do
      get "/api/v1/prefectures"

      expect(response).to have_http_status(:ok)
    end

    it "JSON形式でレスポンスを返す" do
      get "/api/v1/prefectures"

      expect(response.media_type).to eq("application/json")
    end

    it "prefecturesキーで都道府県一覧を返す" do
      get "/api/v1/prefectures"

      json = JSON.parse(response.body)

      expect(json.keys).to eq([ "prefectures" ])
      expect(json["prefectures"].size).to eq(4)
    end

    it "必要な項目のみを返す" do
      get "/api/v1/prefectures"

      json = JSON.parse(response.body)

      expect(json["prefectures"]).to all(
        match(
          "id" => be_a(Integer),
          "name" => be_a(String),
          "region" => be_a(String)
        )
      )
    end

    it "地方順、同じ地方内ではID順で返す" do
      get "/api/v1/prefectures"

      json = JSON.parse(response.body)

      expect(json["prefectures"]).to eq([
        {
          "id" => hokkaido.id,
          "name" => "北海道",
          "region" => "hokkaido"
        },
        {
          "id" => tokyo.id,
          "name" => "東京都",
          "region" => "kanto"
        },
        {
          "id" => kanagawa.id,
          "name" => "神奈川県",
          "region" => "kanto"
        },
        {
          "id" => okinawa.id,
          "name" => "沖縄県",
          "region" => "kyusyu_okinawa"
        }
      ])
    end

    it "データが存在しない場合は空配列を返す" do
      Prefecture.destroy_all

      get "/api/v1/prefectures"

      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body)).to eq(
        "prefectures" => []
      )
    end
  end
end
