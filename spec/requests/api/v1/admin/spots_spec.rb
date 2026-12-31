require 'rails_helper'

RSpec.describe "Admin Spots API", type: :request do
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

  let(:spot_category) do
    SpotCategory.create!(
      name: "ドッグラン",
      slug: "dog_run",
      icon: "dog",
      color: "#43836a",
      sort_order: 1
    )
  end

  let(:experience) do
    Experience.create!(
      name: "ドッグラン・アジリティ",
      slug: "dog-run"
    )
  end

  let(:spot) do
    Spot.create!(
      name: "森のドッグラン",
      prefecture: prefecture,
      spot_category: spot_category,
      published: true
    )
  end

  let(:valid_params) do
    {
      spot: {
        name: "新しいドッグラン",
        prefecture_id: prefecture.id,
        spot_category_id: spot_category.id,
        experience_id: experience.id,
        address: "東京都八王子市",
        latitude: 35.6500000,
        longitude: 139.3300000,
        description: "愛犬と遊べるドッグランです",
        website_url: "https://example.com"
      }
    }
  end

  def login_as(user)
    post "/api/v1/login",
         params: {
           email: user.email,
           password: password
         },
         as: :json

    expect(response).to have_http_status(:ok)
  end

  describe "アクセス権限" do
    {
      unauthenticated: :unauthorized,
      member: :forbidden,
      operator: :forbidden
    }.each do |role, expected_status|
      context "#{role}の場合" do
        before do
          login_as(public_send(role)) unless role == :unauthenticated
        end

        it "一覧を取得できない" do
          get "/api/v1/admin/spots"

          expect(response).to have_http_status(expected_status)
        end

        it "詳細を取得できない" do
          get "/api/v1/admin/spots/#{spot.id}"

          expect(response).to have_http_status(expected_status)
        end

        it "新規登録できない" do
          expect {
            post "/api/v1/admin/spots",
                 params: valid_params,
                 as: :json
          }.not_to change(Spot, :count)

          expect(response).to have_http_status(expected_status)
        end

        it "更新できない" do
          patch "/api/v1/admin/spots/#{spot.id}",
                params: { spot: { name: "不正な変更" } },
                as: :json

          expect(response).to have_http_status(expected_status)
          expect(spot.reload.name).to eq("森のドッグラン")
        end

        it "削除できない" do
          spot

          expect {
            delete "/api/v1/admin/spots/#{spot.id}"
          }.not_to change(Spot, :count)

          expect(response).to have_http_status(expected_status)
        end
      end
    end
  end
    context "管理者としてログインしている場合" do
    before do
      login_as(admin)
    end

    describe "GET /api/v1/admin/spots" do
      let!(:published_spot) { spot }

      let!(:unpublished_spot) do
        Spot.create!(
          name: "湖畔の公園",
          prefecture: prefecture,
          spot_category: spot_category,
          published: false
        )
      end

      it "公開・非公開のスポット一覧を取得できる" do
        get "/api/v1/admin/spots"

        expect(response).to have_http_status(:ok)

        json = JSON.parse(response.body)

        expect(json["spots"]).to contain_exactly(
          a_hash_including(
            "id" => published_spot.id,
            "name" => published_spot.name,
            "prefecture_name" => prefecture.name,
            "published" => true,
            "spot_category" => {
              "id" => spot_category.id,
              "name" => spot_category.name,
              "icon" => spot_category.icon,
              "color" => spot_category.color
            }
          ),
          a_hash_including(
            "id" => unpublished_spot.id,
            "name" => unpublished_spot.name,
            "published" => false
          )
        )

        expect(json["pagination"]).to eq(
          "current_page" => 1,
          "per_page" => 20,
          "total_count" => 2,
          "total_pages" => 1
        )
      end

      it "更新日時の降順で取得できる" do
        published_spot.update!(updated_at: 2.days.ago)
        unpublished_spot.update!(updated_at: 1.day.ago)

        get "/api/v1/admin/spots"

        expect(response).to have_http_status(:ok)

        expect(JSON.parse(response.body)["spots"].pluck("id")).to eq(
          [ unpublished_spot.id, published_spot.id ]
        )
      end

      it "スポット名の部分一致検索ができる" do
        get "/api/v1/admin/spots",
            params: { keyword: "ドッグラン" }

        expect(response).to have_http_status(:ok)

        expect(JSON.parse(response.body)["spots"].pluck("id")).to eq(
          [ published_spot.id ]
        )
      end

      it "公開済みのスポットに絞り込める" do
        get "/api/v1/admin/spots",
            params: { published: "true" }

        expect(response).to have_http_status(:ok)

        expect(JSON.parse(response.body)["spots"].pluck("id")).to eq(
          [ published_spot.id ]
        )
      end

      it "非公開のスポットに絞り込める" do
        get "/api/v1/admin/spots",
            params: { published: "false" }

        expect(response).to have_http_status(:ok)

        expect(JSON.parse(response.body)["spots"].pluck("id")).to eq(
          [ unpublished_spot.id ]
        )
      end

      it "検索条件に一致しない場合は空配列を返す" do
        get "/api/v1/admin/spots",
            params: { keyword: "存在しないスポット" }

        expect(response).to have_http_status(:ok)
        expect(JSON.parse(response.body)["spots"]).to eq([])
      end

      it "21件以上の場合はページを分割する" do
        19.times do |index|
          Spot.create!(
            name: "テストスポット#{index}",
            prefecture: prefecture,
            spot_category: spot_category
          )
        end

        get "/api/v1/admin/spots",
            params: { page: 2 }

        expect(response).to have_http_status(:ok)

        json = JSON.parse(response.body)

        expect(json["spots"].size).to eq(1)
        expect(json["pagination"]).to eq(
          "current_page" => 2,
          "per_page" => 20,
          "total_count" => 21,
          "total_pages" => 2
        )
      end
    end
        describe "GET /api/v1/admin/spots/:id" do
      it "スポットの詳細情報を取得できる" do
        spot.update!(
          experience: experience,
          address: "東京都八王子市",
          description: "広いドッグランです",
          website_url: "https://example.com"
        )

        get "/api/v1/admin/spots/#{spot.id}"

        expect(response).to have_http_status(:ok)

        expect(JSON.parse(response.body)["spot"]).to eq(
          "id" => spot.id,
          "name" => spot.name,
          "prefecture_id" => prefecture.id,
          "experience_id" => experience.id,
          "spot_category_id" => spot_category.id,
          "address" => spot.address,
          "latitude" => nil,
          "longitude" => nil,
          "description" => spot.description,
          "website_url" => spot.website_url,
          "published" => true
        )
      end

      it "非公開スポットの詳細も取得できる" do
        spot.update!(published: false)

        get "/api/v1/admin/spots/#{spot.id}"

        expect(response).to have_http_status(:ok)
        expect(JSON.parse(response.body)["spot"]["published"]).to be false
      end

      it "存在しないスポットの場合は404を返す" do
        get "/api/v1/admin/spots/0"

        expect(response).to have_http_status(:not_found)
      end
    end
        describe "POST /api/v1/admin/spots" do
      it "スポットを正常に登録できる" do
        expect {
          post "/api/v1/admin/spots",
               params: valid_params,
               as: :json
        }.to change(Spot, :count).by(1)

        expect(response).to have_http_status(:created)

        json = JSON.parse(response.body)
        created_spot = Spot.find(json["spot"]["id"])

        expect(created_spot).to have_attributes(
          name: "新しいドッグラン",
          prefecture_id: prefecture.id,
          spot_category_id: spot_category.id,
          experience_id: experience.id,
          address: "東京都八王子市",
          latitude: BigDecimal("35.65"),
          longitude: BigDecimal("139.33"),
          description: "愛犬と遊べるドッグランです",
          website_url: "https://example.com",
          published: false
        )
      end

      it "必須項目のみで登録できる" do
        post "/api/v1/admin/spots",
             params: {
               spot: {
                 name: "テストスポット",
                 prefecture_id: prefecture.id,
                 spot_category_id: spot_category.id
               }
             },
             as: :json

        expect(response).to have_http_status(:created)

        json = JSON.parse(response.body)

        expect(json["spot"]["experience_id"]).to be_nil
        expect(json["spot"]["published"]).to be false
      end

      it "公開状態を指定して登録できる" do
        valid_params[:spot][:published] = true

        post "/api/v1/admin/spots",
             params: valid_params,
             as: :json

        expect(response).to have_http_status(:created)
        expect(JSON.parse(response.body)["spot"]["published"]).to be true
      end

      it "名前が空欄の場合は422を返す" do
        valid_params[:spot][:name] = ""

        expect {
          post "/api/v1/admin/spots",
               params: valid_params,
               as: :json
        }.not_to change(Spot, :count)

        expect(response).to have_http_status(:unprocessable_content)

        expect(JSON.parse(response.body)["errors"]).to include(
          a_hash_including("field" => "spot.name")
        )
      end

      %i[prefecture_id spot_category_id].each do |attribute|
        it "#{attribute}が存在しない場合は422を返す" do
          valid_params[:spot][attribute] = 9_223_372_036_854_775_807

          expect {
            post "/api/v1/admin/spots",
                 params: valid_params,
                 as: :json
          }.not_to change(Spot, :count)

          expect(response).to have_http_status(:unprocessable_content)
        end

        it "#{attribute}の形式が不正な場合は400を返す" do
          valid_params[:spot][attribute] = "abc"

          expect {
            post "/api/v1/admin/spots",
                 params: valid_params,
                 as: :json
          }.not_to change(Spot, :count)

          expect(response).to have_http_status(:bad_request)
        end
      end

      it "公開状態の指定が不正な場合は400を返す" do
        valid_params[:spot][:published] = "invalid"

        expect {
          post "/api/v1/admin/spots",
               params: valid_params,
               as: :json
        }.not_to change(Spot, :count)

        expect(response).to have_http_status(:bad_request)
      end

      it "配列形式のスポット名は400を返す" do
        valid_params[:spot][:name] = [ "不正な名前" ]

        post "/api/v1/admin/spots",
             params: valid_params,
             as: :json

        expect(response).to have_http_status(:bad_request)
      end

      it "spotパラメータが存在しない場合は400を返す" do
        post "/api/v1/admin/spots",
             params: {},
             as: :json

        expect(response).to have_http_status(:bad_request)
      end
    end
        describe "PATCH /api/v1/admin/spots/:id" do
      it "スポット情報を更新できる" do
        patch "/api/v1/admin/spots/#{spot.id}",
              params: valid_params,
              as: :json

        expect(response).to have_http_status(:ok)

        expect(spot.reload).to have_attributes(
          name: "新しいドッグラン",
          experience_id: experience.id,
          address: "東京都八王子市",
          website_url: "https://example.com",
          published: true
        )
      end

      it "指定した項目のみを更新できる" do
        patch "/api/v1/admin/spots/#{spot.id}",
              params: { spot: { name: "変更後の名前" } },
              as: :json

        expect(response).to have_http_status(:ok)

        expect(spot.reload).to have_attributes(
          name: "変更後の名前",
          prefecture_id: prefecture.id,
          spot_category_id: spot_category.id,
          published: true
        )
      end

      it "公開状態を変更できる" do
        patch "/api/v1/admin/spots/#{spot.id}",
              params: { spot: { published: false } },
              as: :json

        expect(response).to have_http_status(:ok)
        expect(spot.reload.published).to be false
      end

      it "体験カテゴリーの関連付けを解除できる" do
        spot.update!(experience: experience)

        patch "/api/v1/admin/spots/#{spot.id}",
              params: { spot: { experience_id: nil } },
              as: :json

        expect(response).to have_http_status(:ok)
        expect(spot.reload.experience_id).to be_nil
      end

      it "更新に失敗した場合は既存データを保持する" do
        patch "/api/v1/admin/spots/#{spot.id}",
              params: {
                spot: {
                  name: "",
                  published: false
                }
              },
              as: :json

        expect(response).to have_http_status(:unprocessable_content)

        expect(spot.reload).to have_attributes(
          name: "森のドッグラン",
          published: true
        )
      end

      it "存在しないスポットの場合は404を返す" do
        patch "/api/v1/admin/spots/0",
              params: valid_params,
              as: :json

        expect(response).to have_http_status(:not_found)
      end
    end
        describe "DELETE /api/v1/admin/spots/:id" do
      it "スポットを削除できる" do
        spot

        expect {
          delete "/api/v1/admin/spots/#{spot.id}"
        }.to change(Spot, :count).by(-1)

        expect(response).to have_http_status(:ok)
        expect(Spot.exists?(spot.id)).to be false
      end

      it "関連付け済みのスポットを削除しても宿は保持される" do
        hotel = Hotel.create!(
          name: "テストホテル",
          prefecture: prefecture,
          address: "東京都新宿区",
          accepts_small_dogs: true,
          published: false
        )

        HotelSpot.create!(
          hotel: hotel,
          spot: spot,
          sort_order: 0
        )

        expect {
          delete "/api/v1/admin/spots/#{spot.id}"
        }.to change(Spot, :count).by(-1)
          .and change(HotelSpot, :count).by(-1)
          .and change(Hotel, :count).by(0)

        expect(response).to have_http_status(:ok)
        expect(Hotel.exists?(hotel.id)).to be true
      end

      it "存在しないスポットの場合は404を返す" do
        delete "/api/v1/admin/spots/0"

        expect(response).to have_http_status(:not_found)
      end
    end
  end
end
