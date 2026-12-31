require 'rails_helper'
require 'tmpdir'
require 'stringio'

RSpec.describe "Public Hotels API", type: :request do
    around do |example|
        service = ActiveStorage::Blob.service

        unless Rails.env.test? &&
               service.is_a?(ActiveStorage::Service::DiskService) &&
               service.name.to_s == "test"
            raise "テスト用ストレージ以外では実行できません"
        end

        original_root = service.root

        Dir.mktmpdir("onevel-public-hotels-test-") do |directory|
            begin
                service.root = directory
                example.run
            ensure
                service.root = original_root
            end
        end
    end

    let(:prefecture) do
        Prefecture.create!(
            name: "東京都",
            region: :kanto
        )
    end

    let(:dog_run) do
        Experience.create!(
            name: "ドッグラン・アジリティ",
            slug: "dog-run"
        )
    end

    let(:water) do
        Experience.create!(
            name: "プール・水遊び",
            slug: "water"
        )
    end

    let(:golden_retriever) do
        DogBreed.create!(
            name: "ゴールデンレトリバー",
            size: :large
        )
    end

    let(:shiba) do
        DogBreed.create!(
            name: "柴犬",
            size: :medium
        )
    end

    def create_hotel_image(hotel, **attributes)
        hotel_image = hotel.hotel_images.build(attributes)

        path = Rails.root.join(
            "spec/fixtures/files/valid.jpg"
        )

        hotel_image.image.attach(
            io: StringIO.new(File.binread(path)),
            filename: "valid.jpg",
            content_type: "image/jpeg"
        )

        hotel_image.save!
        hotel_image
    end

    def create_published_hotel(**attributes)
        golden_retriever

        hotel = Hotel.create!(
            {
                name: "森のホテル",
                prefecture: prefecture,
                address: "東京都新宿区",
                description: "愛犬と自然を楽しめる宿",
                accepts_large_dogs: true
            }.merge(attributes)
        )

        create_hotel_image(hotel)

        hotel.reload
        hotel.update!(published: true)
        hotel
    end

    describe "GET /api/v1/experiences" do
        it "カテゴリーごとに公開済みの宿のみ集計する" do
            first_hotel = create_published_hotel(name: "宿A")
            second_hotel = create_published_hotel(name: "宿B")

            unpublished_hotel = Hotel.create!(
                prefecture: prefecture,
                name: "宿C",
                address: "東京都八王子市"
            )

            dining = Experience.create!(
                name: "食事・記念日グルメ",
                slug: "dining"
            )

            first_hotel.hotel_experiences.create!(
                experience: water,
                description: "プールを利用できます"
            )

            first_hotel.hotel_experiences.create!(
                experience: dog_run,
                description: "ドッグランを利用できます"
            )

            second_hotel.hotel_experiences.create!(
                experience: water,
                description: "水遊びを楽しめます"
            )

            unpublished_hotel.hotel_experiences.create!(
                experience: dog_run,
                description: "ドッグランを利用できます"
            )

            get "/api/v1/experiences"

            expect(response).to have_http_status(:ok)

            json = JSON.parse(response.body)

            counts = json.fetch("experiences").to_h do |experience|
                [
                    experience.fetch("id"),
                    experience.fetch("hotel_count")
                ]
            end

            expect(counts).to eq(
                water.id => 2,
                dog_run.id => 1,
                dining.id => 0
            )
        end
    end

    describe "GET /api/v1/hotels" do
        context "体験カテゴリーによる絞り込み" do
            let!(:dog_run_hotel) do
                create_published_hotel(name: "ドッグランの宿")
            end

            let!(:water_hotel) do
                create_published_hotel(name: "水遊びの宿")
            end

            let!(:both_hotel) do
                create_published_hotel(name: "両方楽しめる宿")
            end

            let!(:other_hotel) do
                create_published_hotel(name: "カテゴリー未設定の宿")
            end

            before do
                dog_run_hotel.hotel_experiences.create!(
                    experience: dog_run,
                    description: "ドッグランを利用できます"
                )

                water_hotel.hotel_experiences.create!(
                    experience: water,
                    description: "プールを利用できます"
                )

                both_hotel.hotel_experiences.create!(
                    experience: dog_run,
                    description: "ドッグランを利用できます"
                )

                both_hotel.hotel_experiences.create!(
                    experience: water,
                    description: "プールを利用できます"
                )
            end

            it "単一カテゴリーで絞り込める" do
                get "/api/v1/hotels", params: {
                    experiences: "dog-run"
                }

                expect(response).to have_http_status(:ok)

                json = JSON.parse(response.body)

                expect(json.fetch("hotels").pluck("id")).to contain_exactly(
                    dog_run_hotel.id,
                    both_hotel.id
                )

                expect(json.fetch("pagination").fetch("total_count")).to eq(2)

                hotel = json.fetch("hotels").find do |item|
                    item.fetch("id") == both_hotel.id
                end

                expect(hotel.fetch("experiences").pluck("slug")).to contain_exactly(
                    "dog-run",
                    "water"
                )
            end

            it "複数カテゴリーでOR検索でき、宿が重複しない" do
                get "/api/v1/hotels", params: {
                    experiences: "dog-run,water"
                }

                expect(response).to have_http_status(:ok)

                json = JSON.parse(response.body)

                expect(json.fetch("hotels").pluck("id")).to contain_exactly(
                    dog_run_hotel.id,
                    water_hotel.id,
                    both_hotel.id
                )

                expect(json.fetch("pagination").fetch("total_count")).to eq(3)
            end

            it "検索条件に該当しても非公開の宿は表示されない" do
                unpublished_hotel = Hotel.create!(
                    prefecture: prefecture,
                    name: "非公開の宿",
                    address: "東京都八王子市"
                )

                unpublished_hotel.hotel_experiences.create!(
                    experience: dog_run,
                    description: "ドッグランを利用できます"
                )

                get "/api/v1/hotels", params: {
                    experiences: "dog-run"
                }

                expect(response).to have_http_status(:ok)

                json = JSON.parse(response.body)

                expect(json.fetch("hotels").pluck("id")).to contain_exactly(
                    dog_run_hotel.id,
                    both_hotel.id
                )
            end

            it "該当する宿が存在しない場合は空配列を返す" do
                Experience.create!(
                    name: "観光地巡り",
                    slug: "sightseeing"
                )

                get "/api/v1/hotels", params: {
                    experiences: "sightseeing"
                }

                expect(response).to have_http_status(:ok)

                json = JSON.parse(response.body)

                expect(json.fetch("hotels")).to eq([])
                expect(json.fetch("pagination").fetch("total_count")).to eq(0)
            end

            it "存在しないカテゴリーを指定した場合は空配列を返す" do
                get "/api/v1/hotels", params: {
                    experiences: "unknown"
                }

                expect(response).to have_http_status(:ok)

                json = JSON.parse(response.body)

                expect(json.fetch("hotels")).to eq([])
                expect(json.fetch("pagination").fetch("total_count")).to eq(0)
            end
        end

        context "犬種による絞り込み" do
            let!(:large_hotel) do
                create_published_hotel(
                    name: "大型犬受け入れ可の宿"
                )
            end

            let!(:both_hotel) do
                create_published_hotel(
                    name: "大型犬・中型犬受け入れ可の宿",
                    accepts_medium_dogs: true
                )
            end

            let!(:rejected_hotel) do
                create_published_hotel(
                    name: "ゴールデンレトリバー不可の宿",
                    accepts_medium_dogs: true
                )
            end

            before do
                rejected_hotel.hotel_dog_acceptances.create!(
                    dog_breed: golden_retriever,
                    accepted: false
                )
            end

            it "犬種のみで検索でき、個別の受け入れ不可設定を優先する" do
                get "/api/v1/hotels", params: {
                    dog_breed_ids: golden_retriever.id.to_s
                }

                expect(response).to have_http_status(:ok)

                json = JSON.parse(response.body)

                expect(json.fetch("hotels").pluck("id")).to contain_exactly(
                    large_hotel.id,
                    both_hotel.id
                )

                expect(json.fetch("pagination").fetch("total_count")).to eq(2)
            end

            it "複数犬種をAND条件で検索できる" do
                get "/api/v1/hotels", params: {
                    dog_breed_ids: "#{golden_retriever.id},#{shiba.id}"
                }

                expect(response).to have_http_status(:ok)

                json = JSON.parse(response.body)

                expect(json.fetch("hotels").pluck("id")).to contain_exactly(
                    both_hotel.id
                )
            end

            it "体験カテゴリーと犬種をAND条件で検索できる" do
                both_hotel.hotel_experiences.create!(
                    experience: dog_run,
                    description: "ドッグランを利用できます"
                )

                rejected_hotel.hotel_experiences.create!(
                    experience: dog_run,
                    description: "ドッグランを利用できます"
                )

                get "/api/v1/hotels", params: {
                    experiences: "dog-run",
                    dog_breed_ids: golden_retriever.id.to_s
                }

                expect(response).to have_http_status(:ok)

                json = JSON.parse(response.body)

                expect(json.fetch("hotels").pluck("id")).to contain_exactly(
                    both_hotel.id
                )
            end

            it "犬種条件に該当しても非公開の宿は取得しない" do
                Hotel.create!(
                    prefecture: prefecture,
                    name: "非公開の宿",
                    address: "東京都新宿区",
                    accepts_large_dogs: true
                )

                get "/api/v1/hotels", params: {
                    dog_breed_ids: golden_retriever.id.to_s
                }

                expect(response).to have_http_status(:ok)

                json = JSON.parse(response.body)

                expect(json.fetch("hotels").pluck("id")).to contain_exactly(
                    large_hotel.id,
                    both_hotel.id
                )
            end

            it "該当する宿が存在しない場合は空配列を返す" do
                chihuahua = DogBreed.create!(
                    name: "チワワ",
                    size: :small
                )

                get "/api/v1/hotels", params: {
                    dog_breed_ids: chihuahua.id.to_s
                }

                expect(response).to have_http_status(:ok)

                json = JSON.parse(response.body)

                expect(json.fetch("hotels")).to eq([])
                expect(json.fetch("pagination").fetch("total_count")).to eq(0)
            end

            it "重複した犬種IDを除去して検索する" do
                get "/api/v1/hotels", params: {
                    dog_breed_ids: "#{golden_retriever.id},#{golden_retriever.id}"
                }

                expect(response).to have_http_status(:ok)

                json = JSON.parse(response.body)

                expect(json.fetch("hotels").pluck("id")).to contain_exactly(
                    large_hotel.id,
                    both_hotel.id
                )
            end

            it "存在しない犬種IDを指定すると400を返す" do
                get "/api/v1/hotels", params: {
                    dog_breed_ids: (DogBreed.maximum(:id) + 1).to_s
                }

                expect(response).to have_http_status(:bad_request)
            end

            [ "", "abc", "0", "-1", "1.5", "1,", [ "1" ] ].each do |value|
                it "不正な犬種ID #{value.inspect} を指定すると400を返す" do
                    get "/api/v1/hotels", params: {
                        dog_breed_ids: value
                    }

                    expect(response).to have_http_status(:bad_request)
                end
            end

            it "4種類以上の犬種を指定すると400を返す" do
                chihuahua = DogBreed.create!(
                    name: "チワワ",
                    size: :small
                )

                great_dane = DogBreed.create!(
                    name: "グレートデーン",
                    size: :giant
                )

                get "/api/v1/hotels", params: {
                    dog_breed_ids: [
                        golden_retriever.id,
                        shiba.id,
                        chihuahua.id,
                        great_dane.id
                    ].join(",")
                }

                expect(response).to have_http_status(:bad_request)
            end

            it "犬種による絞り込み後にページネーションを適用する" do
                get "/api/v1/hotels", params: {
                    dog_breed_ids: golden_retriever.id.to_s,
                    page: 2
                }

                expect(response).to have_http_status(:ok)

                json = JSON.parse(response.body)

                expect(json.fetch("hotels")).to eq([])

                expect(json.fetch("pagination")).to include(
                    "current_page" => 2,
                    "per_page" => 20,
                    "total_count" => 2,
                    "total_pages" => 1
                )
            end
        end

        context "都道府県による絞り込み" do
            let(:chiba) do
                Prefecture.create!(
                    name: "千葉県",
                    region: :kanto
                )
            end

            let(:tochigi) do
                Prefecture.create!(
                    name: "栃木県",
                    region: :kanto
                )
            end

            let!(:tokyo_hotel) do
                create_published_hotel(
                    name: "東京都の宿"
                )
            end

            let!(:chiba_hotel) do
                create_published_hotel(
                    name: "千葉県の宿",
                    prefecture: chiba,
                    address: "千葉県館山市",
                    accepts_medium_dogs: true
                )
            end

            let!(:tochigi_hotel) do
                create_published_hotel(
                    name: "栃木県の宿",
                    prefecture: tochigi,
                    address: "栃木県那須郡"
                )
            end

            it "単一都道府県で絞り込み、非公開の宿を除外する" do
                Hotel.create!(
                    prefecture: chiba,
                    name: "非公開の宿",
                    address: "千葉県千葉市"
                )

                get "/api/v1/hotels", params: {
                    prefecture_ids: chiba.id.to_s
                }

                expect(response).to have_http_status(:ok)

                json = JSON.parse(response.body)

                expect(json.fetch("hotels").pluck("id")).to contain_exactly(
                    chiba_hotel.id
                )

                expect(json.fetch("pagination").fetch("total_count")).to eq(1)
            end

            it "複数都道府県でOR検索できる" do
                get "/api/v1/hotels", params: {
                    prefecture_ids: "#{chiba.id},#{tochigi.id}"
                }

                expect(response).to have_http_status(:ok)

                json = JSON.parse(response.body)

                expect(json.fetch("hotels").pluck("id")).to contain_exactly(
                    chiba_hotel.id,
                    tochigi_hotel.id
                )

                expect(json.fetch("pagination").fetch("total_count")).to eq(2)
            end

            it "重複した都道府県IDを除去して検索する" do
                get "/api/v1/hotels", params: {
                    prefecture_ids: "#{chiba.id},#{chiba.id}"
                }

                expect(response).to have_http_status(:ok)

                json = JSON.parse(response.body)

                expect(json.fetch("hotels").pluck("id")).to contain_exactly(
                    chiba_hotel.id
                )
            end

            it "該当する宿が存在しない場合は空配列を返す" do
                kanagawa = Prefecture.create!(
                    name: "神奈川県",
                    region: :kanto
                )

                get "/api/v1/hotels", params: {
                    prefecture_ids: kanagawa.id.to_s
                }

                expect(response).to have_http_status(:ok)

                json = JSON.parse(response.body)

                expect(json.fetch("hotels")).to eq([])
                expect(json.fetch("pagination").fetch("total_count")).to eq(0)
            end

            it "体験カテゴリーと都道府県をAND条件で検索できる" do
                [ tokyo_hotel, chiba_hotel ].each do |hotel|
                    hotel.hotel_experiences.create!(
                        experience: dog_run,
                        description: "ドッグランを利用できます"
                    )
                end

                get "/api/v1/hotels", params: {
                    experiences: "dog-run",
                    prefecture_ids: "#{chiba.id},#{tochigi.id}"
                }

                expect(response).to have_http_status(:ok)

                json = JSON.parse(response.body)

                expect(json.fetch("hotels").pluck("id")).to contain_exactly(
                    chiba_hotel.id
                )
            end

            it "犬種と都道府県をAND条件で検索できる" do
                tokyo_hotel.update!(accepts_medium_dogs: true)

                get "/api/v1/hotels", params: {
                    dog_breed_ids: shiba.id.to_s,
                    prefecture_ids: "#{chiba.id},#{tochigi.id}"
                }

                expect(response).to have_http_status(:ok)

                json = JSON.parse(response.body)

                expect(json.fetch("hotels").pluck("id")).to contain_exactly(
                    chiba_hotel.id
                )
            end

            it "体験カテゴリー・犬種・都道府県をAND条件で検索できる" do
                tokyo_hotel.update!(accepts_medium_dogs: true)

                [ tokyo_hotel, chiba_hotel, tochigi_hotel ].each do |hotel|
                    hotel.hotel_experiences.create!(
                        experience: dog_run,
                        description: "ドッグランを利用できます"
                    )
                end

                get "/api/v1/hotels", params: {
                    experiences: "dog-run",
                    dog_breed_ids: shiba.id.to_s,
                    prefecture_ids: "#{chiba.id},#{tochigi.id}"
                }

                expect(response).to have_http_status(:ok)

                json = JSON.parse(response.body)

                expect(json.fetch("hotels").pluck("id")).to contain_exactly(
                    chiba_hotel.id
                )
            end

            it "存在しない都道府県IDを指定すると400を返す" do
                get "/api/v1/hotels", params: {
                    prefecture_ids: "#{chiba.id},#{Prefecture.maximum(:id) + 1}"
                }

                expect(response).to have_http_status(:bad_request)
            end

            [
                "",
                "abc",
                "0",
                "-1",
                "1.5",
                "1,",
                "1,,2",
                "9223372036854775808",
                [ "1" ],
                { id: "1" }
            ].each do |value|
                it "不正な都道府県ID #{value.inspect} を指定すると400を返す" do
                    get "/api/v1/hotels", params: {
                        prefecture_ids: value
                    }

                    expect(response).to have_http_status(:bad_request)
                end
            end

            it "48件以上の都道府県IDを指定すると400を返す" do
                get "/api/v1/hotels", params: {
                    prefecture_ids: (1..48).to_a.join(",")
                }

                expect(response).to have_http_status(:bad_request)

                expect(JSON.parse(response.body)).to eq(
                    {
                        "error" => "都道府県は最大47件まで指定できます"
                    }
                )
            end

            it "都道府県による絞り込み後にページネーションを適用する" do
                get "/api/v1/hotels", params: {
                    prefecture_ids: "#{chiba.id},#{tochigi.id}",
                    page: 2
                }

                expect(response).to have_http_status(:ok)

                json = JSON.parse(response.body)

                expect(json.fetch("hotels")).to eq([])

                expect(json.fetch("pagination")).to include(
                    "current_page" => 2,
                    "per_page" => 20,
                    "total_count" => 2,
                    "total_pages" => 1
                )
            end
        end

        it "未ログインでも公開済みの宿のみ取得できる" do
            published_hotel = create_published_hotel(
                price_summary: "1泊15,000円〜"
            )

            HotelExperience.create!(
                hotel: published_hotel,
                experience: dog_run,
                description: "ドッグランを利用できます"
            )

            unpublished_hotel = Hotel.create!(
                prefecture: prefecture,
                name: "非公開ホテル",
                address: "東京都八王子市"
            )

            get "/api/v1/hotels"

            expect(response).to have_http_status(:ok)

            json = JSON.parse(response.body)
            hotels = json.fetch("hotels")

            expect(hotels.size).to eq(1)

            expect(hotels.first).to include(
                "id" => published_hotel.id,
                "name" => published_hotel.name,
                "prefecture_name" => prefecture.name,
                "address" => published_hotel.address,
                "description" => published_hotel.description,
                "price_summary" => published_hotel.price_summary
            )

            expect(hotels.first.fetch("experiences")).to eq(
                [
                    {
                        "id" => dog_run.id,
                        "name" => dog_run.name,
                        "slug" => dog_run.slug
                    }
                ]
            )

            expect(hotels.pluck("id")).not_to include(
                unpublished_hotel.id
            )

            expect(json.fetch("pagination")).to eq(
                {
                    "current_page" => 1,
                    "per_page" => 20,
                    "total_count" => 1,
                    "total_pages" => 1
                }
            )
        end

        it "公開済みの宿が存在しない場合は空配列を返す" do
            get "/api/v1/hotels"

            expect(response).to have_http_status(:ok)

            json = JSON.parse(response.body)

            expect(json.fetch("hotels")).to eq([])

            expect(json.fetch("pagination")).to eq(
                {
                    "current_page" => 1,
                    "per_page" => 20,
                    "total_count" => 0,
                    "total_pages" => 0
                }
            )
        end

        it "公開済みの宿を更新日時の降順で20件ずつ取得できる" do
            hotels = Array.new(21) do |index|
                create_published_hotel(
                    name: "テストホテル#{index + 1}"
                )
            end

            hotels.each_with_index do |hotel, index|
                hotel.update!(
                    updated_at: Time.current.beginning_of_day + index.minutes
                )
            end

            get "/api/v1/hotels", params: { page: 1 }

            expect(response).to have_http_status(:ok)

            json = JSON.parse(response.body)

            expect(json.fetch("hotels").pluck("id")).to eq(
                hotels.reverse.first(20).map(&:id)
            )

            expect(json.fetch("pagination")).to eq(
                {
                    "current_page" => 1,
                    "per_page" => 20,
                    "total_count" => 21,
                    "total_pages" => 2
                }
            )

            get "/api/v1/hotels", params: { page: 2 }

            expect(response).to have_http_status(:ok)

            json = JSON.parse(response.body)

            expect(json.fetch("hotels").pluck("id")).to eq(
                [ hotels.first.id ]
            )

            expect(json.fetch("pagination")).to include(
                "current_page" => 2,
                "total_count" => 21,
                "total_pages" => 2
            )
        end

        it "表示順に関係なくトップ画像を優先取得する" do
            hotel = create_published_hotel

            primary_image = create_hotel_image(
                hotel,
                sort_order: 3,
                is_primary: true
            )

            get "/api/v1/hotels"

            expect(response).to have_http_status(:ok)

            json = JSON.parse(response.body)

            expect(json.fetch("hotels").first.fetch("image_url")).to eq(
                Rails.application.routes.url_helpers.rails_blob_path(
                    primary_image.image,
                    only_path: true
                )
            )
        end

        it "トップ画像が未設定の場合は表示順とID順で画像を取得する" do
            hotel = create_published_hotel

            hotel.hotel_images.first.update!(sort_order: 3)

            first_image = create_hotel_image(
                hotel,
                sort_order: 1
            )

            create_hotel_image(
                hotel,
                sort_order: 1
            )

            get "/api/v1/hotels"

            expect(response).to have_http_status(:ok)

            json = JSON.parse(response.body)

            expect(json.fetch("hotels").first.fetch("image_url")).to eq(
                Rails.application.routes.url_helpers.rails_blob_path(
                    first_image.image,
                    only_path: true
                )
            )
        end
    end

    describe "GET /api/v1/hotels/:id" do
        context "周辺スポットの取得" do
            let(:hotel) { create_published_hotel }

            let(:spot_category) do
                SpotCategory.create!(
                    name: "ドッグラン",
                    slug: "dog_run",
                    icon: "dog",
                    color: "#43836a",
                    sort_order: 1
                )
            end

            let(:park_category) do
                SpotCategory.create!(
                    name: "公園・散策スポット",
                    slug: "park",
                    icon: "trees",
                    color: "#43836a",
                    sort_order: 2
                )
            end

            let(:first_spot) do
                Spot.create!(
                    name: "森のドッグラン",
                    prefecture: prefecture,
                    spot_category: spot_category,
                    published: true
                )
            end

            let(:second_spot) do
                Spot.create!(
                    name: "湖畔の公園",
                    prefecture: prefecture,
                    spot_category: park_category,
                    published: true
                )
            end

            let(:unpublished_spot) do
                Spot.create!(
                    name: "非公開ドッグラン",
                    prefecture: prefecture,
                    spot_category: spot_category,
                    published: false
                )
            end

            let(:unrelated_spot) do
                Spot.create!(
                    name: "未関連のドッグラン",
                    prefecture: prefecture,
                    spot_category: spot_category,
                    published: true
                )
            end

            it "関連付け済みの公開スポットのみを表示順に取得できる" do
                unrelated_spot

                hotel.hotel_spots.create!(
                    spot: first_spot,
                    sort_order: 2
                )

                hotel.hotel_spots.create!(
                    spot: second_spot,
                    sort_order: 0
                )

                hotel.hotel_spots.create!(
                    spot: unpublished_spot,
                    sort_order: 1
                )

                get "/api/v1/hotels/#{hotel.id}"

                expect(response).to have_http_status(:ok)

                spots = JSON.parse(response.body)
                            .fetch("hotel")
                            .fetch("spots")

                expect(spots).to eq([
                    {
                        "id" => second_spot.id,
                        "name" => second_spot.name,
                        "spot_category" => {
                            "icon" => park_category.icon,
                            "color" => park_category.color
                        }
                    },
                    {
                        "id" => first_spot.id,
                        "name" => first_spot.name,
                        "spot_category" => {
                            "icon" => spot_category.icon,
                            "color" => spot_category.color
                        }
                    }
                ])
            end

            it "sort_orderが同じ場合は関連付けID順に取得できる" do
                hotel.hotel_spots.create!(
                    spot: second_spot,
                    sort_order: 0
                )

                hotel.hotel_spots.create!(
                    spot: first_spot,
                    sort_order: 0
                )

                get "/api/v1/hotels/#{hotel.id}"

                expect(response).to have_http_status(:ok)

                spots = JSON.parse(response.body)
                            .fetch("hotel")
                            .fetch("spots")

                expect(spots.pluck("id")).to eq(
                    [ second_spot.id, first_spot.id ]
                )
            end

            it "関連付けがない場合は空配列を返す" do
                unrelated_spot

                get "/api/v1/hotels/#{hotel.id}"

                expect(response).to have_http_status(:ok)

                expect(
                    JSON.parse(response.body)
                        .fetch("hotel")
                        .fetch("spots")
                ).to eq([])
            end

            it "関連付け済みのスポットがすべて非公開の場合は空配列を返す" do
                hotel.hotel_spots.create!(
                    spot: unpublished_spot,
                    sort_order: 0
                )

                get "/api/v1/hotels/#{hotel.id}"

                expect(response).to have_http_status(:ok)

                expect(
                    JSON.parse(response.body)
                        .fetch("hotel")
                        .fetch("spots")
                ).to eq([])
            end
        end

        it "未ログインでも公開済みの宿詳細と関連データを取得できる" do
            hotel = create_published_hotel(
                price_summary: "1泊15,000円〜",
                dog_stay_conditions: "客室内ではマナーウェアを着用",
                reservation_url: "https://example.com/reservation"
            )

            HotelExperience.create!(
                hotel: hotel,
                experience: dog_run,
                description: "ドッグランを利用できます"
            )

            HotelDogAcceptance.create!(
                hotel: hotel,
                dog_breed: golden_retriever,
                accepted: true,
                max_dogs: 2
            )

            HotelDogAcceptance.create!(
                hotel: hotel,
                dog_breed: shiba,
                accepted: false
            )

            second_faq = HotelFaq.create!(
                hotel: hotel,
                question: "駐車場はありますか？",
                answer: "無料駐車場があります。",
                sort_order: 2
            )

            first_faq = HotelFaq.create!(
                hotel: hotel,
                question: "愛犬と食事できますか？",
                answer: "愛犬と一緒に食事できます。",
                sort_order: 1
            )

            normal_image = hotel.hotel_images.first
            normal_image.update!(sort_order: 2)

            primary_image = create_hotel_image(
                hotel,
                experience: dog_run,
                caption: "ドッグランの写真",
                sort_order: 1,
                is_primary: true
            )

            get "/api/v1/hotels/#{hotel.id}"

            expect(response).to have_http_status(:ok)

            json = JSON.parse(response.body)
            detail = json.fetch("hotel")

            expect(detail).to include(
                "id" => hotel.id,
                "name" => hotel.name,
                "prefecture_id" => prefecture.id,
                "prefecture_name" => prefecture.name,
                "address" => hotel.address,
                "description" => hotel.description,
                "price_summary" => hotel.price_summary,
                "dog_stay_conditions" => hotel.dog_stay_conditions,
                "accepts_large_dogs" => true,
                "reservation_url" => hotel.reservation_url
            )

            expect(detail.fetch("hotel_experiences")).to eq(
                [
                    {
                        "experience_id" => dog_run.id,
                        "name" => dog_run.name,
                        "slug" => dog_run.slug,
                        "description" => "ドッグランを利用できます"
                    }
                ]
            )

            expect(detail.fetch("hotel_dog_acceptances")).to contain_exactly(
                a_hash_including(
                    "dog_breed_id" => golden_retriever.id,
                    "name" => golden_retriever.name,
                    "size" => "large",
                    "accepted" => true,
                    "max_dogs" => 2
                ),
                a_hash_including(
                    "dog_breed_id" => shiba.id,
                    "name" => shiba.name,
                    "size" => "medium",
                    "accepted" => false,
                    "max_dogs" => nil
                )
            )

            expect(detail.fetch("hotel_faqs").pluck("id")).to eq(
                [ first_faq.id, second_faq.id ]
            )

            expect(detail.fetch("hotel_faqs").first).to include(
                "question" => first_faq.question,
                "answer" => first_faq.answer,
                "sort_order" => 1
            )

            images = detail.fetch("hotel_images")

            expect(images.pluck("id")).to eq(
                [ primary_image.id, normal_image.id ]
            )

            expect(images.first).to include(
                "experience_id" => dog_run.id,
                "caption" => primary_image.caption,
                "sort_order" => 1,
                "is_primary" => true,
                "image_url" => Rails.application.routes.url_helpers.rails_blob_path(
                    primary_image.image,
                    only_path: true
                )
            )

            expect(images.last).to include(
                "is_primary" => false,
                "sort_order" => 2
            )
        end

        it "非公開の宿に直接アクセスすると404を返す" do
            hotel = Hotel.create!(
                prefecture: prefecture,
                name: "非公開ホテル",
                address: "東京都八王子市"
            )

            get "/api/v1/hotels/#{hotel.id}"

            expect(response).to have_http_status(:not_found)

            expect(JSON.parse(response.body)).to eq(
                {
                    "error" => "宿が見つかりませんでした"
                }
            )
        end

        it "存在しない宿にアクセスすると404を返す" do
            get "/api/v1/hotels/999999999"

            expect(response).to have_http_status(:not_found)

            expect(JSON.parse(response.body)).to eq(
                {
                    "error" => "宿が見つかりませんでした"
                }
            )
        end
    end
end
