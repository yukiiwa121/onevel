require 'rails_helper'

RSpec.describe "Api::V1::Experiences", type: :request do
  describe "GET /api/v1/experiences" do
    let!(:water) do
      Experience.create!(
        name: "プール・水遊び",
        slug: "water"
      )
    end

    let!(:dog_run) do
      Experience.create!(
        name: "ドッグラン・アジリティ",
        slug: "dog-run"
      )
    end

    let!(:dining) do
      Experience.create!(
        name: "食事・記念日グルメ",
        slug: "dining"
      )
    end

    it "未ログインでも体験カテゴリー一覧を取得できる" do
      get "/api/v1/experiences"

      expect(response).to have_http_status(:ok)
    end

    it "JSON形式でレスポンスを返す" do
      get "/api/v1/experiences"

      expect(response.media_type).to eq("application/json")
    end

    it "experiencesキーで体験カテゴリー一覧を返す" do
      get "/api/v1/experiences"

      json = JSON.parse(response.body)

      expect(json.keys).to eq([ "experiences" ])
      expect(json["experiences"].size).to eq(3)
    end

    it "必要な項目のみを返す" do
      get "/api/v1/experiences"

      json = JSON.parse(response.body)

      expect(json["experiences"]).to all(
        match(
          "id" => be_a(Integer),
          "name" => be_a(String),
          "slug" => be_a(String),
          "hotel_count" => be_a(Integer)
        )
      )
    end

    it "ID順で返す" do
      get "/api/v1/experiences"

      json = JSON.parse(response.body)

      expect(json["experiences"]).to eq([
        {
          "id" => water.id,
          "name" => "プール・水遊び",
          "slug" => "water",
          "hotel_count" => 0
        },
        {
          "id" => dog_run.id,
          "name" => "ドッグラン・アジリティ",
          "slug" => "dog-run",
          "hotel_count" => 0
        },
        {
          "id" => dining.id,
          "name" => "食事・記念日グルメ",
          "slug" => "dining",
          "hotel_count" => 0
        }
      ])
    end

    it "データが存在しない場合は空配列を返す" do
      Experience.destroy_all

      get "/api/v1/experiences"

      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body)).to eq(
        "experiences" => []
      )
    end
  end
end
