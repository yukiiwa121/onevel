require 'rails_helper'

RSpec.describe "Api::V1::SpotCategories", type: :request do
  describe "GET /api/v1/spot_categories" do
    let!(:dog_run) do
      SpotCategory.create!(
        name: "ドッグラン",
        slug: "dog_run",
        icon: "dog",
        color: "#43836a",
        sort_order: 2
      )
    end

    let!(:animal_hospital) do
      SpotCategory.create!(
        name: "動物病院",
        slug: "animal_hospital",
        icon: "hospital",
        color: "#dc4545",
        sort_order: 1
      )
    end

    let!(:cafe) do
      SpotCategory.create!(
        name: "カフェ",
        slug: "cafe",
        icon: "coffee",
        color: "#93633d",
        sort_order: 2
      )
    end

    it "未ログインでもJSON形式で一覧を取得できる" do
      get "/api/v1/spot_categories"

      expect(response).to have_http_status(:ok)
      expect(response.media_type).to eq("application/json")
    end

    it "spot_categoriesキーで必要な項目のみを返す" do
      get "/api/v1/spot_categories"

      json = JSON.parse(response.body)

      expect(json.keys).to eq([ "spot_categories" ])
      expect(json["spot_categories"].size).to eq(3)

      expect(json["spot_categories"]).to all(
        match(
          "id" => be_a(Integer),
          "name" => be_a(String),
          "slug" => be_a(String),
          "icon" => be_a(String),
          "color" => be_a(String),
          "sort_order" => be_a(Integer)
        )
      )
    end

    it "表示順の昇順、同じ表示順の場合はIDの昇順で返す" do
      get "/api/v1/spot_categories"

      json = JSON.parse(response.body)

      expect(json["spot_categories"]).to eq([
        {
          "id" => animal_hospital.id,
          "name" => "動物病院",
          "slug" => "animal_hospital",
          "icon" => "hospital",
          "color" => "#dc4545",
          "sort_order" => 1
        },
        {
          "id" => dog_run.id,
          "name" => "ドッグラン",
          "slug" => "dog_run",
          "icon" => "dog",
          "color" => "#43836a",
          "sort_order" => 2
        },
        {
          "id" => cafe.id,
          "name" => "カフェ",
          "slug" => "cafe",
          "icon" => "coffee",
          "color" => "#93633d",
          "sort_order" => 2
        }
      ])
    end

    it "データが存在しない場合は空配列を返す" do
      SpotCategory.destroy_all

      get "/api/v1/spot_categories"

      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body)).to eq(
        "spot_categories" => []
      )
    end
  end
end
