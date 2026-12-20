require 'rails_helper'

RSpec.describe "Api::V1::DogBreeds", type: :request do
  describe "GET /api/v1/dog_breeds" do
    let!(:golden_retriever) do
      DogBreed.create!(
        name: "ゴールデンレトリバー",
        size: :large
      )
    end

    let!(:chihuahua) do
      DogBreed.create!(
        name: "チワワ",
        size: :small
      )
    end

    let!(:shiba) do
      DogBreed.create!(
        name: "柴犬",
        size: :medium
      )
    end

    let!(:toy_poodle) do
      DogBreed.create!(
        name: "トイプードル",
        size: :small
      )
    end

    let!(:giant_mix) do
      DogBreed.create!(
        name: "ミックス犬(超大型犬：40kg以上)",
        size: :giant
      )
    end

    it "未ログインでも犬種一覧を取得できる" do
      get "/api/v1/dog_breeds"

      expect(response).to have_http_status(:ok)
    end

    it "JSON形式でレスポンスを返す" do
      get "/api/v1/dog_breeds"

      expect(response.media_type).to eq("application/json")
    end

    it "dog_breedsキーで犬種一覧を返す" do
      get "/api/v1/dog_breeds"

      json = JSON.parse(response.body)

      expect(json.keys).to eq([ "dog_breeds" ])
      expect(json["dog_breeds"].size).to eq(5)
    end

    it "必要な項目のみを返す" do
      get "/api/v1/dog_breeds"

      json = JSON.parse(response.body)

      expect(json["dog_breeds"]).to all(
        match(
          "id" => be_a(Integer),
          "name" => be_a(String),
          "size" => be_a(String)
        )
      )
    end

    it "サイズ順、同じサイズ内ではID順で返す" do
      get "/api/v1/dog_breeds"

      json = JSON.parse(response.body)

      expect(json["dog_breeds"]).to eq([
        {
          "id" => chihuahua.id,
          "name" => "チワワ",
          "size" => "small"
        },
        {
          "id" => toy_poodle.id,
          "name" => "トイプードル",
          "size" => "small"
        },
        {
          "id" => shiba.id,
          "name" => "柴犬",
          "size" => "medium"
        },
        {
          "id" => golden_retriever.id,
          "name" => "ゴールデンレトリバー",
          "size" => "large"
        },
        {
          "id" => giant_mix.id,
          "name" => "ミックス犬(超大型犬：40kg以上)",
          "size" => "giant"
        }
      ])
    end

    it "データが存在しない場合は空配列を返す" do
      DogBreed.destroy_all

      get "/api/v1/dog_breeds"

      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body)).to eq(
        "dog_breeds" => []
      )
    end
  end
end
