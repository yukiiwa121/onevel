require 'rails_helper'
require "tmpdir"
require "tempfile"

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

  let(:dog_run) do
    Experience.create!(
      name: "ドッグラン・アジリティ",
      slug: "dog-run"
    )
  end

  let(:walking) do
    Experience.create!(
      name: "森林散策・ウォーキング",
      slug: "walking"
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

  describe "GET /api/v1/admin/hotels" do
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

      let!(:published_hotel) do
        hotel = Hotel.create!(
          name: "森のホテル",
          prefecture: prefecture,
          address: "東京都新宿区",
          accepts_large_dogs: true
        )

        golden_retriever

        hotel_image = hotel.hotel_images.build
        hotel_image.image.attach(
          io: File.open(
            Rails.root.join("spec/fixtures/files/valid.jpg")
          ),
          filename: "valid.jpg",
          content_type: "image/jpeg"
        )
        hotel_image.save!

        hotel.update!(published: true)
        hotel
      end

      let!(:unpublished_hotel) do
        Hotel.create!(
          name: "湖畔のコテージ",
          prefecture: prefecture,
          address: "東京都八王子市"
        )
      end

      it "公開・非公開の宿一覧を取得できる" do
        get "/api/v1/admin/hotels"

        expect(response).to have_http_status(:ok)

        json = JSON.parse(response.body)

        expect(json["hotels"]).to contain_exactly(
          a_hash_including(
            "id" => published_hotel.id,
            "name" => published_hotel.name,
            "prefecture_name" => prefecture.name,
            "address" => published_hotel.address,
            "published" => true
          ),
          a_hash_including(
            "id" => unpublished_hotel.id,
            "published" => false
          )
        )

        expect(json["pagination"]).to eq(
          {
            "current_page" => 1,
            "per_page" => 20,
            "total_count" => 2,
            "total_pages" => 1
          }
        )
      end

      it "更新日時の降順で宿を取得できる" do
        published_hotel.update!(updated_at: 2.days.ago)
        unpublished_hotel.update!(updated_at: 1.day.ago)

        get "/api/v1/admin/hotels"

        expect(response).to have_http_status(:ok)

        json = JSON.parse(response.body)

        expect(json["hotels"].pluck("id")).to eq(
          [ unpublished_hotel.id, published_hotel.id ]
        )
      end

      it "宿名の部分一致検索ができる" do
        get "/api/v1/admin/hotels",
            params: { keyword: "ホテル" }

        expect(response).to have_http_status(:ok)

        json = JSON.parse(response.body)

        expect(json["hotels"].pluck("id")).to eq(
          [ published_hotel.id ]
        )
      end

      it "公開済みの宿に絞り込める" do
        get "/api/v1/admin/hotels",
            params: { published: "true" }

        expect(response).to have_http_status(:ok)

        json = JSON.parse(response.body)

        expect(json["hotels"].pluck("id")).to eq(
          [ published_hotel.id ]
        )
      end

      it "非公開の宿に絞り込める" do
        get "/api/v1/admin/hotels",
            params: { published: "false" }

        expect(response).to have_http_status(:ok)

        json = JSON.parse(response.body)

        expect(json["hotels"].pluck("id")).to eq(
          [ unpublished_hotel.id ]
        )
      end

      it "宿名検索と公開状態の絞り込みを組み合わせられる" do
        get "/api/v1/admin/hotels",
            params: {
              keyword: "ホテル",
              published: "false"
            }

        expect(response).to have_http_status(:ok)

        json = JSON.parse(response.body)

        expect(json["hotels"]).to be_empty
        expect(json["pagination"]["total_count"]).to eq(0)
      end

      it "1ページ20件でページネーションできる" do
        19.times do |index|
          Hotel.create!(
            name: "テストホテル#{index}",
            prefecture: prefecture,
            address: "東京都"
          )
        end

        get "/api/v1/admin/hotels"

        expect(response).to have_http_status(:ok)

        first_page = JSON.parse(response.body)

        expect(first_page["hotels"].size).to eq(20)

        expect(first_page["pagination"]).to eq(
          {
            "current_page" => 1,
            "per_page" => 20,
            "total_count" => 21,
            "total_pages" => 2
          }
        )

        get "/api/v1/admin/hotels",
            params: { page: 2 }

        expect(response).to have_http_status(:ok)

        second_page = JSON.parse(response.body)

        expect(second_page["hotels"].size).to eq(1)
        expect(second_page["pagination"]["current_page"]).to eq(2)

        expect(
          first_page["hotels"].pluck("id") &
          second_page["hotels"].pluck("id")
        ).to be_empty
      end

      it "該当する宿がない場合は空の一覧を返す" do
        get "/api/v1/admin/hotels",
            params: { keyword: "存在しない宿" }

        expect(response).to have_http_status(:ok)

        json = JSON.parse(response.body)

        expect(json["hotels"]).to be_empty
        expect(json["pagination"]["total_count"]).to eq(0)
        expect(json["pagination"]["total_pages"]).to eq(0)
      end
    end

    context "ログインしていない場合" do
      it "宿一覧を取得できない" do
        get "/api/v1/admin/hotels"

        expect(response).to have_http_status(:unauthorized)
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

      it "宿一覧を取得できない" do
        get "/api/v1/admin/hotels"

        expect(response).to have_http_status(:forbidden)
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

      it "宿一覧を取得できない" do
        get "/api/v1/admin/hotels"

        expect(response).to have_http_status(:forbidden)
      end
    end
  end

  describe "GET /api/v1/admin/hotels/:id" do
    let!(:hotel) do
      Hotel.create!(
        name: "森のホテル",
        prefecture: prefecture,
        address: "東京都新宿区",
        description: "愛犬と自然を楽しめる宿",
        accepts_large_dogs: true
      )
    end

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

      def create_hotel_image(hotel, **attributes)
        hotel_image = hotel.hotel_images.build(attributes)

        File.open(
          Rails.root.join("spec/fixtures/files/valid.jpg")
        ) do |file|
          hotel_image.image.attach(
            io: file,
            filename: "valid.jpg",
            content_type: "image/jpeg"
          )
          hotel_image.save!
        end

        hotel_image
      end

      it "公開済みの宿の基本情報と関連データを取得できる" do
        hotel_experience = hotel.hotel_experiences.create!(
          experience: dog_run,
          description: "広いドッグランがある"
        )

        dog_acceptance = hotel.hotel_dog_acceptances.create!(
          dog_breed: golden_retriever,
          accepted: true,
          max_dogs: 2
        )

        faq = hotel.hotel_faqs.create!(
          question: "大型犬も宿泊できますか？",
          answer: "宿泊できます",
          sort_order: 1
        )

        create_hotel_image(hotel)
        hotel.update!(published: true)

        get "/api/v1/admin/hotels/#{hotel.id}"

        expect(response).to have_http_status(:ok)

        json = JSON.parse(response.body)["hotel"]

        expect(json).to include(
          "id" => hotel.id,
          "name" => hotel.name,
          "prefecture_id" => prefecture.id,
          "address" => hotel.address,
          "description" => hotel.description,
          "accepts_large_dogs" => true,
          "published" => true
        )

        expect(json["hotel_experiences"]).to contain_exactly(
          a_hash_including(
            "id" => hotel_experience.id,
            "experience_id" => dog_run.id,
            "description" => hotel_experience.description
          )
        )

        expect(json["hotel_dog_acceptances"]).to contain_exactly(
          a_hash_including(
            "id" => dog_acceptance.id,
            "dog_breed_id" => golden_retriever.id,
            "accepted" => true,
            "max_dogs" => 2
          )
        )

        expect(json["hotel_faqs"]).to contain_exactly(
          a_hash_including(
            "id" => faq.id,
            "question" => faq.question,
            "answer" => faq.answer,
            "sort_order" => 1
          )
        )
      end

      it "非公開の宿を取得できる" do
        get "/api/v1/admin/hotels/#{hotel.id}"

        expect(response).to have_http_status(:ok)

        json = JSON.parse(response.body)["hotel"]

        expect(json["id"]).to eq(hotel.id)
        expect(json["published"]).to be(false)
      end

      it "宿画像のURL・トップ画像設定・体験カテゴリを取得できる" do
        hotel.hotel_experiences.create!(
          experience: dog_run,
          description: "ドッグランがある"
        )

        hotel_image = create_hotel_image(
          hotel,
          experience: dog_run,
          caption: "ドッグランの写真",
          sort_order: 1,
          is_primary: true
        )

        get "/api/v1/admin/hotels/#{hotel.id}"

        expect(response).to have_http_status(:ok)

        json = JSON.parse(response.body)["hotel"]

        expect(json["hotel_images"]).to contain_exactly(
          a_hash_including(
            "id" => hotel_image.id,
            "experience_id" => dog_run.id,
            "caption" => "ドッグランの写真",
            "sort_order" => 1,
            "is_primary" => true,
            "image_url" => a_string_starting_with(
              "/rails/active_storage/blobs/"
            )
          )
        )
      end

      it "FAQと宿画像を指定された表示順で取得できる" do
        second_faq = hotel.hotel_faqs.create!(
          question: "質問2",
          answer: "回答2",
          sort_order: 2
        )

        first_faq = hotel.hotel_faqs.create!(
          question: "質問1",
          answer: "回答1",
          sort_order: 1
        )

        second_image = create_hotel_image(
          hotel,
          sort_order: 2,
          is_primary: true
        )

        first_image = create_hotel_image(
          hotel,
          sort_order: 1
        )

        get "/api/v1/admin/hotels/#{hotel.id}"

        expect(response).to have_http_status(:ok)

        json = JSON.parse(response.body)["hotel"]

        expect(json["hotel_faqs"].pluck("id")).to eq(
          [ first_faq.id, second_faq.id ]
        )

        expect(json["hotel_images"].pluck("id")).to eq(
          [ first_image.id, second_image.id ]
        )
      end

      it "関連データが存在しない場合は空配列を返す" do
        get "/api/v1/admin/hotels/#{hotel.id}"

        expect(response).to have_http_status(:ok)

        json = JSON.parse(response.body)["hotel"]

        expect(json["hotel_experiences"]).to eq([])
        expect(json["hotel_dog_acceptances"]).to eq([])
        expect(json["hotel_faqs"]).to eq([])
        expect(json["hotel_images"]).to eq([])
      end

      it "存在しない宿の場合は404を返す" do
        get "/api/v1/admin/hotels/0"

        expect(response).to have_http_status(:not_found)

        json = JSON.parse(response.body)

        expect(json["error"]).to eq(
          "宿が見つかりませんでした"
        )
      end
    end

    context "ログインしていない場合" do
      it "宿の個別情報を取得できない" do
        get "/api/v1/admin/hotels/#{hotel.id}"

        expect(response).to have_http_status(:unauthorized)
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

      it "宿の個別情報を取得できない" do
        get "/api/v1/admin/hotels/#{hotel.id}"

        expect(response).to have_http_status(:forbidden)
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

      it "宿の個別情報を取得できない" do
        get "/api/v1/admin/hotels/#{hotel.id}"

        expect(response).to have_http_status(:forbidden)
      end
    end
  end

  describe "PATCH /api/v1/admin/hotels/:id" do
        let!(:hotel) do
            Hotel.create!(
                name: "森のホテル",
                prefecture: prefecture,
                address: "東京都新宿区",
                description: "愛犬と自然を楽しめる宿",
                accepts_large_dogs: true
            )
        end

        context "管理者としてログインしている場合" do
            before do
                post "/api/v1/login",
                    params: {
                        email: admin.email,
                        password: password
                    },
                    as: :json
            end

            it "宿の基本情報を更新できる" do
                patch "/api/v1/admin/hotels/#{hotel.id}",
                    params: {
                        hotel: {
                            name: "湖畔のホテル",
                            address: "東京都八王子市",
                            description: "愛犬と湖畔を散策できる宿"
                        }
                    },
                    as: :json

                expect(response).to have_http_status(:ok)

                hotel.reload

                expect(hotel.name).to eq("湖畔のホテル")
                expect(hotel.address).to eq("東京都八王子市")
                expect(hotel.description).to eq(
                    "愛犬と湖畔を散策できる宿"
                )

                json = JSON.parse(response.body)

                expect(json["message"]).to eq("宿情報を更新しました")
                expect(json["hotel"]["id"]).to eq(hotel.id)
                expect(json["hotel"]["name"]).to eq("湖畔のホテル")
            end

            it "送信されていない基本情報は変更しない" do
                patch "/api/v1/admin/hotels/#{hotel.id}",
                    params: {
                        hotel: {
                            name: "新しいホテル名"
                        }
                    },
                    as: :json

                expect(response).to have_http_status(:ok)

                hotel.reload

                expect(hotel.name).to eq("新しいホテル名")
                expect(hotel.prefecture_id).to eq(prefecture.id)
                expect(hotel.address).to eq("東京都新宿区")
                expect(hotel.description).to eq(
                    "愛犬と自然を楽しめる宿"
                )
                expect(hotel.accepts_large_dogs).to be true
                expect(hotel.published).to be false
            end

            it "存在しない宿は更新できない" do
                patch "/api/v1/admin/hotels/0",
                    params: {
                        hotel: {
                            name: "変更後のホテル"
                        }
                    },
                    as: :json

                expect(response).to have_http_status(:not_found)

                json = JSON.parse(response.body)

                expect(json["error"]).to eq(
                    "宿が見つかりませんでした"
                )
            end

            context "関連データが登録されている場合" do
                let!(:hotel_experience) do
                    hotel.hotel_experiences.create!(
                        experience: dog_run,
                        description: "広いドッグランがあります"
                    )
                end

                let!(:hotel_dog_acceptance) do
                    hotel.hotel_dog_acceptances.create!(
                        dog_breed: golden_retriever,
                        accepted: true,
                        max_dogs: 2
                    )
                end

                let!(:hotel_faq) do
                    hotel.hotel_faqs.create!(
                        question: "犬用の食事はありますか？",
                        answer: "あります",
                        sort_order: 1
                    )
                end

              it "関連データを新しい内容に置き換えられる" do
                  patch "/api/v1/admin/hotels/#{hotel.id}",
                      params: {
                          hotel: {
                              hotel_experiences: {
                                  "0" => {
                                      experience_id: walking.id,
                                      description: "森林散策を楽しめます"
                                  }
                              },
                              hotel_dog_acceptances: {
                                  "0" => {
                                      dog_breed_id: shiba.id,
                                      accepted: true,
                                      max_dogs: 1
                                  }
                              },
                              hotel_faqs: {
                                  "0" => {
                                      question: "駐車場はありますか？",
                                      answer: "無料駐車場があります",
                                      sort_order: 1
                                  }
                              }
                          }
                      },
                      as: :json

                  expect(response).to have_http_status(:ok)

                  hotel.reload

                  expect(hotel.hotel_experiences.count).to eq(1)
                  expect(hotel.hotel_experiences.first.experience_id).to eq(
                      walking.id
                  )
                  expect(hotel.hotel_experiences.first.description).to eq(
                      "森林散策を楽しめます"
                  )

                  expect(hotel.hotel_dog_acceptances.count).to eq(1)
                  expect(hotel.hotel_dog_acceptances.first.dog_breed_id).to eq(
                      shiba.id
                  )
                  expect(hotel.hotel_dog_acceptances.first.max_dogs).to eq(1)

                  expect(hotel.hotel_faqs.count).to eq(1)
                  expect(hotel.hotel_faqs.first.question).to eq(
                      "駐車場はありますか？"
                  )
                  expect(hotel.hotel_faqs.first.answer).to eq(
                      "無料駐車場があります"
                  )
              end

              it "送信されていない関連データは保持する" do
                  patch "/api/v1/admin/hotels/#{hotel.id}",
                      params: {
                          hotel: {
                              name: "新しいホテル名"
                          }
                      },
                      as: :json

                  expect(response).to have_http_status(:ok)

                  hotel.reload

                  expect(hotel.name).to eq("新しいホテル名")

                  expect(hotel.hotel_experiences.pluck(:id)).to eq(
                      [ hotel_experience.id ]
                  )
                  expect(hotel.hotel_dog_acceptances.pluck(:id)).to eq(
                      [ hotel_dog_acceptance.id ]
                  )
                  expect(hotel.hotel_faqs.pluck(:id)).to eq(
                      [ hotel_faq.id ]
                  )
              end

              it "空文字列を送信すると関連データを全削除できる" do
                  patch "/api/v1/admin/hotels/#{hotel.id}",
                      params: {
                          hotel: {
                              hotel_experiences: "",
                              hotel_dog_acceptances: "",
                              hotel_faqs: ""
                          }
                      },
                      as: :json

                  expect(response).to have_http_status(:ok)

                  hotel.reload

                  expect(hotel.hotel_experiences).to be_empty
                  expect(hotel.hotel_dog_acceptances).to be_empty
                  expect(hotel.hotel_faqs).to be_empty
              end
            end

            context "画像が登録されている場合" do
                  let!(:hotel_experience) do
                      hotel.hotel_experiences.create!(
                          experience: dog_run,
                          description: "広いドッグランがあります"
                      )
                  end

                  let!(:primary_image) do
                      create_hotel_image(
                          hotel,
                          caption: "宿の外観",
                          sort_order: 1,
                          is_primary: true
                      )
                  end

                  let!(:secondary_image) do
                      create_hotel_image(
                          hotel,
                          experience_id: dog_run.id,
                          caption: "ドッグラン",
                          sort_order: 2,
                          is_primary: false
                      )
                  end

                  def create_hotel_image(hotel, **attributes)
                      hotel_image = hotel.hotel_images.build(attributes)

                      File.open(
                          Rails.root.join("spec/fixtures/files/valid.jpg")
                      ) do |file|
                          hotel_image.image.attach(
                              io: file,
                              filename: "valid.jpg",
                              content_type: "image/jpeg"
                          )
                          hotel_image.save!
                      end

                      hotel_image
                  end

                  it "同じ画像を更新対象と削除対象に指定することはできない" do
                      expect do
                          patch "/api/v1/admin/hotels/#{hotel.id}",
                              params: {
                                  hotel: {
                                      existing_hotel_images: {
                                          "0" => {
                                              id: secondary_image.id,
                                              caption: "変更後の画像"
                                          }
                                      },
                                      deleted_hotel_image_ids: [
                                          secondary_image.id
                                      ]
                                  }
                              },
                              as: :json
                      end.not_to change(HotelImage, :count)

                      expect(response).to have_http_status(:bad_request)

                      expect(secondary_image.reload.caption).to eq(
                          "ドッグラン"
                      )
                      expect(secondary_image.image).to be_attached
                  end

                  it "画像情報を送信しない場合は既存画像を保持する" do
                      primary_blob_id = primary_image.image.blob.id
                      secondary_blob_id = secondary_image.image.blob.id

                      patch "/api/v1/admin/hotels/#{hotel.id}",
                          params: {
                              hotel: {
                                  name: "新しいホテル名"
                              }
                          },
                          as: :json

                      expect(response).to have_http_status(:ok)

                      expect(hotel.reload.hotel_images.count).to eq(2)

                      expect(primary_image.reload.image.blob.id).to eq(
                          primary_blob_id
                      )
                      expect(secondary_image.reload.image.blob.id).to eq(
                          secondary_blob_id
                      )

                      expect(primary_image.is_primary).to be true
                      expect(secondary_image.experience_id).to eq(dog_run.id)
                  end

                  it "既存画像を保持したまま新しい画像を追加できる" do
                    image = fixture_file_upload(
                        "valid.jpg",
                        "image/jpeg"
                    )

                    expect do
                        patch "/api/v1/admin/hotels/#{hotel.id}",
                            params: {
                                hotel: {
                                    hotel_images: {
                                        "0" => {
                                            image: image,
                                            experience_id: dog_run.id,
                                            caption: "新しいドッグラン写真",
                                            sort_order: 3,
                                            is_primary: false
                                        }
                                    }
                                }
                            }
                    end.to change(HotelImage, :count).by(1)

                    expect(response).to have_http_status(:ok)

                    expect(hotel.reload.hotel_images.count).to eq(3)

                    expect(HotelImage.exists?(primary_image.id)).to be true
                    expect(HotelImage.exists?(secondary_image.id)).to be true

                    new_image = hotel.hotel_images.find_by!(
                        caption: "新しいドッグラン写真"
                    )

                    expect(new_image.image).to be_attached
                    expect(new_image.experience_id).to eq(dog_run.id)
                    expect(new_image.sort_order).to eq(3)
                    expect(new_image.is_primary).to be false
                  end

                  it "指定した既存画像だけを削除できる" do
                    expect do
                        patch "/api/v1/admin/hotels/#{hotel.id}",
                            params: {
                                hotel: {
                                    deleted_hotel_image_ids: [
                                        secondary_image.id
                                    ]
                                }
                            },
                            as: :json
                    end.to change(HotelImage, :count).by(-1)

                    expect(response).to have_http_status(:ok)

                    expect(hotel.reload.hotel_images.count).to eq(1)

                    expect(
                        HotelImage.exists?(secondary_image.id)
                    ).to be false

                    expect(
                        HotelImage.exists?(primary_image.id)
                    ).to be true

                    expect(primary_image.reload.image).to be_attached
                    expect(primary_image.is_primary).to be true
                  end

                  it "画像ファイルを変更せず既存画像の設定を更新できる" do
                    original_blob_id = secondary_image.image.blob.id

                    expect do
                        patch "/api/v1/admin/hotels/#{hotel.id}",
                            params: {
                                hotel: {
                                    existing_hotel_images: {
                                        "0" => {
                                            id: secondary_image.id,
                                            experience_id: "",
                                            caption: "宿の庭",
                                            sort_order: 3
                                        }
                                    }
                                }
                            },
                            as: :json
                    end.not_to change(HotelImage, :count)

                    expect(response).to have_http_status(:ok)

                    secondary_image.reload

                    expect(secondary_image.caption).to eq("宿の庭")
                    expect(secondary_image.sort_order).to eq(3)
                    expect(secondary_image.experience_id).to be_nil
                    expect(secondary_image.is_primary).to be false

                    expect(secondary_image.image.blob.id).to eq(
                        original_blob_id
                    )
                  end

                  it "既存画像のトップ画像設定を切り替えられる" do
                    primary_blob_id = primary_image.image.blob.id
                    secondary_blob_id = secondary_image.image.blob.id

                    patch "/api/v1/admin/hotels/#{hotel.id}",
                        params: {
                            hotel: {
                                existing_hotel_images: {
                                    "0" => {
                                        id: secondary_image.id,
                                        is_primary: true
                                    },
                                    "1" => {
                                        id: primary_image.id,
                                        is_primary: false
                                    }
                                }
                            }
                        },
                        as: :json

                    expect(response).to have_http_status(:ok)

                    expect(primary_image.reload.is_primary).to be false
                    expect(secondary_image.reload.is_primary).to be true

                    expect(
                        hotel.hotel_images.where(is_primary: true).count
                    ).to eq(1)

                    expect(primary_image.image.blob.id).to eq(
                        primary_blob_id
                    )
                    expect(secondary_image.image.blob.id).to eq(
                        secondary_blob_id
                    )
                end

                it "トップ画像を複数設定することはできない" do
                    patch "/api/v1/admin/hotels/#{hotel.id}",
                        params: {
                            hotel: {
                                existing_hotel_images: {
                                    "0" => {
                                        id: secondary_image.id,
                                        is_primary: true
                                    }
                                }
                            }
                        },
                        as: :json

                    expect(response).to have_http_status(
                        :unprocessable_content
                    )

                    expect(primary_image.reload.is_primary).to be true
                    expect(secondary_image.reload.is_primary).to be false

                    expect(
                        hotel.hotel_images.where(is_primary: true).count
                    ).to eq(1)
                end

                it "体験カテゴリを削除しても関連画像は保持する" do
                    original_blob_id = secondary_image.image.blob.id

                    expect do
                        patch "/api/v1/admin/hotels/#{hotel.id}",
                            params: {
                                hotel: {
                                    hotel_experiences: ""
                                }
                            },
                            as: :json
                    end.not_to change(HotelImage, :count)

                    expect(response).to have_http_status(:ok)

                    expect(hotel.reload.hotel_experiences).to be_empty

                    secondary_image.reload

                    expect(secondary_image.experience_id).to be_nil
                    expect(secondary_image.caption).to eq("ドッグラン")
                    expect(secondary_image.sort_order).to eq(2)
                    expect(secondary_image.is_primary).to be false
                    expect(secondary_image.image.blob.id).to eq(
                        original_blob_id
                    )

                    expect(primary_image.reload.is_primary).to be true
                end

                it "公開条件を満たす非公開の宿を公開できる" do
                    golden_retriever

                    expect(hotel.published).to be false

                    patch "/api/v1/admin/hotels/#{hotel.id}",
                        params: {
                            hotel: {
                                published: true
                            }
                        },
                        as: :json

                    expect(response).to have_http_status(:ok)

                    expect(hotel.reload.published).to be true
                    expect(hotel.hotel_images.count).to eq(2)

                    json = JSON.parse(response.body)

                    expect(json["hotel"]["published"]).to be true
                end

                context "画像が最大枚数登録されている場合" do
                    before do
                        (HotelImage::MAX_IMAGES - 2).times do |index|
                            create_hotel_image(
                                hotel,
                                caption: "追加画像#{index + 1}",
                                sort_order: index + 3,
                                is_primary: false
                            )
                        end
                    end

                    it "既存画像と新規画像の合計が最大枚数を超える場合は更新できない" do
                      expect(hotel.hotel_images.count).to eq(HotelImage::MAX_IMAGES)

                      image = fixture_file_upload(
                          "valid.jpg",
                          "image/jpeg"
                      )

                      expect do
                          patch "/api/v1/admin/hotels/#{hotel.id}",
                              params: {
                                  hotel: {
                                      hotel_images: {
                                          "0" => {
                                              image: image,
                                              caption: "上限超過の画像",
                                              sort_order: HotelImage::MAX_IMAGES + 1,
                                              is_primary: false
                                          }
                                      }
                                  }
                              }
                      end.not_to change(HotelImage, :count)

                      expect(response).to have_http_status(
                          :unprocessable_content
                      )

                      expect(hotel.reload.hotel_images.count).to eq(HotelImage::MAX_IMAGES)
                  end

                  it "最大枚数登録済みでも画像を削除して新しい画像を追加できる" do
                      expect(hotel.hotel_images.count).to eq(HotelImage::MAX_IMAGES)

                      image = fixture_file_upload(
                          "valid.jpg",
                          "image/jpeg"
                      )

                      expect do
                          patch "/api/v1/admin/hotels/#{hotel.id}",
                              params: {
                                  hotel: {
                                      deleted_hotel_image_ids: [
                                          secondary_image.id
                                      ],
                                      hotel_images: {
                                          "0" => {
                                              image: image,
                                              caption: "入れ替え後の画像",
                                              sort_order: 2,
                                              is_primary: false
                                          }
                                      }
                                  }
                              }
                      end.not_to change(HotelImage, :count)

                      expect(response).to have_http_status(:ok)

                      expect(hotel.reload.hotel_images.count).to eq(HotelImage::MAX_IMAGES)

                      expect(
                          HotelImage.exists?(secondary_image.id)
                      ).to be false

                      new_image = hotel.hotel_images.find_by!(
                          caption: "入れ替え後の画像"
                      )

                      expect(new_image.image).to be_attached
                      expect(primary_image.reload.is_primary).to be true
                  end
                end
                context "他の宿の画像が登録されている場合" do
                    let!(:other_hotel) do
                        Hotel.create!(
                            name: "別のホテル",
                            prefecture: prefecture,
                            address: "東京都渋谷区"
                        )
                    end

                    let!(:other_image) do
                        create_hotel_image(
                            other_hotel,
                            caption: "別の宿の外観",
                            sort_order: 1,
                            is_primary: true
                        )
                    end

                    it "他の宿に登録されている画像は更新できない" do
                      patch "/api/v1/admin/hotels/#{hotel.id}",
                          params: {
                              hotel: {
                                  existing_hotel_images: {
                                      "0" => {
                                          id: other_image.id,
                                          caption: "不正な変更"
                                      }
                                  }
                              }
                          },
                          as: :json

                      expect(response).to have_http_status(:bad_request)

                      expect(other_image.reload.caption).to eq(
                          "別の宿の外観"
                      )
                      expect(other_image.is_primary).to be true
                      expect(hotel.reload.hotel_images.count).to eq(2)
                  end

                  it "他の宿に登録されている画像は削除できない" do
                      expect do
                          patch "/api/v1/admin/hotels/#{hotel.id}",
                              params: {
                                  hotel: {
                                      deleted_hotel_image_ids: [
                                          other_image.id
                                      ]
                                  }
                              },
                              as: :json
                      end.not_to change(HotelImage, :count)

                      expect(response).to have_http_status(:bad_request)

                      expect(other_image.reload.image).to be_attached
                      expect(hotel.reload.hotel_images.count).to eq(2)
                  end
                end

                context "宿が公開されている場合" do
                    before do
                        golden_retriever
                        hotel.update!(published: true)
                    end

                    it "公開状態を保持したまま宿情報を更新できる" do
                        patch "/api/v1/admin/hotels/#{hotel.id}",
                            params: {
                                hotel: {
                                    name: "更新後のホテル"
                                }
                            },
                            as: :json

                        expect(response).to have_http_status(:ok)

                        hotel.reload

                        expect(hotel.name).to eq("更新後のホテル")
                        expect(hotel.published).to be true

                        expect(hotel.hotel_images.count).to eq(2)
                    end

                    it "公開済みの宿を非公開に変更できる" do
                        patch "/api/v1/admin/hotels/#{hotel.id}",
                            params: {
                                hotel: {
                                    published: false
                                }
                            },
                            as: :json

                        expect(response).to have_http_status(:ok)

                        expect(hotel.reload.published).to be false
                        expect(hotel.hotel_images.count).to eq(2)
                    end

                    it "公開済みの宿の画像をすべて削除すると更新を取り消す" do
                      original_name = hotel.name
                      primary_blob = primary_image.image.blob
                      secondary_blob = secondary_image.image.blob

                      expect do
                          patch "/api/v1/admin/hotels/#{hotel.id}",
                              params: {
                                  hotel: {
                                      name: "変更後のホテル",
                                      deleted_hotel_image_ids: [
                                          primary_image.id,
                                          secondary_image.id
                                      ]
                                  }
                              },
                              as: :json
                      end.not_to change(HotelImage, :count)

                      expect(response).to have_http_status(
                          :unprocessable_content
                      )

                      hotel.reload

                      expect(hotel.name).to eq(original_name)
                      expect(hotel.published).to be true
                      expect(hotel.hotel_images.count).to eq(2)

                      expect(primary_image.reload.image.blob.id).to eq(
                          primary_blob.id
                      )
                      expect(secondary_image.reload.image.blob.id).to eq(
                          secondary_blob.id
                      )

                      expect(
                          primary_blob.service.exist?(primary_blob.key)
                      ).to be true

                      expect(
                          secondary_blob.service.exist?(secondary_blob.key)
                      ).to be true
                  end

                  it "犬の受け入れ条件を満たさない場合は更新を取り消す" do
                      original_name = hotel.name
                      original_blob_id = primary_image.image.blob.id

                      image = fixture_file_upload(
                          "valid.jpg",
                          "image/jpeg"
                      )

                      expect do
                          patch "/api/v1/admin/hotels/#{hotel.id}",
                              params: {
                                  hotel: {
                                      name: "変更後のホテル",
                                      accepts_small_dogs: false,
                                      accepts_medium_dogs: false,
                                      accepts_large_dogs: false,
                                      accepts_giant_dogs: false,
                                      hotel_dog_acceptances: "",
                                      hotel_images: {
                                          "0" => {
                                              image: image,
                                              caption: "追加予定の画像",
                                              sort_order: 3,
                                              is_primary: false
                                          }
                                      }
                                  }
                              }
                      end.not_to change(ActiveStorage::Blob, :count)

                      expect(response).to have_http_status(
                          :unprocessable_content
                      )

                      hotel.reload

                      expect(hotel.name).to eq(original_name)
                      expect(hotel.published).to be true
                      expect(hotel.accepts_large_dogs).to be true
                      expect(hotel.hotel_images.count).to eq(2)

                      expect(primary_image.reload.image.blob.id).to eq(
                          original_blob_id
                      )

                      expect(
                          hotel.hotel_images.exists?(
                              caption: "追加予定の画像"
                          )
                      ).to be false
                  end

                  it "更新失敗時に新しくアップロードした画像ファイルを削除する" do
                    uploaded_keys = []
                    service = ActiveStorage::Blob.service

                    allow(service).to receive(:upload).and_wrap_original do |method, key, *args, **kwargs|
                        uploaded_keys << key
                        method.call(key, *args, **kwargs)
                    end

                    image = fixture_file_upload(
                        "valid.jpg",
                        "image/jpeg"
                    )

                    expect do
                        patch "/api/v1/admin/hotels/#{hotel.id}",
                            params: {
                                hotel: {
                                    accepts_small_dogs: false,
                                    accepts_medium_dogs: false,
                                    accepts_large_dogs: false,
                                    accepts_giant_dogs: false,
                                    hotel_dog_acceptances: "",
                                    hotel_images: {
                                        "0" => {
                                            image: image,
                                            caption: "追加予定の画像",
                                            sort_order: 3,
                                            is_primary: false
                                        }
                                    }
                                }
                            }
                    end.not_to change(ActiveStorage::Blob, :count)

                    expect(response).to have_http_status(
                        :unprocessable_content
                    )

                    expect(uploaded_keys.size).to eq(1)

                    uploaded_keys.each do |key|
                        expect(service.exist?(key)).to be false
                    end

                    expect(hotel.reload.hotel_images.count).to eq(2)
                    expect(hotel.published).to be true
                end
              end
            end
          end

          context "ログインしていない場合" do
            it "宿を更新できない" do
                original_name = hotel.name

                patch "/api/v1/admin/hotels/#{hotel.id}",
                    params: {
                        hotel: {
                            name: "不正な変更"
                        }
                    },
                    as: :json

                expect(response).to have_http_status(:unauthorized)
                expect(hotel.reload.name).to eq(original_name)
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
            end

            it "宿を更新できない" do
                original_name = hotel.name

                patch "/api/v1/admin/hotels/#{hotel.id}",
                    params: {
                        hotel: {
                            name: "不正な変更"
                        }
                    },
                    as: :json

                expect(response).to have_http_status(:forbidden)
                expect(hotel.reload.name).to eq(original_name)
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
            end

            it "宿を更新できない" do
                original_name = hotel.name

                patch "/api/v1/admin/hotels/#{hotel.id}",
                    params: {
                        hotel: {
                            name: "不正な変更"
                        }
                    },
                    as: :json

                expect(response).to have_http_status(:forbidden)
                expect(hotel.reload.name).to eq(original_name)
            end
        end
  end

    describe "DELETE /api/v1/admin/hotels/:id" do
      include ActiveJob::TestHelper

      let!(:hotel) do
          Hotel.create!(
              name: "森のホテル",
              prefecture: prefecture,
              address: "東京都新宿区",
              accepts_large_dogs: true
          )
      end

      context "管理者としてログインしている場合" do
          before do
              post "/api/v1/login",
                  params: {
                      email: admin.email,
                      password: password
                  },
                  as: :json
          end

          it "削除した宿の画像ファイルが削除される" do
              hotel_image = hotel.hotel_images.build(
                  caption: "宿の外観",
                  sort_order: 1,
                  is_primary: true
              )

              File.open(
                  Rails.root.join("spec/fixtures/files/valid.jpg")
              ) do |file|
                  hotel_image.image.attach(
                      io: file,
                      filename: "valid.jpg",
                      content_type: "image/jpeg"
                  )
                  hotel_image.save!
              end

              attachment_id = hotel_image.image.attachment.id
              blob = hotel_image.image.blob
              blob_id = blob.id
              key = blob.key
              service = blob.service

              expect(service.exist?(key)).to be true

              perform_enqueued_jobs(only: ActiveStorage::PurgeJob) do
                  delete "/api/v1/admin/hotels/#{hotel.id}",
                      as: :json
              end

              expect(response).to have_http_status(:ok)

              expect(
                  ActiveStorage::Attachment.exists?(attachment_id)
              ).to be false

              expect(
                  ActiveStorage::Blob.exists?(blob_id)
              ).to be false

              expect(service.exist?(key)).to be false
          end

          it "他の宿や共通マスターデータに影響しない" do
              hotel.hotel_experiences.create!(
                  experience: dog_run,
                  description: "広いドッグランがあります"
              )

              hotel.hotel_dog_acceptances.create!(
                  dog_breed: golden_retriever,
                  accepted: true
              )

              other_hotel = Hotel.create!(
                  name: "別のホテル",
                  prefecture: prefecture,
                  address: "東京都渋谷区",
                  accepts_large_dogs: true
              )

              other_experience = other_hotel.hotel_experiences.create!(
                  experience: dog_run,
                  description: "ドッグランを利用できます"
              )

              other_acceptance = other_hotel.hotel_dog_acceptances.create!(
                  dog_breed: golden_retriever,
                  accepted: true
              )

              expect do
                  delete "/api/v1/admin/hotels/#{hotel.id}",
                      as: :json
              end.to change(Hotel, :count).by(-1)

              expect(response).to have_http_status(:ok)

              expect(Hotel.exists?(hotel.id)).to be false
              expect(Hotel.exists?(other_hotel.id)).to be true

              expect(
                  HotelExperience.exists?(other_experience.id)
              ).to be true

              expect(
                  HotelDogAcceptance.exists?(other_acceptance.id)
              ).to be true

              expect(Prefecture.exists?(prefecture.id)).to be true
              expect(Experience.exists?(dog_run.id)).to be true
              expect(DogBreed.exists?(golden_retriever.id)).to be true
              expect(User.exists?(admin.id)).to be true
          end

          it "削除に失敗した場合は変更を取り消す" do
              hotel_experience = hotel.hotel_experiences.create!(
                  experience: dog_run,
                  description: "広いドッグランがあります"
              )

              allow(Hotel).to receive(:find)
                  .with(hotel.id.to_s)
                  .and_return(hotel)

              allow(hotel).to receive(:destroy!) do
                  hotel.hotel_experiences.destroy_all
                  raise ActiveRecord::RecordNotDestroyed.new(
                      "削除に失敗しました",
                      hotel
                  )
              end

              expect do
                  delete "/api/v1/admin/hotels/#{hotel.id}",
                      as: :json
              end.not_to change(Hotel, :count)

              expect(response).to have_http_status(:unprocessable_content)

              expect(Hotel.exists?(hotel.id)).to be true

              expect(
                  HotelExperience.exists?(hotel_experience.id)
              ).to be true

              json = JSON.parse(response.body)

              expect(json["error"]).to eq("宿情報の削除に失敗しました")
          end

          it "存在しない宿は削除できない" do
              expect do
                  delete "/api/v1/admin/hotels/0",
                      as: :json
              end.not_to change(Hotel, :count)

              expect(response).to have_http_status(:not_found)

              json = JSON.parse(response.body)

              expect(json["error"]).to eq("宿が見つかりませんでした")
          end

          it "宿と関連データを削除できる" do
              hotel_experience = hotel.hotel_experiences.create!(
                  experience: dog_run,
                  description: "広いドッグランがあります"
              )

              hotel_dog_acceptance = hotel.hotel_dog_acceptances.create!(
                  dog_breed: golden_retriever,
                  accepted: true,
                  max_dogs: 2
              )

              hotel_faq = hotel.hotel_faqs.create!(
                  question: "犬用の食事はありますか？",
                  answer: "あります",
                  sort_order: 1
              )

              hotel_image = hotel.hotel_images.build(
                  caption: "宿の外観",
                  sort_order: 1,
                  is_primary: true
              )

              File.open(
                  Rails.root.join("spec/fixtures/files/valid.jpg")
              ) do |file|
                  hotel_image.image.attach(
                      io: file,
                      filename: "valid.jpg",
                      content_type: "image/jpeg"
                  )
                  hotel_image.save!
              end

              expect do
                  delete "/api/v1/admin/hotels/#{hotel.id}",
                      as: :json
              end.to change(Hotel, :count).by(-1)

              expect(response).to have_http_status(:ok)

              expect(Hotel.exists?(hotel.id)).to be false

              expect(
                  HotelExperience.exists?(hotel_experience.id)
              ).to be false

              expect(
                  HotelDogAcceptance.exists?(hotel_dog_acceptance.id)
              ).to be false

              expect(
                  HotelFaq.exists?(hotel_faq.id)
              ).to be false

              expect(
                  HotelImage.exists?(hotel_image.id)
              ).to be false

              json = JSON.parse(response.body)

              expect(json["message"]).to eq("宿情報を削除しました")
          end
      end

      context "ログインしていない場合" do
        it "宿を削除できない" do
            expect do
                delete "/api/v1/admin/hotels/#{hotel.id}",
                    as: :json
            end.not_to change(Hotel, :count)

            expect(response).to have_http_status(:unauthorized)

            expect(Hotel.exists?(hotel.id)).to be true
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
        end

        it "宿を削除できない" do
            expect do
                delete "/api/v1/admin/hotels/#{hotel.id}",
                    as: :json
            end.not_to change(Hotel, :count)

            expect(response).to have_http_status(:forbidden)

            expect(Hotel.exists?(hotel.id)).to be true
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
        end

        it "宿を削除できない" do
            expect do
                delete "/api/v1/admin/hotels/#{hotel.id}",
                    as: :json
            end.not_to change(Hotel, :count)

            expect(response).to have_http_status(:forbidden)

            expect(Hotel.exists?(hotel.id)).to be true
        end
    end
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
        valid_params[:hotel][:prefecture_id] = Prefecture.maximum(:id).to_i + 1
        expect {
          post "/api/v1/admin/hotels",
               params: valid_params
        }.not_to change(Hotel, :count)

        expect(response).to have_http_status(:unprocessable_content)
      end

      it "画像がない場合は公開状態で登録できない" do
       invalid_params = valid_params.deep_merge(
          hotel: {
            published: true
          }
        )

        expect {
          post "/api/v1/admin/hotels",
              params: invalid_params,
              as: :json
        }.not_to change(Hotel, :count)

        expect(response).to have_http_status(:unprocessable_content)

        json = JSON.parse(response.body)

        expect(json["errors"]).to include(
          {
            "field" => "hotel.published",
            "message" => "宿を公開するには最低1枚の画像を登録してください"
          }
        )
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
    context "体験カテゴリーを登録する場合" do
      before do
        post "/api/v1/login",
            params: {
              email: admin.email,
              password: password
            },
            as: :json

        expect(response).to have_http_status(:ok)
      end

      it "複数の体験カテゴリーと選択理由を登録できる" do
        valid_params[:hotel][:hotel_experiences] = {
          "0" => {
            experience_id: dog_run.id,
            description: "広いドッグランを併設しています"
          },
          "1" => {
            experience_id: walking.id,
            description: "宿の周辺に森林散策コースがあります"
          }
        }

        expect {
          post "/api/v1/admin/hotels",
              params: valid_params
        }.to change(Hotel, :count).by(1)
          .and change(HotelExperience, :count).by(2)

        expect(response).to have_http_status(:created)

        json = JSON.parse(response.body)
        hotel = Hotel.find(json["hotel"]["id"])

        expect(hotel.experiences).to contain_exactly(
          dog_run,
          walking
        )

        expect(
          hotel.hotel_experiences.find_by!(
            experience_id: dog_run.id
          ).description
        ).to eq("広いドッグランを併設しています")

        expect(
          hotel.hotel_experiences.find_by!(
            experience_id: walking.id
          ).description
        ).to eq("宿の周辺に森林散策コースがあります")
      end

      it "体験カテゴリーが未選択でも非公開で登録できる" do
        expect {
          post "/api/v1/admin/hotels",
              params: valid_params
        }.to change(Hotel, :count).by(1)
          .and change(HotelExperience, :count).by(0)

        expect(response).to have_http_status(:created)

        json = JSON.parse(response.body)
        hotel = Hotel.find(json["hotel"]["id"])

        expect(hotel.published).to be false
        expect(hotel.hotel_experiences).to be_empty
      end

      it "選択理由が空欄の場合は登録できない" do
        valid_params[:hotel][:hotel_experiences] = {
          "0" => {
            experience_id: dog_run.id,
            description: ""
          }
        }

        expect {
          post "/api/v1/admin/hotels",
              params: valid_params
        }.to change(Hotel, :count).by(0)
          .and change(HotelExperience, :count).by(0)

        expect(response).to have_http_status(:unprocessable_content)

        json = JSON.parse(response.body)

        expect(json["errors"]).to include(
          a_hash_including(
            "field" => "hotel.hotel_experiences.0.description"
          )
        )
      end

      it "存在しない体験カテゴリーIDでは登録できない" do
        valid_params[:hotel][:hotel_experiences] = {
          "0" => {
          experience_id: Experience.maximum(:id).to_i + 1,
          description: "体験カテゴリーの選択理由"
          }
        }

        expect {
          post "/api/v1/admin/hotels",
              params: valid_params
        }.to change(Hotel, :count).by(0)
          .and change(HotelExperience, :count).by(0)

        expect(response).to have_http_status(:unprocessable_content)

        json = JSON.parse(response.body)

        expect(json["errors"]).to include(
          a_hash_including(
            "field" => "hotel.hotel_experiences.0.experience"
          )
        )
      end

      it "同じ体験カテゴリーを重複して登録できない" do
        valid_params[:hotel][:hotel_experiences] = {
          "0" => {
            experience_id: dog_run.id,
            description: "広いドッグランがあります"
          },
          "1" => {
            experience_id: dog_run.id,
            description: "アジリティ設備があります"
          }
        }

        expect {
          post "/api/v1/admin/hotels",
              params: valid_params
        }.to change(Hotel, :count).by(0)
          .and change(HotelExperience, :count).by(0)

        expect(response).to have_http_status(:unprocessable_content)

        json = JSON.parse(response.body)

        expect(json["errors"]).to include(
          a_hash_including(
            "field" => "hotel.hotel_experiences.1.experience_id"
          )
        )
      end

      it "不正な送信形式では登録できない" do
        valid_params[:hotel][:hotel_experiences] = [
          {
            experience_id: dog_run.id,
            description: "広いドッグランがあります"
          }
        ]

        expect {
          post "/api/v1/admin/hotels",
              params: valid_params,
              as: :json
        }.to change(Hotel, :count).by(0)
          .and change(HotelExperience, :count).by(0)

        expect(response).to have_http_status(:bad_request)
      end

      it "不正なインデックスでは登録できない" do
        valid_params[:hotel][:hotel_experiences] = {
          "invalid" => {
            experience_id: dog_run.id,
            description: "広いドッグランがあります"
          }
        }

        expect {
          post "/api/v1/admin/hotels",
              params: valid_params
        }.to change(Hotel, :count).by(0)
          .and change(HotelExperience, :count).by(0)

        expect(response).to have_http_status(:bad_request)
      end

      it "2件目の登録に失敗した場合はすべてロールバックされる" do
        valid_params[:hotel][:hotel_experiences] = {
          "0" => {
            experience_id: dog_run.id,
            description: "広いドッグランがあります"
          },
          "1" => {
            experience_id: walking.id,
            description: ""
          }
        }

        expect {
          post "/api/v1/admin/hotels",
              params: valid_params
        }.to change(Hotel, :count).by(0)
          .and change(HotelExperience, :count).by(0)

        expect(response).to have_http_status(:unprocessable_content)

        json = JSON.parse(response.body)

        expect(json["errors"]).to include(
          a_hash_including(
            "field" => "hotel.hotel_experiences.1.description"
          )
        )
      end
    end
    context "犬種別受け入れ条件を登録する場合" do
      before do
        post "/api/v1/login",
            params: {
              email: admin.email,
              password: password
            },
            as: :json

        expect(response).to have_http_status(:ok)
      end

      it "複数犬種の受け入れ条件を登録できる" do
        valid_params[:hotel][:hotel_dog_acceptances] = {
          "0" => {
            dog_breed_id: golden_retriever.id,
            accepted: true,
            max_dogs: 2,
            weight_limit: "35kgまで",
            notes: "事前連絡が必要です"
          },
          "1" => {
            dog_breed_id: shiba.id,
            accepted: true
          }
        }

        expect {
          post "/api/v1/admin/hotels",
              params: valid_params
        }.to change(Hotel, :count).by(1)
          .and change(HotelDogAcceptance, :count).by(2)

        expect(response).to have_http_status(:created)

        json = JSON.parse(response.body)
        hotel = Hotel.find(json["hotel"]["id"])

        golden_acceptance = hotel.hotel_dog_acceptances.find_by!(
          dog_breed_id: golden_retriever.id
        )

        expect(golden_acceptance.accepted).to be true
        expect(golden_acceptance.max_dogs).to eq(2)
        expect(golden_acceptance.weight_limit).to eq("35kgまで")
        expect(golden_acceptance.notes).to eq("事前連絡が必要です")

        shiba_acceptance = hotel.hotel_dog_acceptances.find_by!(
          dog_breed_id: shiba.id
        )

        expect(shiba_acceptance.accepted).to be true
        expect(shiba_acceptance.max_dogs).to be_nil
        expect(shiba_acceptance.weight_limit).to be_nil
        expect(shiba_acceptance.notes).to be_nil
      end

      it "大型犬受け入れ可でもゴールデンレトリバーを受け入れ不可として登録できる" do
        valid_params[:hotel][:accepts_large_dogs] = true

        valid_params[:hotel][:hotel_dog_acceptances] = {
          "0" => {
            dog_breed_id: golden_retriever.id,
            accepted: false
          }
        }

        expect {
          post "/api/v1/admin/hotels",
              params: valid_params
        }.to change(Hotel, :count).by(1)
          .and change(HotelDogAcceptance, :count).by(1)

        expect(response).to have_http_status(:created)

        json = JSON.parse(response.body)
        hotel = Hotel.find(json["hotel"]["id"])

        expect(hotel.accepts_large_dogs).to be true

        acceptance = hotel.hotel_dog_acceptances.find_by!(
          dog_breed_id: golden_retriever.id
        )

        expect(acceptance.accepted).to be false
      end

      it "犬種別受け入れ条件が未設定でも宿を登録できる" do
        expect {
          post "/api/v1/admin/hotels",
              params: valid_params
        }.to change(Hotel, :count).by(1)
          .and change(HotelDogAcceptance, :count).by(0)

        expect(response).to have_http_status(:created)

        json = JSON.parse(response.body)
        hotel = Hotel.find(json["hotel"]["id"])

        expect(hotel.hotel_dog_acceptances).to be_empty
      end

      it "受け入れ可否が未入力の場合は登録できない" do
        valid_params[:hotel][:hotel_dog_acceptances] = {
          "0" => {
            dog_breed_id: golden_retriever.id
          }
        }

        expect {
          post "/api/v1/admin/hotels",
              params: valid_params
        }.to change(Hotel, :count).by(0)
          .and change(HotelDogAcceptance, :count).by(0)

        expect(response).to have_http_status(:unprocessable_content)

        json = JSON.parse(response.body)

        expect(json["errors"]).to include(
          a_hash_including(
            "field" => "hotel.hotel_dog_acceptances.0.accepted"
          )
        )
      end

      it "存在しない犬種IDでは登録できない" do
        valid_params[:hotel][:hotel_dog_acceptances] = {
          "0" => {
            dog_breed_id: DogBreed.maximum(:id).to_i + 1,
            accepted: true
          }
        }

        expect {
          post "/api/v1/admin/hotels",
              params: valid_params
        }.to change(Hotel, :count).by(0)
          .and change(HotelDogAcceptance, :count).by(0)

        expect(response).to have_http_status(:unprocessable_content)

        json = JSON.parse(response.body)

        expect(json["errors"]).to include(
          a_hash_including(
            "field" => "hotel.hotel_dog_acceptances.0.dog_breed"
          )
        )
      end

      it "同じ犬種を重複して登録できない" do
        valid_params[:hotel][:hotel_dog_acceptances] = {
          "0" => {
            dog_breed_id: golden_retriever.id,
            accepted: true
          },
          "1" => {
            dog_breed_id: golden_retriever.id,
            accepted: false
          }
        }

        expect {
          post "/api/v1/admin/hotels",
              params: valid_params
        }.to change(Hotel, :count).by(0)
          .and change(HotelDogAcceptance, :count).by(0)

        expect(response).to have_http_status(:unprocessable_content)

        json = JSON.parse(response.body)

        expect(json["errors"]).to include(
          a_hash_including(
            "field" => "hotel.hotel_dog_acceptances.1.dog_breed_id"
          )
        )
      end

      [ 0, -1, 1.5 ].each do |invalid_max_dogs|
        it "最大頭数が#{invalid_max_dogs}の場合は登録できない" do
          valid_params[:hotel][:hotel_dog_acceptances] = {
            "0" => {
              dog_breed_id: golden_retriever.id,
              accepted: true,
              max_dogs: invalid_max_dogs
            }
          }

          expect {
            post "/api/v1/admin/hotels",
                params: valid_params
          }.to change(Hotel, :count).by(0)
            .and change(HotelDogAcceptance, :count).by(0)

          expect(response).to have_http_status(:unprocessable_content)

          json = JSON.parse(response.body)

          expect(json["errors"]).to include(
            a_hash_including(
              "field" => "hotel.hotel_dog_acceptances.0.max_dogs"
            )
          )
        end
      end

      it "不正な送信形式では登録できない" do
        valid_params[:hotel][:hotel_dog_acceptances] = [
          {
            dog_breed_id: golden_retriever.id,
            accepted: true
          }
        ]

        expect {
          post "/api/v1/admin/hotels",
              params: valid_params,
              as: :json
        }.to change(Hotel, :count).by(0)
          .and change(HotelDogAcceptance, :count).by(0)

        expect(response).to have_http_status(:bad_request)
      end

      it "不正なインデックスでは登録できない" do
        valid_params[:hotel][:hotel_dog_acceptances] = {
          "invalid" => {
            dog_breed_id: golden_retriever.id,
            accepted: true
          }
        }

        expect {
          post "/api/v1/admin/hotels",
              params: valid_params
        }.to change(Hotel, :count).by(0)
          .and change(HotelDogAcceptance, :count).by(0)

        expect(response).to have_http_status(:bad_request)
      end

      it "犬種別受け入れ条件の登録に失敗した場合はすべてロールバックされる" do
        valid_params[:hotel][:hotel_experiences] = {
          "0" => {
            experience_id: dog_run.id,
            description: "広いドッグランがあります"
          }
        }

        valid_params[:hotel][:hotel_dog_acceptances] = {
          "0" => {
            dog_breed_id: golden_retriever.id,
            accepted: true,
            max_dogs: 2
          },
          "1" => {
            dog_breed_id: shiba.id,
            accepted: true,
            max_dogs: 0
          }
        }

        expect {
          post "/api/v1/admin/hotels",
              params: valid_params
        }.to change(Hotel, :count).by(0)
          .and change(HotelExperience, :count).by(0)
          .and change(HotelDogAcceptance, :count).by(0)

        expect(response).to have_http_status(:unprocessable_content)

        json = JSON.parse(response.body)

        expect(json["errors"]).to include(
          a_hash_including(
            "field" => "hotel.hotel_dog_acceptances.1.max_dogs"
          )
        )
      end
      [ "invalid", "abc", "1", "0" ].each do |invalid_accepted|
        it "受け入れ可否が#{invalid_accepted}の場合は登録できない" do
          valid_params[:hotel][:hotel_dog_acceptances] = {
            "0" => {
              dog_breed_id: golden_retriever.id,
              accepted: invalid_accepted
            }
          }

          expect {
            post "/api/v1/admin/hotels",
                params: valid_params
          }.to change(Hotel, :count).by(0)
            .and change(HotelDogAcceptance, :count).by(0)

          expect(response).to have_http_status(:unprocessable_content)

          json = JSON.parse(response.body)

          expect(json["errors"]).to include(
            a_hash_including(
              "field" => "hotel.hotel_dog_acceptances.0.accepted",
              "message" => "受け入れ可否はtrueまたはfalseで指定してください"
            )
          )
        end
      end
      {
        max_dogs: 2,
        weight_limit: "30kgまで",
        notes: "事前連絡が必要です"
      }.each do |attribute, value|
        it "受け入れ不可の場合は#{attribute}を登録できない" do
          valid_params[:hotel][:hotel_dog_acceptances] = {
            "0" => {
              dog_breed_id: golden_retriever.id,
              accepted: false,
              attribute => value
            }
          }

          expect {
            post "/api/v1/admin/hotels",
                params: valid_params
          }.to change(Hotel, :count).by(0)
            .and change(HotelDogAcceptance, :count).by(0)

          expect(response).to have_http_status(:unprocessable_content)

          json = JSON.parse(response.body)

          expect(json["errors"]).to include(
            a_hash_including(
              "field" => "hotel.hotel_dog_acceptances.0.#{attribute}",
              "message" => "受け入れ不可の場合は入力できません"
            )
          )
        end
      end
    end
    context "宿画像を登録する場合" do
      before do
        post "/api/v1/login",
            params: {
              email: admin.email,
              password: password
            },
            as: :json

        expect(response).to have_http_status(:ok)
      end

      def upload_image(filename, content_type)
        Rack::Test::UploadedFile.new(
          Rails.root.join("spec/fixtures/files", filename),
          content_type
        )
      end

      it "正常なJPEG画像を登録できる" do
        params = valid_params.deep_merge(
          hotel: {
            hotel_images: {
              "0" => {
                image: upload_image("valid.jpg", "image/jpeg"),
                caption: "宿の外観",
                sort_order: 1,
                is_primary: "true"
              }
            }
          }
        )

        expect {
          post "/api/v1/admin/hotels", params: params
        }.to change(Hotel, :count).by(1)
          .and change(HotelImage, :count).by(1)
          .and change(ActiveStorage::Blob, :count).by(1)
          .and change(ActiveStorage::Attachment, :count).by(1)

        expect(response).to have_http_status(:created)

        json = JSON.parse(response.body)
        hotel = Hotel.find(json["hotel"]["id"])
        hotel_image = hotel.hotel_images.first

        expect(hotel_image.caption).to eq("宿の外観")
        expect(hotel_image.sort_order).to eq(1)
        expect(hotel_image.is_primary).to be true
        expect(hotel_image.image).to be_attached
        expect(hotel_image.image.content_type).to eq("image/jpeg")
        expect(hotel_image.image.byte_size).to eq(7614)
        expect(hotel.published).to be false
        blob = hotel_image.image.blob

        expect(blob.service.exist?(blob.key)).to be true

        expect(hotel_image.image.download).to eq(
          File.binread(
            Rails.root.join("spec/fixtures/files/valid.jpg")
          )
        )
      end

      [
        [ "valid.png", "image/png" ],
        [ "valid.webp", "image/webp" ]
      ].each do |filename, content_type|
        it "#{content_type}形式の画像を登録できる" do
          params = valid_params.deep_merge(
            hotel: {
              hotel_images: {
                "0" => {
                  image: upload_image(filename, content_type)
                }
              }
            }
          )

          expect {
            post "/api/v1/admin/hotels", params: params
          }.to change(Hotel, :count).by(1)
            .and change(HotelImage, :count).by(1)

          expect(response).to have_http_status(:created)

          json = JSON.parse(response.body)
          hotel = Hotel.find(json["hotel"]["id"])
          hotel_image = hotel.hotel_images.first

          expect(hotel_image.image).to be_attached
          expect(hotel_image.image.content_type).to eq(content_type)
        end
      end

      it "複数の画像を登録できる" do
        params = valid_params.deep_merge(
          hotel: {
            hotel_images: {
              "0" => {
                image: upload_image("valid.jpg", "image/jpeg"),
                caption: "宿の外観",
                sort_order: 1,
                is_primary: "true"
              },
              "1" => {
                image: upload_image("valid.png", "image/png"),
                caption: "客室",
                sort_order: 2,
                is_primary: "false"
              },
              "2" => {
                image: upload_image("valid.webp", "image/webp"),
                caption: "ドッグラン",
                sort_order: 3,
                is_primary: "false"
              }
            }
          }
        )

        expect {
          post "/api/v1/admin/hotels", params: params
        }.to change(Hotel, :count).by(1)
          .and change(HotelImage, :count).by(3)

        expect(response).to have_http_status(:created)

        json = JSON.parse(response.body)
        hotel = Hotel.find(json["hotel"]["id"])

        expect(hotel.hotel_images.count).to eq(3)

        expect(
          hotel.hotel_images.order(:sort_order).pluck(
            :caption,
            :sort_order,
            :is_primary
          )
        ).to eq(
          [
            [ "宿の外観", 1, true ],
            [ "客室", 2, false ],
            [ "ドッグラン", 3, false ]
          ]
        )

        expect(
          hotel.hotel_images.all? { |hotel_image|
            hotel_image.image.attached?
          }
        ).to be true
      end

      it "メイン画像を指定しなくても登録できる" do
        params = valid_params.deep_merge(
          hotel: {
            hotel_images: {
              "0" => {
                image: upload_image("valid.jpg", "image/jpeg")
              }
            }
          }
        )

        expect {
          post "/api/v1/admin/hotels", params: params
        }.to change(Hotel, :count).by(1)
          .and change(HotelImage, :count).by(1)

        expect(response).to have_http_status(:created)

        json = JSON.parse(response.body)
        hotel = Hotel.find(json["hotel"]["id"])
        hotel_image = hotel.hotel_images.first

        expect(hotel_image.is_primary).to be false
        expect(hotel_image.sort_order).to eq(1)
        expect(hotel_image.caption).to be_nil
        expect(hotel_image.experience_id).to be_nil
      end

      it "画像がある場合は公開状態で登録できる" do
        golden_retriever
        params = valid_params.deep_merge(
          hotel: {
            published: "true",
            hotel_images: {
              "0" => {
                image: upload_image("valid.jpg", "image/jpeg")
              }
            }
          }
        )

        expect {
          post "/api/v1/admin/hotels", params: params
        }.to change(Hotel, :count).by(1)
          .and change(HotelImage, :count).by(1)

        expect(response).to have_http_status(:created)

        json = JSON.parse(response.body)
        hotel = Hotel.find(json["hotel"]["id"])

        expect(json["hotel"]["published"]).to be true
        expect(hotel.published).to be true
        expect(hotel.hotel_images.count).to eq(1)
        expect(hotel.hotel_images.first.image).to be_attached
      end

      it "画像を最大枚数まで登録できる" do
        images = {}

        HotelImage::MAX_IMAGES.times do |index|
          images[index.to_s] = {
            image: upload_image("valid.jpg", "image/jpeg"),
            sort_order: index + 1
          }
        end

        params = valid_params.deep_merge(
          hotel: {
            hotel_images: images
          }
        )

        expect {
          post "/api/v1/admin/hotels", params: params
        }.to change(Hotel, :count).by(1)
          .and change(HotelImage, :count).by(HotelImage::MAX_IMAGES)
          .and change(ActiveStorage::Blob, :count).by(HotelImage::MAX_IMAGES)
          .and change(ActiveStorage::Attachment, :count).by(HotelImage::MAX_IMAGES)

        expect(response).to have_http_status(:created)

        json = JSON.parse(response.body)
        hotel = Hotel.find(json["hotel"]["id"])

        expect(hotel.hotel_images.count).to eq(HotelImage::MAX_IMAGES)

        expect(
          hotel.hotel_images.order(:sort_order).pluck(:sort_order)
        ).to eq((1..HotelImage::MAX_IMAGES).to_a)
      end

      it "最大枚数を超える画像は登録できない" do
        images = {}

        (HotelImage::MAX_IMAGES + 1).times do |index|
          images[index.to_s] = {
            image: upload_image("valid.jpg", "image/jpeg"),
            sort_order: index + 1
          }
        end

        params = valid_params.deep_merge(
          hotel: {
            hotel_images: images
          }
        )

        expect {
          post "/api/v1/admin/hotels", params: params
        }.to change(Hotel, :count).by(0)
          .and change(HotelImage, :count).by(0)
          .and change(ActiveStorage::Blob, :count).by(0)
          .and change(ActiveStorage::Attachment, :count).by(0)

        expect(response).to have_http_status(:unprocessable_content)

        json = JSON.parse(response.body)

        expect(json["errors"]).to include(
          {
             "field" => "hotel.hotel_images.#{HotelImage::MAX_IMAGES}.base",
             "message" => "画像は1宿につき最大#{HotelImage::MAX_IMAGES}枚まで登録できます"
          }
        )
      end

      it "5MBを超える画像は登録できない" do
        Tempfile.create([ "oversized", ".jpg" ]) do |file|
          file.binmode
          file.truncate(HotelImage::MAX_FILE_SIZE + 1)
          file.flush
          file.rewind

          uploaded_image = Rack::Test::UploadedFile.new(
            file.path,
            "image/jpeg"
          )

          params = valid_params.deep_merge(
            hotel: {
              hotel_images: {
                "0" => {
                  image: uploaded_image
                }
              }
            }
          )

          expect {
            post "/api/v1/admin/hotels", params: params
          }.to change(Hotel, :count).by(0)
            .and change(HotelImage, :count).by(0)
            .and change(ActiveStorage::Blob, :count).by(0)
            .and change(ActiveStorage::Attachment, :count).by(0)

          expect(response).to have_http_status(:unprocessable_content)

          json = JSON.parse(response.body)

          expect(json["errors"]).to include(
            {
              "field" => "hotel.hotel_images.0.image",
              "message" => "ファイル容量は5MB以下にしてください"
            }
          )
        end
      end

      it "非対応ファイル形式は登録できない" do
        params = valid_params.deep_merge(
          hotel: {
            hotel_images: {
              "0" => {
                image: upload_image("invalid.txt", "text/plain")
              }
            }
          }
        )

        expect {
          post "/api/v1/admin/hotels", params: params
        }.to change(Hotel, :count).by(0)
          .and change(HotelImage, :count).by(0)
          .and change(ActiveStorage::Blob, :count).by(0)
          .and change(ActiveStorage::Attachment, :count).by(0)

        expect(response).to have_http_status(:unprocessable_content)

        json = JSON.parse(response.body)

        expect(json["errors"]).to include(
          {
            "field" => "hotel.hotel_images.0.image",
            "message" => "JPEG・PNG・WebP形式で登録してください"
          }
        )
      end

      it "JPEGに偽装したファイルは登録できない" do
        params = valid_params.deep_merge(
          hotel: {
            hotel_images: {
              "0" => {
                image: upload_image("fake.jpg", "image/jpeg")
              }
            }
          }
        )

        expect {
          post "/api/v1/admin/hotels", params: params
        }.to change(Hotel, :count).by(0)
          .and change(HotelImage, :count).by(0)
          .and change(ActiveStorage::Blob, :count).by(0)
          .and change(ActiveStorage::Attachment, :count).by(0)

        expect(response).to have_http_status(:unprocessable_content)

        json = JSON.parse(response.body)

        expect(json["errors"]).to include(
          {
            "field" => "hotel.hotel_images.0.image",
            "message" => "JPEG・PNG・WebP形式で登録してください"
          }
        )
      end

      it "破損した画像は登録できない" do
        params = valid_params.deep_merge(
          hotel: {
            hotel_images: {
              "0" => {
                image: upload_image("corrupted.jpg", "image/jpeg")
              }
            }
          }
        )

        expect {
          post "/api/v1/admin/hotels", params: params
        }.to change(Hotel, :count).by(0)
          .and change(HotelImage, :count).by(0)
          .and change(ActiveStorage::Blob, :count).by(0)
          .and change(ActiveStorage::Attachment, :count).by(0)

        expect(response).to have_http_status(:unprocessable_content)

        json = JSON.parse(response.body)

        expect(json["errors"]).to include(
          {
            "field" => "hotel.hotel_images.0.image",
            "message" => "正常な画像ファイルを添付してください"
          }
        )
      end

      it "4000万画素を超える画像は登録できない" do
        params = valid_params.deep_merge(
          hotel: {
            hotel_images: {
              "0" => {
                image: upload_image(
                  "oversized_pixels.png",
                  "image/png"
                )
              }
            }
          }
        )

        expect {
          post "/api/v1/admin/hotels", params: params
        }.to change(Hotel, :count).by(0)
          .and change(HotelImage, :count).by(0)
          .and change(ActiveStorage::Blob, :count).by(0)
          .and change(ActiveStorage::Attachment, :count).by(0)

        expect(response).to have_http_status(:unprocessable_content)

        json = JSON.parse(response.body)

        expect(json["errors"]).to include(
          {
            "field" => "hotel.hotel_images.0.image",
            "message" => "画像は4000万画素以下にしてください"
          }
        )
      end

      it "画像ファイルが添付されていない場合は登録できない" do
        params = valid_params.deep_merge(
          hotel: {
            hotel_images: {
              "0" => {
                caption: "宿の外観",
                sort_order: 1,
                is_primary: "true"
              }
            }
          }
        )

        expect {
          post "/api/v1/admin/hotels", params: params
        }.to change(Hotel, :count).by(0)
          .and change(HotelImage, :count).by(0)
          .and change(ActiveStorage::Blob, :count).by(0)
          .and change(ActiveStorage::Attachment, :count).by(0)

        expect(response).to have_http_status(:unprocessable_content)

        json = JSON.parse(response.body)

        expect(json["errors"]).to include(
          {
            "field" => "hotel.hotel_images.0.image",
            "message" => "画像ファイルを添付してください"
          }
        )
      end

      it "メイン画像を複数指定できない" do
        params = valid_params.deep_merge(
          hotel: {
            hotel_images: {
              "0" => {
                image: upload_image("valid.jpg", "image/jpeg"),
                is_primary: "true"
              },
              "1" => {
                image: upload_image("valid.png", "image/png"),
                is_primary: "true"
              }
            }
          }
        )

        expect {
          post "/api/v1/admin/hotels", params: params
        }.to change(Hotel, :count).by(0)
          .and change(HotelImage, :count).by(0)
          .and change(ActiveStorage::Blob, :count).by(0)
          .and change(ActiveStorage::Attachment, :count).by(0)

        expect(response).to have_http_status(:unprocessable_content)

        json = JSON.parse(response.body)

        expect(json["errors"]).to include(
          {
            "field" => "hotel.hotel_images.1.hotel_id",
            "message" => "メイン画像はすでに登録されています"
          }
        )
      end

      [ "invalid", "abc", "1", "0" ].each do |invalid_value|
        it "メイン画像の指定値が#{invalid_value}の場合は登録できない" do
          params = valid_params.deep_merge(
            hotel: {
              hotel_images: {
                "0" => {
                  image: upload_image("valid.jpg", "image/jpeg"),
                  is_primary: invalid_value
                }
              }
            }
          )

          expect {
            post "/api/v1/admin/hotels", params: params
          }.to change(Hotel, :count).by(0)
            .and change(HotelImage, :count).by(0)
            .and change(ActiveStorage::Blob, :count).by(0)
            .and change(ActiveStorage::Attachment, :count).by(0)

          expect(response).to have_http_status(:unprocessable_content)

          json = JSON.parse(response.body)

          expect(json["errors"]).to include(
            {
              "field" => "hotel.hotel_images.0.is_primary",
              "message" => "メイン画像の指定はtrueまたはfalseで指定してください"
            }
          )
        end
      end

      [ 0, -1, 1.5 ].each do |invalid_sort_order|
        it "表示順が#{invalid_sort_order}の場合は登録できない" do
          params = valid_params.deep_merge(
            hotel: {
              hotel_images: {
                "0" => {
                  image: upload_image("valid.jpg", "image/jpeg"),
                  sort_order: invalid_sort_order
                }
              }
            }
          )

          expect {
            post "/api/v1/admin/hotels", params: params
          }.to change(Hotel, :count).by(0)
            .and change(HotelImage, :count).by(0)
            .and change(ActiveStorage::Blob, :count).by(0)
            .and change(ActiveStorage::Attachment, :count).by(0)

          expect(response).to have_http_status(:unprocessable_content)

          json = JSON.parse(response.body)

          expect(json["errors"]).to include(
            a_hash_including(
              "field" => "hotel.hotel_images.0.sort_order"
            )
          )
        end
      end

      it "同じ表示順を複数の画像に指定できる" do
        params = valid_params.deep_merge(
          hotel: {
            hotel_images: {
              "0" => {
                image: upload_image("valid.jpg", "image/jpeg"),
                sort_order: 1
              },
              "1" => {
                image: upload_image("valid.png", "image/png"),
                sort_order: 1
              }
            }
          }
        )

        expect {
          post "/api/v1/admin/hotels", params: params
        }.to change(Hotel, :count).by(1)
          .and change(HotelImage, :count).by(2)
          .and change(ActiveStorage::Blob, :count).by(2)
          .and change(ActiveStorage::Attachment, :count).by(2)

        expect(response).to have_http_status(:created)

        json = JSON.parse(response.body)
        hotel = Hotel.find(json["hotel"]["id"])

        expect(hotel.hotel_images.count).to eq(2)
        expect(hotel.hotel_images.pluck(:sort_order)).to eq([ 1, 1 ])
      end

      it "宿に登録された体験カテゴリーを画像に関連付けられる" do
        params = valid_params.deep_merge(
          hotel: {
            hotel_experiences: {
              "0" => {
                experience_id: dog_run.id,
                description: "広いドッグランがあります"
              }
            },
            hotel_images: {
              "0" => {
                image: upload_image("valid.jpg", "image/jpeg"),
                experience_id: dog_run.id,
                caption: "ドッグラン"
              }
            }
          }
        )

        expect {
          post "/api/v1/admin/hotels", params: params
        }.to change(Hotel, :count).by(1)
          .and change(HotelExperience, :count).by(1)
          .and change(HotelImage, :count).by(1)
          .and change(ActiveStorage::Blob, :count).by(1)
          .and change(ActiveStorage::Attachment, :count).by(1)

        expect(response).to have_http_status(:created)

        json = JSON.parse(response.body)
        hotel = Hotel.find(json["hotel"]["id"])
        hotel_image = hotel.hotel_images.first

        expect(hotel.experiences).to include(dog_run)
        expect(hotel_image.experience_id).to eq(dog_run.id)
        expect(hotel_image.experience).to eq(dog_run)
        expect(hotel_image.image).to be_attached
      end

      it "宿に登録されていない体験カテゴリーは画像に指定できない" do
        params = valid_params.deep_merge(
          hotel: {
            hotel_experiences: {
              "0" => {
                experience_id: dog_run.id,
                description: "広いドッグランがあります"
              }
            },
            hotel_images: {
              "0" => {
                image: upload_image("valid.jpg", "image/jpeg"),
                experience_id: walking.id
              }
            }
          }
        )

        expect {
          post "/api/v1/admin/hotels", params: params
        }.to change(Hotel, :count).by(0)
          .and change(HotelExperience, :count).by(0)
          .and change(HotelImage, :count).by(0)
          .and change(ActiveStorage::Blob, :count).by(0)
          .and change(ActiveStorage::Attachment, :count).by(0)

        expect(response).to have_http_status(:unprocessable_content)

        json = JSON.parse(response.body)

        expect(json["errors"]).to include(
          {
            "field" => "hotel.hotel_images.0.experience",
            "message" => "は宿に登録されているカテゴリーから選択してください"
          }
        )
      end

      it "存在しない体験カテゴリーは画像に指定できない" do
        nonexistent_id = Experience.maximum(:id).to_i + 1

        params = valid_params.deep_merge(
          hotel: {
            hotel_images: {
              "0" => {
                image: upload_image("valid.jpg", "image/jpeg"),
                experience_id: nonexistent_id
              }
            }
          }
        )

        expect {
          post "/api/v1/admin/hotels", params: params
        }.to change(Hotel, :count).by(0)
          .and change(HotelImage, :count).by(0)
          .and change(ActiveStorage::Blob, :count).by(0)
          .and change(ActiveStorage::Attachment, :count).by(0)

        expect(response).to have_http_status(:unprocessable_content)

        json = JSON.parse(response.body)

        expect(json["errors"]).to include(
          {
            "field" => "hotel.hotel_images.0.experience",
            "message" => "は宿に登録されているカテゴリーから選択してください"
          }
        )
      end

      it "複数画像に異なる体験カテゴリーを指定できる" do
        params = valid_params.deep_merge(
          hotel: {
            hotel_experiences: {
              "0" => {
                experience_id: dog_run.id,
                description: "広いドッグランがあります"
              },
              "1" => {
                experience_id: walking.id,
                description: "自然豊かな散歩コースがあります"
              }
            },
            hotel_images: {
              "0" => {
                image: upload_image("valid.jpg", "image/jpeg"),
                experience_id: dog_run.id,
                sort_order: 1
              },
              "1" => {
                image: upload_image("valid.png", "image/png"),
                experience_id: walking.id,
                sort_order: 2
              },
              "2" => {
                image: upload_image("valid.webp", "image/webp"),
                sort_order: 3
              }
            }
          }
        )

        expect {
          post "/api/v1/admin/hotels", params: params
        }.to change(Hotel, :count).by(1)
          .and change(HotelExperience, :count).by(2)
          .and change(HotelImage, :count).by(3)
          .and change(ActiveStorage::Blob, :count).by(3)
          .and change(ActiveStorage::Attachment, :count).by(3)

        expect(response).to have_http_status(:created)

        json = JSON.parse(response.body)
        hotel = Hotel.find(json["hotel"]["id"])

        expect(
          hotel.hotel_images.order(:sort_order).pluck(:experience_id)
        ).to eq(
          [
            dog_run.id,
            walking.id,
            nil
          ]
        )
      end

      [ "invalid", "abc", "1", "0" ].each do |invalid_value|
        it "公開状態が#{invalid_value}の場合は登録できない" do
          params = valid_params.deep_merge(
            hotel: {
              published: invalid_value,
              hotel_images: {
                "0" => {
                  image: upload_image("valid.jpg", "image/jpeg")
                }
              }
            }
          )

          expect {
            post "/api/v1/admin/hotels", params: params
          }.to change(Hotel, :count).by(0)
            .and change(HotelImage, :count).by(0)
            .and change(ActiveStorage::Blob, :count).by(0)
            .and change(ActiveStorage::Attachment, :count).by(0)

          expect(response).to have_http_status(:unprocessable_content)

          json = JSON.parse(response.body)

          expect(json["errors"]).to include(
            {
              "field" => "hotel.published",
              "message" => "公開状態はtrueまたはfalseで指定してください"
            }
          )
        end
      end

      it "画像付きの宿を非公開状態で登録できる" do
        params = valid_params.deep_merge(
          hotel: {
            published: "false",
            hotel_images: {
              "0" => {
                image: upload_image("valid.jpg", "image/jpeg")
              }
            }
          }
        )

        expect {
          post "/api/v1/admin/hotels", params: params
        }.to change(Hotel, :count).by(1)
          .and change(HotelImage, :count).by(1)
          .and change(ActiveStorage::Blob, :count).by(1)
          .and change(ActiveStorage::Attachment, :count).by(1)

        expect(response).to have_http_status(:created)

        json = JSON.parse(response.body)
        hotel = Hotel.find(json["hotel"]["id"])

        expect(json["hotel"]["published"]).to be false
        expect(hotel.published).to be false
        expect(hotel.hotel_images.first.image).to be_attached
      end

      it "画像データを配列形式で送信できない" do
        params = valid_params.deep_merge(
          hotel: {
            hotel_images: [
              {
                caption: "宿の外観"
              }
            ]
          }
        )

        expect {
          post "/api/v1/admin/hotels", params: params, as: :json
        }.to change(Hotel, :count).by(0)
          .and change(HotelImage, :count).by(0)
          .and change(ActiveStorage::Blob, :count).by(0)
          .and change(ActiveStorage::Attachment, :count).by(0)

        expect(response).to have_http_status(:bad_request)
      end

      it "画像データを文字列で送信できない" do
        params = valid_params.deep_merge(
          hotel: {
            hotel_images: "invalid"
          }
        )

        expect {
          post "/api/v1/admin/hotels", params: params, as: :json
        }.to change(Hotel, :count).by(0)
          .and change(HotelImage, :count).by(0)
          .and change(ActiveStorage::Blob, :count).by(0)
          .and change(ActiveStorage::Attachment, :count).by(0)

        expect(response).to have_http_status(:bad_request)
      end

      it "画像データに数字以外のインデックスを指定できない" do
        params = valid_params.deep_merge(
          hotel: {
            hotel_images: {
              "invalid" => {
                image: upload_image("valid.jpg", "image/jpeg")
              }
            }
          }
        )

        expect {
          post "/api/v1/admin/hotels", params: params
        }.to change(Hotel, :count).by(0)
          .and change(HotelImage, :count).by(0)
          .and change(ActiveStorage::Blob, :count).by(0)
          .and change(ActiveStorage::Attachment, :count).by(0)

        expect(response).to have_http_status(:bad_request)
      end

      it "画像データのインデックス内に文字列を指定できない" do
        params = valid_params.deep_merge(
          hotel: {
            hotel_images: {
              "0" => "invalid"
            }
          }
        )

        expect {
          post "/api/v1/admin/hotels", params: params, as: :json
        }.to change(Hotel, :count).by(0)
          .and change(HotelImage, :count).by(0)
          .and change(ActiveStorage::Blob, :count).by(0)
          .and change(ActiveStorage::Attachment, :count).by(0)

        expect(response).to have_http_status(:bad_request)
      end

      it "画像ファイルの代わりに文字列を指定できない" do
        params = valid_params.deep_merge(
          hotel: {
            hotel_images: {
              "0" => {
                image: "valid.jpg"
              }
            }
          }
        )

        expect {
          post "/api/v1/admin/hotels", params: params, as: :json
        }.to change(Hotel, :count).by(0)
          .and change(HotelImage, :count).by(0)
          .and change(ActiveStorage::Blob, :count).by(0)
          .and change(ActiveStorage::Attachment, :count).by(0)

        expect(response).to have_http_status(:unprocessable_content)

        json = JSON.parse(response.body)

        expect(json["errors"]).to include(
          {
            "field" => "hotel.hotel_images.0.image",
            "message" => "画像ファイルを添付してください"
          }
        )
      end

      let(:complete_hotel_params) do
        valid_params.deep_merge(
          hotel: {
            published: "true",
            hotel_experiences: {
              "0" => {
                experience_id: dog_run.id,
                description: "広いドッグランがあります"
              }
            },
            hotel_dog_acceptances: {
              "0" => {
                dog_breed_id: golden_retriever.id,
                accepted: "true",
                max_dogs: 2,
                weight_limit: "40kgまで",
                notes: "事前予約が必要です"
              }
            },
            hotel_faqs: {
              "0" => {
                question: "愛犬と一緒に食事できますか？",
                answer: "レストランで一緒に食事できます",
                sort_order: 1
              }
            },
            hotel_images: {
              "0" => {
                image: upload_image("valid.jpg", "image/jpeg"),
                experience_id: dog_run.id,
                caption: "ドッグラン",
                sort_order: 1,
                is_primary: "true"
              },
              "1" => {
                image: upload_image("valid.png", "image/png"),
                caption: "客室",
                sort_order: 2,
                is_primary: "false"
              }
            }
          }
        )
      end

      it "宿の全関連データを一括登録できる" do
        params = complete_hotel_params

        expect {
          post "/api/v1/admin/hotels", params: params
        }.to change(Hotel, :count).by(1)
          .and change(HotelExperience, :count).by(1)
          .and change(HotelDogAcceptance, :count).by(1)
          .and change(HotelFaq, :count).by(1)
          .and change(HotelImage, :count).by(2)
          .and change(ActiveStorage::Blob, :count).by(2)
          .and change(ActiveStorage::Attachment, :count).by(2)

        expect(response).to have_http_status(:created)

        json = JSON.parse(response.body)
        hotel = Hotel.find(json["hotel"]["id"])

        expect(hotel.published).to be true
        expect(hotel.experiences).to include(dog_run)

        acceptance = hotel.hotel_dog_acceptances.first

        expect(acceptance.dog_breed_id).to eq(golden_retriever.id)
        expect(acceptance.accepted).to be true
        expect(acceptance.max_dogs).to eq(2)
        expect(acceptance.weight_limit).to eq("40kgまで")
        expect(acceptance.notes).to eq("事前予約が必要です")

        faq = hotel.hotel_faqs.first

        expect(faq.question).to eq("愛犬と一緒に食事できますか？")
        expect(faq.answer).to eq("レストランで一緒に食事できます")

        expect(hotel.hotel_images.count).to eq(2)

        expect(
          hotel.hotel_images.order(:sort_order).pluck(:experience_id)
        ).to eq([ dog_run.id, nil ])

        expect(
          hotel.hotel_images.all? { |hotel_image|
            hotel_image.image.attached?
          }
        ).to be true
      end

      it "2枚目の画像が不正な場合は全関連データをロールバックする" do
        params = complete_hotel_params.deep_merge(
          hotel: {
            hotel_images: {
              "1" => {
                image: upload_image("fake.jpg", "image/jpeg")
              }
            }
          }
        )

        expect {
          post "/api/v1/admin/hotels", params: params
        }.to change(Hotel, :count).by(0)
          .and change(HotelExperience, :count).by(0)
          .and change(HotelDogAcceptance, :count).by(0)
          .and change(HotelFaq, :count).by(0)
          .and change(HotelImage, :count).by(0)
          .and change(ActiveStorage::Blob, :count).by(0)
          .and change(ActiveStorage::Attachment, :count).by(0)

        expect(response).to have_http_status(:unprocessable_content)

        json = JSON.parse(response.body)

        expect(json["errors"]).to include(
          {
            "field" => "hotel.hotel_images.1.image",
            "message" => "JPEG・PNG・WebP形式で登録してください"
          }
        )
        storage_root = ActiveStorage::Blob.service.root

        stored_files = Dir.glob(
          File.join(storage_root, "**", "*"),
          File::FNM_DOTMATCH
        ).select { |path| File.file?(path) }

        expect(stored_files).to be_empty
      end

      it "公開状態が不正な場合は全関連データをロールバックする" do
        params = complete_hotel_params.deep_merge(
          hotel: {
            published: "invalid"
          }
        )

        expect {
          post "/api/v1/admin/hotels", params: params
        }.to change(Hotel, :count).by(0)
          .and change(HotelExperience, :count).by(0)
          .and change(HotelDogAcceptance, :count).by(0)
          .and change(HotelFaq, :count).by(0)
          .and change(HotelImage, :count).by(0)
          .and change(ActiveStorage::Blob, :count).by(0)
          .and change(ActiveStorage::Attachment, :count).by(0)

        expect(response).to have_http_status(:unprocessable_content)

        json = JSON.parse(response.body)

        expect(json["errors"]).to include(
          {
            "field" => "hotel.published",
            "message" => "公開状態はtrueまたはfalseで指定してください"
          }
        )
        storage_root = ActiveStorage::Blob.service.root

        stored_files = Dir.glob(
          File.join(storage_root, "**", "*"),
          File::FNM_DOTMATCH
        ).select { |path| File.file?(path) }

        expect(stored_files).to be_empty
      end

      around do |example|
        service = ActiveStorage::Blob.service

        unless Rails.env.test? &&
              service.is_a?(ActiveStorage::Service::DiskService) &&
              service.name.to_s == "test"
          raise "テスト用ストレージ以外では実行できません"
        end

        original_root = service.root

        Dir.mktmpdir("onevel-storage-test-") do |directory|
          begin
            service.root = directory
            example.run
          ensure
            service.root = original_root
          end
        end
      end
      [
        2_147_483_648,
        "2147483648"
      ].each do |value|
        it "宿画像の表示順に#{value.inspect}を指定した場合は登録できない" do
          params = valid_params.deep_merge(
            hotel: {
              hotel_images: {
                "0" => {
                  image: upload_image("valid.jpg", "image/jpeg"),
                  sort_order: value
                }
              }
            }
          )

          expect {
            post "/api/v1/admin/hotels",
                params: params
          }.to change(Hotel, :count).by(0)
            .and change(HotelImage, :count).by(0)
            .and change(ActiveStorage::Blob, :count).by(0)
            .and change(ActiveStorage::Attachment, :count).by(0)

          expect(response).to have_http_status(:unprocessable_content)

          json = JSON.parse(response.body)

          expect(json["errors"]).to include(
            {
              "field" => "hotel.hotel_images.0.sort_order",
              "message" => "must be less than or equal to 2147483647"
            }
          )
        end
      end
      [ nil, "" ].each do |value|
        it "宿画像の体験カテゴリーIDに#{value.inspect}を指定しても登録できる" do
          params = valid_params.deep_merge(
            hotel: {
              hotel_images: {
                "0" => {
                  image: upload_image("valid.jpg", "image/jpeg"),
                  experience_id: value,
                  caption: "宿の外観"
                }
              }
            }
          )

          expect {
            post "/api/v1/admin/hotels",
                params: params
          }.to change(Hotel, :count).by(1)
            .and change(HotelImage, :count).by(1)
            .and change(ActiveStorage::Blob, :count).by(1)
            .and change(ActiveStorage::Attachment, :count).by(1)

          expect(response).to have_http_status(:created)

          json = JSON.parse(response.body)
          hotel = Hotel.find(json["hotel"]["id"])
          hotel_image = hotel.hotel_images.first

          expect(hotel_image.experience_id).to be_nil
          expect(hotel_image.image).to be_attached
          expect(hotel_image.caption).to eq("宿の外観")
        end
      end
      it "1枚目の画像のアップロードに失敗した場合は503を返し、登録データを残さない" do
          service = ActiveStorage::Blob.service

          allow(service).to receive(:upload)
              .and_raise(Errno::EIO)

          params = valid_params.deep_merge(
              hotel: {
                  hotel_images: {
                      "0" => {
                          image: upload_image(
                              "valid.jpg",
                              "image/jpeg"
                          )
                      }
                  }
              }
          )

          expect {
              post "/api/v1/admin/hotels", params: params
          }.not_to change {
              [
                  Hotel.count,
                  HotelImage.count,
                  ActiveStorage::Blob.count,
                  ActiveStorage::Attachment.count
              ]
          }

          expect(response).to have_http_status(:service_unavailable)

          json = JSON.parse(response.body)

          expect(json).to eq(
              {
                  "error" => "宿の登録に失敗しました",
                  "errors" => [
                      {
                          "field" => "hotel.hotel_images.0.image",
                          "message" => "画像の保存に失敗しました。時間をおいて再度お試しください"
                      }
                  ]
              }
          )

          expect(service).to have_received(:upload).once

          storage_root = service.root

          stored_files = Dir.glob(
              File.join(storage_root, "**", "*"),
              File::FNM_DOTMATCH
          ).select { |path| File.file?(path) }

          expect(stored_files).to be_empty
      end
      it "2枚目の画像のアップロードに失敗した場合は保存済みの画像も削除する" do
          service = ActiveStorage::Blob.service
          uploaded_keys = []

          allow(service).to receive(:upload)
              .and_wrap_original do |original, key, io, **options|
                  uploaded_keys << key

                  if uploaded_keys.size == 2
                      raise Errno::EIO
                  end

                  original.call(key, io, **options)
              end

          params = valid_params.deep_merge(
              hotel: {
                  hotel_images: {
                      "0" => {
                          image: upload_image(
                              "valid.jpg",
                              "image/jpeg"
                          )
                      },
                      "1" => {
                          image: upload_image(
                              "valid.png",
                              "image/png"
                          )
                      }
                  }
              }
          )

          expect {
              post "/api/v1/admin/hotels", params: params
          }.not_to change {
              [
                  Hotel.count,
                  HotelImage.count,
                  ActiveStorage::Blob.count,
                  ActiveStorage::Attachment.count
              ]
          }

          expect(response).to have_http_status(:service_unavailable)

          json = JSON.parse(response.body)

          expect(json).to eq(
              {
                  "error" => "宿の登録に失敗しました",
                  "errors" => [
                      {
                          "field" => "hotel.hotel_images.1.image",
                          "message" => "画像の保存に失敗しました。時間をおいて再度お試しください"
                      }
                  ]
              }
          )

          expect(service).to have_received(:upload).twice

          expect(uploaded_keys.size).to eq(2)

          uploaded_keys.each do |key|
              expect(service.exist?(key)).to be(false)

              expect(
                  ActiveStorage::Blob.exists?(key: key)
              ).to be(false)
          end

          storage_root = service.root

          stored_files = Dir.glob(
              File.join(storage_root, "**", "*"),
              File::FNM_DOTMATCH
          ).select { |path| File.file?(path) }

          expect(stored_files).to be_empty
      end
      it "画像ファイルの保存直後に例外が発生した場合も保存済みファイルを削除する" do
          service = ActiveStorage::Blob.service
          uploaded_key = nil
          file_saved = false

          allow(service).to receive(:upload)
              .and_wrap_original do |original, key, io, **options|
                  uploaded_key = key

                  original.call(key, io, **options)

                  file_saved = service.exist?(key)

                  raise Errno::EIO
              end

          params = valid_params.deep_merge(
              hotel: {
                  hotel_images: {
                      "0" => {
                          image: upload_image(
                              "valid.jpg",
                              "image/jpeg"
                          )
                      }
                  }
              }
          )

          expect {
              post "/api/v1/admin/hotels", params: params
          }.not_to change {
              [
                  Hotel.count,
                  HotelImage.count,
                  ActiveStorage::Blob.count,
                  ActiveStorage::Attachment.count
              ]
          }

          expect(response).to have_http_status(:service_unavailable)

          json = JSON.parse(response.body)

          expect(json).to eq(
              {
                  "error" => "宿の登録に失敗しました",
                  "errors" => [
                      {
                          "field" => "hotel.hotel_images.0.image",
                          "message" => "画像の保存に失敗しました。時間をおいて再度お試しください"
                      }
                  ]
              }
          )

          expect(service).to have_received(:upload).once

          expect(file_saved).to be(true)
          expect(uploaded_key).not_to be_nil

          expect(service.exist?(uploaded_key)).to be(false)

          expect(
              ActiveStorage::Blob.exists?(key: uploaded_key)
          ).to be(false)

          storage_root = service.root

          stored_files = Dir.glob(
              File.join(storage_root, "**", "*"),
              File::FNM_DOTMATCH
          ).select { |path| File.file?(path) }

          expect(stored_files).to be_empty
      end
      it "画像の削除処理にも失敗した場合はBlobを保持し503を返す" do
          service = ActiveStorage::Blob.service
          uploaded_key = nil

          allow(service).to receive(:upload)
              .and_wrap_original do |original, key, io, **options|
                  uploaded_key = key

                  original.call(key, io, **options)

                  raise Errno::EIO
              end

          allow(service).to receive(:delete)
              .and_raise(Errno::EIO)

          allow(Rails.logger).to receive(:error)
              .and_call_original

          params = valid_params.deep_merge(
              hotel: {
                  hotel_images: {
                      "0" => {
                          image: upload_image(
                              "valid.jpg",
                              "image/jpeg"
                          )
                      }
                  }
              }
          )

          expect {
              post "/api/v1/admin/hotels", params: params
          }.not_to change {
              [
                  Hotel.count,
                  HotelImage.count,
                  ActiveStorage::Attachment.count
              ]
          }

          expect(response).to have_http_status(:service_unavailable)

          json = JSON.parse(response.body)

          expect(json).to eq(
              {
                  "error" => "宿の登録に失敗しました",
                  "errors" => [
                      {
                          "field" => "hotel.hotel_images.0.image",
                          "message" => "画像の保存に失敗しました。時間をおいて再度お試しください"
                      }
                  ]
              }
          )

          expect(service).to have_received(:upload).once

          expect(uploaded_key).not_to be_nil

          expect(service).to have_received(:delete)
              .with(uploaded_key).once

          blob = ActiveStorage::Blob.find_by(key: uploaded_key)

          expect(blob).not_to be_nil
          expect(blob.attachments).to be_empty

          expect(service.exist?(uploaded_key)).to be(true)

          expect(Rails.logger).to have_received(:error).with(
              "[HotelImageCleanup] " \
              "blob_id=#{blob.id} " \
              "key=#{blob.key} " \
              "error=Errno::EIO"
          ).once
      end
      it "画像のアップロードに失敗しても既存の宿と画像には影響しない" do
          service = ActiveStorage::Blob.service

          # 既存の宿を登録
          existing_hotel = Hotel.create!(
              name: "登録済みホテル",
              prefecture: prefecture,
              address: "東京都新宿区",
              accepts_small_dogs: true
          )

          existing_image = existing_hotel.hotel_images.build

          existing_image.image.attach(
              io: File.open(
                  Rails.root.join("spec/fixtures/files/valid.jpg")
              ),
              filename: "valid.jpg",
              content_type: "image/jpeg"
          )

          existing_image.save!

          existing_blob = existing_image.image.blob
          existing_key = existing_blob.key
          existing_attachment = existing_image.image.attachment

          existing_file_data = service.download(existing_key)

          expect(service.exist?(existing_key)).to be(true)

          # 新規登録時のアップロードに障害を発生させる
          uploaded_keys = []

          allow(service).to receive(:upload)
              .and_wrap_original do |original, key, io, **options|
                  uploaded_keys << key

                  if uploaded_keys.size == 2
                      raise Errno::EIO
                  end

                  original.call(key, io, **options)
              end

          params = valid_params.deep_merge(
              hotel: {
                  hotel_images: {
                      "0" => {
                          image: upload_image(
                              "valid.jpg",
                              "image/jpeg"
                          )
                      },
                      "1" => {
                          image: upload_image(
                              "valid.png",
                              "image/png"
                          )
                      }
                  }
              }
          )

          expect {
              post "/api/v1/admin/hotels", params: params
          }.not_to change {
              [
                  Hotel.count,
                  HotelImage.count,
                  ActiveStorage::Blob.count,
                  ActiveStorage::Attachment.count
              ]
          }

          expect(response).to have_http_status(:service_unavailable)

          expect(service).to have_received(:upload).twice

          # 既存のDBレコードが保持されていることを確認
          expect(Hotel.exists?(existing_hotel.id)).to be(true)

          expect(HotelImage.exists?(existing_image.id)).to be(true)

          expect(
              ActiveStorage::Blob.exists?(existing_blob.id)
          ).to be(true)

          expect(
              ActiveStorage::Attachment.exists?(existing_attachment.id)
          ).to be(true)

          expect(existing_image.reload.image.blob.id)
              .to eq(existing_blob.id)

          # 既存の画像ファイルが保持されていることを確認
          expect(service.exist?(existing_key)).to be(true)

          expect(service.download(existing_key))
              .to eq(existing_file_data)

          # 今回の登録処理で作成した画像だけが削除されたことを確認
          expect(uploaded_keys.size).to eq(2)
          expect(uploaded_keys).not_to include(existing_key)

          uploaded_keys.each do |key|
              expect(service.exist?(key)).to be(false)

              expect(
                  ActiveStorage::Blob.exists?(key: key)
              ).to be(false)
          end
        end
        it "最大枚数を超える画像が送信された場合はアップロードを実行せず422を返す" do
            service = ActiveStorage::Blob.service

            allow(service).to receive(:upload)
                .and_call_original

            allow(ActiveStorage::Blob)
                .to receive(:create_after_unfurling!)
                .and_call_original

            images = {}

            (HotelImage::MAX_IMAGES + 1).times do |index|
                images[index.to_s] = {
                    image: upload_image(
                        "valid.jpg",
                        "image/jpeg"
                    )
                }
            end

            params = valid_params.deep_merge(
                hotel: {
                    hotel_images: images
                }
            )

            expect {
                post "/api/v1/admin/hotels", params: params
            }.not_to change {
                [
                    Hotel.count,
                    HotelImage.count,
                    ActiveStorage::Blob.count,
                    ActiveStorage::Attachment.count
                ]
            }

            expect(response).to have_http_status(:unprocessable_content)

            json = JSON.parse(response.body)

            expect(json).to eq(
                {
                    "error" => "宿の登録に失敗しました",
                    "errors" => [
                        {
                            "field" => "hotel.hotel_images.#{HotelImage::MAX_IMAGES}.base",
                            "message" => "画像は1宿につき最大#{HotelImage::MAX_IMAGES}枚まで登録できます"
                        }
                    ]
                }
            )

            expect(service).not_to have_received(:upload)

            expect(ActiveStorage::Blob)
                .not_to have_received(:create_after_unfurling!)

            storage_root = service.root

            stored_files = Dir.glob(
                File.join(storage_root, "**", "*"),
                File::FNM_DOTMATCH
            ).select { |path| File.file?(path) }

            expect(stored_files).to be_empty
        end
        it "不正な画像が含まれる場合は正常な画像もアップロードせず422を返す" do
          service = ActiveStorage::Blob.service

          allow(service).to receive(:upload)
              .and_call_original

          allow(ActiveStorage::Blob)
              .to receive(:create_after_unfurling!)
              .and_call_original

          params = valid_params.deep_merge(
              hotel: {
                  hotel_images: {
                      "0" => {
                          image: upload_image(
                              "valid.jpg",
                              "image/jpeg"
                          )
                      },
                      "1" => {
                          image: upload_image(
                              "fake.jpg",
                              "image/jpeg"
                          )
                      }
                  }
              }
          )

          expect {
              post "/api/v1/admin/hotels", params: params
          }.not_to change {
              [
                  Hotel.count,
                  HotelImage.count,
                  ActiveStorage::Blob.count,
                  ActiveStorage::Attachment.count
              ]
          }

          expect(response).to have_http_status(:unprocessable_content)

          json = JSON.parse(response.body)

          expect(json).to eq(
              {
                  "error" => "宿の登録に失敗しました",
                  "errors" => [
                      {
                          "field" => "hotel.hotel_images.1.image",
                          "message" => "JPEG・PNG・WebP形式で登録してください"
                      }
                  ]
              }
          )

          expect(service).not_to have_received(:upload)

          expect(ActiveStorage::Blob)
              .not_to have_received(:create_after_unfurling!)

          storage_root = service.root

          stored_files = Dir.glob(
              File.join(storage_root, "**", "*"),
              File::FNM_DOTMATCH
          ).select { |path| File.file?(path) }

          expect(stored_files).to be_empty
      end
    end
    context "リクエストの形式が正しくない場合" do
      before do
        post "/api/v1/login",
            params: {
              email: admin.email,
              password: password
            },
            as: :json

        expect(response).to have_http_status(:ok)
      end

      [
        {},
        { hotel: {} },
        { hotel: nil },
        { hotel: "" }
      ].each do |invalid_params|
        it "必須パラメータが不足している場合は400を返す: #{invalid_params.inspect}" do
          expect {
            post "/api/v1/admin/hotels",
                params: invalid_params,
                as: :json
          }.not_to change(Hotel, :count)

          expect(response).to have_http_status(:bad_request)
          expect(response.media_type).to eq("application/json")

          json = JSON.parse(response.body)

          expect(json).to eq({
            "error" => "必須パラメータが不足しています",
            "errors" => [
              {
                "field" => "hotel",
                "message" => "必須パラメータを指定してください"
              }
            ]
          })
        end
      end

      {
        hotel_experiences: "体験カテゴリー",
        hotel_dog_acceptances: "犬種別受け入れ条件",
        hotel_faqs: "FAQ",
        hotel_images: "宿画像"
      }.each do |field, label|
        it "#{label}の送信形式が不正な場合は400を返す" do
          params = valid_params.deep_merge(
            hotel: {
              field => "invalid"
            }
          )

          expect {
            post "/api/v1/admin/hotels",
                params: params,
                as: :json
          }.not_to change(Hotel, :count)

          expect(response).to have_http_status(:bad_request)
          expect(response.media_type).to eq("application/json")

          json = JSON.parse(response.body)

          expect(json["error"]).to eq(
            "リクエストの形式が正しくありません"
          )

          expect(json["errors"].size).to eq(1)

          expect(json["errors"].first["field"]).to eq(
            "request"
          )

          expect(json["errors"].first["message"]).to eq(
            "#{label}の送信形式が正しくありません"
          )
        end
      end
    end

    context "バリデーションエラーのレスポンス形式" do
      before do
        post "/api/v1/login",
            params: {
              email: admin.email,
              password: password
            },
            as: :json

        expect(response).to have_http_status(:ok)
      end

      def expect_validation_errors(expected_errors)
        expect(response).to have_http_status(
          :unprocessable_content
        )

        expect(response.media_type).to eq(
          "application/json"
        )

        json = JSON.parse(response.body)

        expect(json.keys).to contain_exactly(
          "error", "errors"
        )

        expect(json["error"]).to eq(
          "宿の登録に失敗しました"
        )

        expect(json["errors"]).to match_array(
          expected_errors
        )
      end

      it "基本情報の複数エラーを同時に返す" do
        params = valid_params.deep_merge(
          hotel: {
            name: "",
            address: ""
          }
        )

        expect {
          post "/api/v1/admin/hotels",
              params: params,
              as: :json
        }.not_to change(Hotel, :count)

        expect_validation_errors([
          {
            "field" => "hotel.name",
            "message" => "can't be blank"
          },
          {
            "field" => "hotel.address",
            "message" => "can't be blank"
          }
        ])
      end

      it "体験カテゴリーのエラー位置を特定できる" do
        params = valid_params.deep_merge(
          hotel: {
            hotel_experiences: {
              "0" => {
                experience_id: dog_run.id,
                description: "ドッグランがあります"
              },
              "1" => {
                experience_id: walking.id,
                description: ""
              }
            }
          }
        )

        expect {
          post "/api/v1/admin/hotels",
              params: params,
              as: :json
        }.to change(Hotel, :count).by(0)
        .and change(HotelExperience, :count).by(0)

        expect_validation_errors([
          {
            "field" => "hotel.hotel_experiences.1.description",
            "message" => "can't be blank"
          }
        ])
      end

      it "犬種別受け入れ条件のエラー位置を特定できる" do
        params = valid_params.deep_merge(
          hotel: {
            hotel_dog_acceptances: {
              "0" => {
                dog_breed_id: golden_retriever.id,
                accepted: "invalid"
              }
            }
          }
        )

        expect {
          post "/api/v1/admin/hotels",
              params: params,
              as: :json
        }.to change(Hotel, :count).by(0)
        .and change(HotelDogAcceptance, :count).by(0)

        expect_validation_errors([
          {
            "field" => "hotel.hotel_dog_acceptances.0.accepted",
            "message" => "受け入れ可否はtrueまたはfalseで指定してください"
          }
        ])
      end

      it "FAQの複数エラーを同時に返す" do
        params = valid_params.deep_merge(
          hotel: {
            hotel_faqs: {
              "0" => {
                question: "",
                answer: ""
              }
            }
          }
        )

        expect {
          post "/api/v1/admin/hotels",
              params: params,
              as: :json
        }.to change(Hotel, :count).by(0)
        .and change(HotelFaq, :count).by(0)

        expect_validation_errors([
          {
            "field" => "hotel.hotel_faqs.0.question",
            "message" => "can't be blank"
          },
          {
            "field" => "hotel.hotel_faqs.0.answer",
            "message" => "can't be blank"
          }
        ])
      end

      it "宿画像のエラー位置を特定できる" do
        params = valid_params.deep_merge(
          hotel: {
            hotel_images: {
              "0" => {
                caption: "宿の外観"
              }
            }
          }
        )

        expect {
          post "/api/v1/admin/hotels",
              params: params,
              as: :json
        }.to change(Hotel, :count).by(0)
        .and change(HotelImage, :count).by(0)

        expect_validation_errors([
          {
            "field" => "hotel.hotel_images.0.image",
            "message" => "画像ファイルを添付してください"
          }
        ])
      end

      it "公開条件のエラー位置を特定できる" do
        golden_retriever
        params = valid_params.deep_merge(
          hotel: {
            published: true
          }
        )

        expect {
          post "/api/v1/admin/hotels",
              params: params,
              as: :json
        }.not_to change(Hotel, :count)

        expect_validation_errors([
          {
            "field" => "hotel.published",
            "message" => "宿を公開するには最低1枚の画像を登録してください"
          }
        ])
      end
    end

    context "サイズ別受け入れ可否を登録する場合" do
      before do
        post "/api/v1/login",
            params: {
              email: admin.email,
              password: password
            },
            as: :json

        expect(response).to have_http_status(:ok)
      end

      %i[
        accepts_small_dogs
        accepts_medium_dogs
        accepts_large_dogs
        accepts_giant_dogs
      ].each do |attribute|
        context "#{attribute}の検証" do
          {
            true => true,
            false => false,
            "true" => true,
            "false" => false
          }.each do |value, expected_value|
            it "#{value.inspect}を正常に登録できる" do
              params = valid_params.deep_merge(
                hotel: {
                  attribute => value
                }
              )

              expect {
                post "/api/v1/admin/hotels",
                    params: params,
                    as: :json
              }.to change(Hotel, :count).by(1)

              expect(response).to have_http_status(:created)

              json = JSON.parse(response.body)
              hotel = Hotel.find(json["hotel"]["id"])

              expect(hotel.public_send(attribute)).to eq(
                expected_value
              )
            end
          end

          [
            "invalid",
            "abc",
            "1",
            "0",
            1,
            0,
            nil,
            ""
          ].each do |invalid_value|
            it "#{invalid_value.inspect}の場合は422を返す" do
              params = valid_params.deep_merge(
                hotel: {
                  attribute => invalid_value
                }
              )

              expect {
                post "/api/v1/admin/hotels",
                    params: params,
                    as: :json
              }.not_to change(Hotel, :count)

              expect(response).to have_http_status(
                :unprocessable_content
              )

              expect(response.media_type).to eq(
                "application/json"
              )

              json = JSON.parse(response.body)

              expect(json["error"]).to eq(
                "宿の登録に失敗しました"
              )

              expect(json["errors"]).to include({
                "field" => "hotel.#{attribute}",
                "message" => "受け入れ可否はtrueまたはfalseで指定してください"
              })
            end
          end

          it "パラメータを省略した場合はfalseで登録される" do
            params = valid_params.deep_dup
            params[:hotel].delete(attribute)

            expect {
              post "/api/v1/admin/hotels",
                  params: params,
                  as: :json
            }.to change(Hotel, :count).by(1)

            expect(response).to have_http_status(:created)

            json = JSON.parse(response.body)
            hotel = Hotel.find(json["hotel"]["id"])

            expect(hotel.public_send(attribute)).to eq(false)
          end
        end
      end
    end
    context "hotelパラメータの形式を検証する場合" do
      before do
        post "/api/v1/login",
            params: {
              email: admin.email,
              password: password
            },
            as: :json

        expect(response).to have_http_status(:ok)
      end

      [
        "invalid",
        [ "invalid" ],
        123,
        1.5,
        true,
        false
      ].each do |value|
        it "hotelに#{value.inspect}を指定した場合は登録できない" do
          expect {
            post "/api/v1/admin/hotels",
                params: { hotel: value },
                as: :json
          }.not_to change(Hotel, :count)

          expect(response).to have_http_status(:bad_request)
          expect(response.media_type).to eq("application/json")

          json = JSON.parse(response.body)

          expect(json.keys).to contain_exactly(
            "error",
            "errors"
          )

          expect(json["errors"]).not_to be_empty
        end
      end
    end
    context "配列・オブジェクトの不正入力を検証する場合" do
      before do
        post "/api/v1/login",
            params: {
              email: admin.email,
              password: password
            },
            as: :json

        expect(response).to have_http_status(:ok)
      end

      [
        [ "invalid" ],
        { invalid: "value" }
      ].each do |value|
        it "宿名に#{value.inspect}を指定した場合は登録できない" do
          params = valid_params.deep_merge(
            hotel: {
              name: value
            }
          )

          expect {
            post "/api/v1/admin/hotels",
                params: params,
                as: :json
          }.not_to change(Hotel, :count)

          expect(response).to have_http_status(:bad_request)

          json = JSON.parse(response.body)

          expect(json["errors"]).to include(
            {
              "field" => "request",
              "message" => "hotel.nameの送信形式が正しくありません"
            }
          )
        end

        it "体験カテゴリーの説明に#{value.inspect}を指定した場合は登録できない" do
          params = valid_params.deep_merge(
            hotel: {
              hotel_experiences: {
                "0" => {
                  experience_id: dog_run.id,
                  description: value
                }
              }
            }
          )

          expect {
            post "/api/v1/admin/hotels",
                params: params,
                as: :json
          }.to change(Hotel, :count).by(0)
            .and change(HotelExperience, :count).by(0)

          expect(response).to have_http_status(:bad_request)

          json = JSON.parse(response.body)

          expect(json["errors"]).to include(
            {
              "field" => "request",
              "message" => "hotel.hotel_experiences.0.descriptionの送信形式が正しくありません"
            }
          )
        end

        it "犬種別受け入れ可否に#{value.inspect}を指定した場合は登録できない" do
          params = valid_params.deep_merge(
            hotel: {
              hotel_dog_acceptances: {
                "0" => {
                  dog_breed_id: golden_retriever.id,
                  accepted: value
                }
              }
            }
          )

          expect {
            post "/api/v1/admin/hotels",
                params: params,
                as: :json
          }.to change(Hotel, :count).by(0)
            .and change(HotelDogAcceptance, :count).by(0)

          expect(response).to have_http_status(:bad_request)

          json = JSON.parse(response.body)

          expect(json["errors"]).to include(
            {
              "field" => "request",
              "message" => "hotel.hotel_dog_acceptances.0.acceptedの送信形式が正しくありません"
            }
          )
        end

        it "FAQの質問に#{value.inspect}を指定した場合は登録できない" do
          params = valid_params.deep_merge(
            hotel: {
              hotel_faqs: {
                "0" => {
                  question: value,
                  answer: "愛犬と宿泊できます"
                }
              }
            }
          )

          expect {
            post "/api/v1/admin/hotels",
                params: params,
                as: :json
          }.to change(Hotel, :count).by(0)
            .and change(HotelFaq, :count).by(0)

          expect(response).to have_http_status(:bad_request)

          json = JSON.parse(response.body)

          expect(json["errors"]).to include(
            {
              "field" => "request",
              "message" => "hotel.hotel_faqs.0.questionの送信形式が正しくありません"
            }
          )
        end

        it "宿画像の説明に#{value.inspect}を指定した場合は登録できない" do
          params = valid_params.deep_merge(
            hotel: {
              hotel_images: {
                "0" => {
                  caption: value
                }
              }
            }
          )

          expect {
            post "/api/v1/admin/hotels",
                params: params,
                as: :json
          }.to change(Hotel, :count).by(0)
            .and change(HotelImage, :count).by(0)
            .and change(ActiveStorage::Blob, :count).by(0)
            .and change(ActiveStorage::Attachment, :count).by(0)

          expect(response).to have_http_status(:bad_request)

          json = JSON.parse(response.body)

          expect(json["errors"]).to include(
            {
              "field" => "request",
              "message" => "hotel.hotel_images.0.captionの送信形式が正しくありません"
            }
          )
        end
      end
    end
    context "外部キーIDの形式を検証する場合" do
      before do
        post "/api/v1/login",
            params: {
              email: admin.email,
              password: password
            },
            as: :json

        expect(response).to have_http_status(:ok)
      end

      invalid_ids = [
        0,
        -1,
        1.5,
        1.0,
        "1.5",
        "abc",
        "1abc",
        "001",
        true,
        false,
        9_223_372_036_854_775_808,
        "9223372036854775808"
      ]

      (invalid_ids + [ nil, "" ]).each do |value|
        it "都道府県IDに#{value.inspect}を指定した場合は登録できない" do
          params = valid_params.deep_merge(
            hotel: {
              prefecture_id: value
            }
          )

          expect {
            post "/api/v1/admin/hotels",
                params: params,
                as: :json
          }.not_to change(Hotel, :count)

          expect(response).to have_http_status(:bad_request)

          json = JSON.parse(response.body)

          expect(json["errors"]).to include(
            {
              "field" => "request",
              "message" => "hotel.prefecture_idは正の整数で指定してください"
            }
          )
        end

        it "体験カテゴリーIDに#{value.inspect}を指定した場合は登録できない" do
          params = valid_params.deep_merge(
            hotel: {
              hotel_experiences: {
                "0" => {
                  experience_id: value,
                  description: "ドッグランがあります"
                }
              }
            }
          )

          expect {
            post "/api/v1/admin/hotels",
                params: params,
                as: :json
          }.to change(Hotel, :count).by(0)
            .and change(HotelExperience, :count).by(0)

          expect(response).to have_http_status(:bad_request)

          json = JSON.parse(response.body)

          expect(json["errors"]).to include(
            {
              "field" => "request",
              "message" => "hotel.hotel_experiences.0.experience_idは正の整数で指定してください"
            }
          )
        end

        it "犬種IDに#{value.inspect}を指定した場合は登録できない" do
          params = valid_params.deep_merge(
            hotel: {
              hotel_dog_acceptances: {
                "0" => {
                  dog_breed_id: value,
                  accepted: true
                }
              }
            }
          )

          expect {
            post "/api/v1/admin/hotels",
                params: params,
                as: :json
          }.to change(Hotel, :count).by(0)
            .and change(HotelDogAcceptance, :count).by(0)

          expect(response).to have_http_status(:bad_request)

          json = JSON.parse(response.body)

          expect(json["errors"]).to include(
            {
              "field" => "request",
              "message" => "hotel.hotel_dog_acceptances.0.dog_breed_idは正の整数で指定してください"
            }
          )
        end
      end

      invalid_ids.each do |value|
        it "宿画像の体験カテゴリーIDに#{value.inspect}を指定した場合は登録できない" do
          params = valid_params.deep_merge(
            hotel: {
              hotel_images: {
                "0" => {
                  experience_id: value,
                  caption: "宿の写真"
                }
              }
            }
          )

          expect {
            post "/api/v1/admin/hotels",
                params: params,
                as: :json
          }.to change(Hotel, :count).by(0)
            .and change(HotelImage, :count).by(0)
            .and change(ActiveStorage::Blob, :count).by(0)
            .and change(ActiveStorage::Attachment, :count).by(0)

          expect(response).to have_http_status(:bad_request)

          json = JSON.parse(response.body)

          expect(json["errors"]).to include(
            {
              "field" => "request",
              "message" => "hotel.hotel_images.0.experience_idは正の整数で指定してください"
            }
          )
        end
      end
      it "都道府県IDを省略した場合は登録できない" do
        params = valid_params.deep_dup
        params[:hotel].delete(:prefecture_id)

        expect {
          post "/api/v1/admin/hotels",
              params: params,
              as: :json
        }.not_to change(Hotel, :count)

        expect(response).to have_http_status(:bad_request)

        json = JSON.parse(response.body)

        expect(json["errors"]).to include(
          {
            "field" => "request",
            "message" => "hotel.prefecture_idは正の整数で指定してください"
          }
        )
      end

      it "体験カテゴリーIDを省略した場合は登録できない" do
        params = valid_params.deep_merge(
          hotel: {
            hotel_experiences: {
              "0" => {
                description: "ドッグランがあります"
              }
            }
          }
        )

        expect {
          post "/api/v1/admin/hotels",
              params: params,
              as: :json
        }.to change(Hotel, :count).by(0)
          .and change(HotelExperience, :count).by(0)

        expect(response).to have_http_status(:bad_request)

        json = JSON.parse(response.body)

        expect(json["errors"]).to include(
          {
            "field" => "request",
            "message" => "hotel.hotel_experiences.0.experience_idは正の整数で指定してください"
          }
        )
      end

      it "犬種IDを省略した場合は登録できない" do
        params = valid_params.deep_merge(
          hotel: {
            hotel_dog_acceptances: {
              "0" => {
                accepted: true
              }
            }
          }
        )

        expect {
          post "/api/v1/admin/hotels",
              params: params,
              as: :json
        }.to change(Hotel, :count).by(0)
          .and change(HotelDogAcceptance, :count).by(0)

        expect(response).to have_http_status(:bad_request)

        json = JSON.parse(response.body)

        expect(json["errors"]).to include(
          {
            "field" => "request",
            "message" => "hotel.hotel_dog_acceptances.0.dog_breed_idは正の整数で指定してください"
          }
        )
      end
    end
    context "整数型の上限値を検証する場合" do
      before do
        post "/api/v1/login",
            params: {
              email: admin.email,
              password: password
            },
            as: :json

        expect(response).to have_http_status(:ok)
      end

      [
        2_147_483_648,
        "2147483648"
      ].each do |value|
        it "最大宿泊頭数に#{value.inspect}を指定した場合は登録できない" do
          params = valid_params.deep_merge(
            hotel: {
              hotel_dog_acceptances: {
                "0" => {
                  dog_breed_id: golden_retriever.id,
                  accepted: true,
                  max_dogs: value
                }
              }
            }
          )

          expect {
            post "/api/v1/admin/hotels",
                params: params,
                as: :json
          }.to change(Hotel, :count).by(0)
            .and change(HotelDogAcceptance, :count).by(0)

          expect(response).to have_http_status(:unprocessable_content)

          json = JSON.parse(response.body)

          expect(json["errors"]).to include(
            {
              "field" => "hotel.hotel_dog_acceptances.0.max_dogs",
              "message" => "must be less than or equal to 2147483647"
            }
          )
        end

        it "FAQの表示順に#{value.inspect}を指定した場合は登録できない" do
          params = valid_params.deep_merge(
            hotel: {
              hotel_faqs: {
                "0" => {
                  question: "愛犬と宿泊できますか？",
                  answer: "宿泊できます",
                  sort_order: value
                }
              }
            }
          )

          expect {
            post "/api/v1/admin/hotels",
                params: params,
                as: :json
          }.to change(Hotel, :count).by(0)
            .and change(HotelFaq, :count).by(0)

          expect(response).to have_http_status(:unprocessable_content)

          json = JSON.parse(response.body)

          expect(json["errors"]).to include(
            {
              "field" => "hotel.hotel_faqs.0.sort_order",
              "message" => "must be less than or equal to 2147483647"
            }
          )
        end
      end
    end
    context "緯度・経度のboolean値を検証する場合" do
      before do
        post "/api/v1/login",
            params: {
              email: admin.email,
              password: password
            },
            as: :json

        expect(response).to have_http_status(:ok)
      end

      [ :latitude, :longitude ].each do |attribute|
        [ true, false ].each do |value|
          it "#{attribute}に#{value.inspect}を指定した場合は登録できない" do
            params = valid_params.deep_merge(
              hotel: {
                attribute => value
              }
            )

            expect {
              post "/api/v1/admin/hotels",
                  params: params,
                  as: :json
            }.not_to change(Hotel, :count)

            expect(response).to have_http_status(:unprocessable_content)

            json = JSON.parse(response.body)

            expect(json["errors"]).to include(
              {
                "field" => "hotel.#{attribute}",
                "message" => "数値で入力してください"
              }
            )
          end
        end
      end
    end
    context "公開時の犬受け入れ条件を検証する場合" do
      before do
        post "/api/v1/login",
            params: {
              email: admin.email,
              password: password
            },
            as: :json

        expect(response).to have_http_status(:ok)
      end

      let(:no_dog_acceptance_params) do
        valid_params.deep_merge(
          hotel: {
            accepts_small_dogs: false,
            accepts_medium_dogs: false,
            accepts_large_dogs: false,
            accepts_giant_dogs: false
          }
        )
      end

      let(:labrador_retriever) do
        DogBreed.create!(
          name: "ラブラドールレトリバー",
          size: :large
        )
      end

      let(:published_hotel_params) do
        no_dog_acceptance_params.deep_merge(
          hotel: {
            published: true,
            hotel_images: {
              "0" => {
                image: Rack::Test::UploadedFile.new(
                  Rails.root.join("spec/fixtures/files/valid.jpg"),
                  "image/jpeg"
                )
              }
            }
          }
        )
      end

      around do |example|
        service = ActiveStorage::Blob.service

        unless Rails.env.test? &&
              service.is_a?(ActiveStorage::Service::DiskService) &&
              service.name.to_s == "test"
          raise "テスト用ストレージ以外では実行できません"
        end

        original_root = service.root

        Dir.mktmpdir("onevel-storage-test-") do |directory|
          begin
            service.root = directory
            example.run
          ensure
            service.root = original_root
          end
        end
      end

      it "全サイズ不可で犬種別設定がなくても非公開状態で登録できる" do
        golden_retriever

        params = no_dog_acceptance_params.deep_merge(
          hotel: {
            published: false
          }
        )

        expect {
          post "/api/v1/admin/hotels",
              params: params,
              as: :json
        }.to change(Hotel, :count).by(1)
          .and change(HotelDogAcceptance, :count).by(0)

        expect(response).to have_http_status(:created)

        json = JSON.parse(response.body)
        hotel = Hotel.find(json["hotel"]["id"])

        expect(hotel.published).to be false
        expect(hotel.accepts_any_dog?).to be false
      end

      it "全サイズ不可で犬種別設定がない場合は公開状態で登録できない" do
        golden_retriever

        expect {
          post "/api/v1/admin/hotels",
              params: published_hotel_params
        }.to change(Hotel, :count).by(0)
          .and change(HotelImage, :count).by(0)

        expect(response).to have_http_status(:unprocessable_content)

        json = JSON.parse(response.body)

        expect(json["errors"]).to match_array([
          {
            "field" => "hotel.published",
            "message" => "宿を公開するには受け入れ可能な犬種を1種類以上設定してください"
          }
        ])
      end

      it "全サイズ不可で犬種別設定も不可の場合は公開状態で登録できない" do
        params = published_hotel_params.deep_merge(
          hotel: {
            hotel_dog_acceptances: {
              "0" => {
                dog_breed_id: golden_retriever.id,
                accepted: false
              }
            }
          }
        )

        expect {
          post "/api/v1/admin/hotels", params: params
        }.to change(Hotel, :count).by(0)
          .and change(HotelDogAcceptance, :count).by(0)
          .and change(HotelImage, :count).by(0)

        expect(response).to have_http_status(:unprocessable_content)

        json = JSON.parse(response.body)

        expect(json["errors"]).to match_array([
          {
            "field" => "hotel.published",
            "message" => "宿を公開するには受け入れ可能な犬種を1種類以上設定してください"
          }
        ])
      end

      it "大型犬を受け入れ可能であれば犬種別設定がなくても公開できる" do
        golden_retriever

        params = published_hotel_params.deep_merge(
          hotel: {
            accepts_large_dogs: true
          }
        )

        expect {
          post "/api/v1/admin/hotels", params: params
        }.to change(Hotel, :count).by(1)
          .and change(HotelImage, :count).by(1)
          .and change(HotelDogAcceptance, :count).by(0)

        expect(response).to have_http_status(:created)

        json = JSON.parse(response.body)
        hotel = Hotel.find(json["hotel"]["id"])

        expect(hotel.published).to be true
        expect(hotel.accepts_any_dog?).to be true
        expect(hotel.accepts_dog_breed?(golden_retriever)).to be true
      end

      it "全サイズ不可でも受け入れ可能な犬種が存在すれば公開できる" do
        params = published_hotel_params.deep_merge(
          hotel: {
            hotel_dog_acceptances: {
              "0" => {
                dog_breed_id: golden_retriever.id,
                accepted: true
              }
            }
          }
        )

        expect {
          post "/api/v1/admin/hotels", params: params
        }.to change(Hotel, :count).by(1)
          .and change(HotelImage, :count).by(1)
          .and change(HotelDogAcceptance, :count).by(1)

        expect(response).to have_http_status(:created)

        json = JSON.parse(response.body)
        hotel = Hotel.find(json["hotel"]["id"])

        expect(hotel.published).to be true
        expect(hotel.accepts_large_dogs).to be false
        expect(hotel.accepts_any_dog?).to be true
        expect(hotel.accepts_dog_breed?(golden_retriever)).to be true
      end

      it "大型犬の一部が受け入れ不可でも他に受け入れ可能な犬種があれば公開できる" do
        labrador_retriever

        params = published_hotel_params.deep_merge(
          hotel: {
            accepts_large_dogs: true,
            hotel_dog_acceptances: {
              "0" => {
                dog_breed_id: golden_retriever.id,
                accepted: false
              }
            }
          }
        )

        expect {
          post "/api/v1/admin/hotels", params: params
        }.to change(Hotel, :count).by(1)
          .and change(HotelImage, :count).by(1)
          .and change(HotelDogAcceptance, :count).by(1)

        expect(response).to have_http_status(:created)

        json = JSON.parse(response.body)
        hotel = Hotel.find(json["hotel"]["id"])

        expect(hotel.published).to be true
        expect(hotel.accepts_any_dog?).to be true
        expect(hotel.accepts_dog_breed?(golden_retriever)).to be false
        expect(hotel.accepts_dog_breed?(labrador_retriever)).to be true
      end

      it "大型犬可でもすべての大型犬種が個別に受け入れ不可であれば公開できない" do
        golden_retriever
        labrador_retriever

        acceptances = DogBreed.where(size: :large)
                            .order(:id)
                            .each_with_index
                            .to_h do |dog_breed, index|
          [
            index.to_s,
            {
              dog_breed_id: dog_breed.id,
              accepted: false
            }
          ]
        end

        params = published_hotel_params.deep_merge(
          hotel: {
            accepts_large_dogs: true,
            hotel_dog_acceptances: acceptances
          }
        )

        expect {
          post "/api/v1/admin/hotels", params: params
        }.to change(Hotel, :count).by(0)
          .and change(HotelDogAcceptance, :count).by(0)
          .and change(HotelImage, :count).by(0)

        expect(response).to have_http_status(:unprocessable_content)

        json = JSON.parse(response.body)

        expect(json["errors"]).to match_array([
          {
            "field" => "hotel.published",
            "message" => "宿を公開するには受け入れ可能な犬種を1種類以上設定してください"
          }
        ])
      end

      it "全サイズ不可で犬種別設定も不可の場合でも非公開状態で登録できる" do
        params = no_dog_acceptance_params.deep_merge(
          hotel: {
            published: false,
            hotel_dog_acceptances: {
              "0" => {
                dog_breed_id: golden_retriever.id,
                accepted: false
              }
            }
          }
        )

        expect {
          post "/api/v1/admin/hotels",
              params: params,
              as: :json
        }.to change(Hotel, :count).by(1)
          .and change(HotelDogAcceptance, :count).by(1)

        expect(response).to have_http_status(:created)

        json = JSON.parse(response.body)
        hotel = Hotel.find(json["hotel"]["id"])

        expect(hotel.published).to be false
        expect(hotel.accepts_any_dog?).to be false

        acceptance = hotel.hotel_dog_acceptances.find_by!(
          dog_breed: golden_retriever
        )

        expect(acceptance.accepted).to be false
      end

      it "画像と受け入れ可能な犬種がない場合は両方の公開条件エラーを返す" do
        golden_retriever

        params = no_dog_acceptance_params.deep_merge(
          hotel: {
            published: true
          }
        )

        expect {
          post "/api/v1/admin/hotels",
              params: params,
              as: :json
        }.to change(Hotel, :count).by(0)

        expect(response).to have_http_status(:unprocessable_content)

        json = JSON.parse(response.body)

        expect(json["error"]).to eq("宿の登録に失敗しました")

        expect(json["errors"]).to match_array([
          {
            "field" => "hotel.published",
            "message" => "宿を公開するには最低1枚の画像を登録してください"
          },
          {
            "field" => "hotel.published",
            "message" => "宿を公開するには受け入れ可能な犬種を1種類以上設定してください"
          }
        ])
      end

      it "犬の受け入れ条件を満たさない場合は全関連データをロールバックする" do
        params = published_hotel_params.deep_merge(
          hotel: {
            hotel_experiences: {
              "0" => {
                experience_id: dog_run.id,
                description: "天然芝のドッグランがあります"
              }
            },
            hotel_dog_acceptances: {
              "0" => {
                dog_breed_id: golden_retriever.id,
                accepted: false
              }
            },
            hotel_faqs: {
              "0" => {
                question: "駐車場はありますか？",
                answer: "無料駐車場があります",
                sort_order: 1
              }
            }
          }
        )

        expect {
          post "/api/v1/admin/hotels", params: params
        }.to change(Hotel, :count).by(0)
          .and change(HotelExperience, :count).by(0)
          .and change(HotelDogAcceptance, :count).by(0)
          .and change(HotelFaq, :count).by(0)
          .and change(HotelImage, :count).by(0)
          .and change(ActiveStorage::Blob, :count).by(0)
          .and change(ActiveStorage::Attachment, :count).by(0)

        expect(response).to have_http_status(:unprocessable_content)

        json = JSON.parse(response.body)

        expect(json["error"]).to eq("宿の登録に失敗しました")

        expect(json["errors"]).to match_array([
          {
            "field" => "hotel.published",
            "message" => "宿を公開するには受け入れ可能な犬種を1種類以上設定してください"
          }
        ])

        storage_root = ActiveStorage::Blob.service.root

        stored_files = Dir.glob(
          File.join(storage_root, "**", "*"),
          File::FNM_DOTMATCH
        ).select { |path| File.file?(path) }

        expect(stored_files).to be_empty
      end
      context "URLのバリデーションを検証する場合" do
        before do
          post "/api/v1/login",
              params: {
                email: admin.email,
                password: password
              },
              as: :json

          expect(response).to have_http_status(:ok)
        end
        [ :reservation_url, :website_url ].each do |attribute|
          [
            "https://example.com",
            "http://example.com",
            "https://example.com/hotels/123",
            "https://example.com?ref=onevel",
            "https://example.com/hotels/123#reservation",
            "https://example.com:8443",
            "https://example.com/search?q=dog%20hotel",
            nil,
            ""
          ].each do |url|
            it "#{attribute}に#{url.inspect}を指定して登録できる" do
              params = valid_params.deep_merge(
                hotel: {
                  attribute => url
                }
              )

              expect {
                post "/api/v1/admin/hotels",
                    params: params,
                    as: :json
              }.to change(Hotel, :count).by(1)

              expect(response).to have_http_status(:created)

              json = JSON.parse(response.body)
              hotel = Hotel.find(json["hotel"]["id"])

              expect(hotel.public_send(attribute)).to eq(url)
            end
          end
        end
        [ :reservation_url, :website_url ].each do |attribute|
          [
            "example.com",
            "https://",
            "http://",
            "ftp://example.com",
            "javascript:alert(1)",
            "data:text/html,test",
            "/hotels/1",
            "//example.com",
            "https://user:password@example.com",
            "https://user@example.com",
            "https://example.com/dog hotel",
            " https://example.com",
            "https://example.com ",
            " ",
            "https://example.com\n",
            "https://example.com\t",
            "https://example.com\\hotel",
            "https://[invalid",
            true,
            false,
            123
          ].each do |url|
            it "#{attribute}に#{url.inspect}を指定した場合は登録できない" do
              params = valid_params.deep_merge(
                hotel: {
                  attribute => url
                }
              )

              expect {
                post "/api/v1/admin/hotels",
                    params: params,
                    as: :json
              }.to change(Hotel, :count).by(0)

              expect(response).to have_http_status(
                :unprocessable_content
              )

              json = JSON.parse(response.body)

              expect(json["error"]).to eq(
                "宿の登録に失敗しました"
              )

              expect(json["errors"]).to match_array([
                {
                  "field" => "hotel.#{attribute}",
                  "message" => "有効なHTTPまたはHTTPSのURLを入力してください"
                }
              ])
            end
          end
        end
        it "予約サイトURLと公式サイトURLが両方不正な場合は両方のエラーを返す" do
          params = valid_params.deep_merge(
            hotel: {
              reservation_url: "javascript:alert(1)",
              website_url: "example.com"
            }
          )

          expect {
            post "/api/v1/admin/hotels",
                params: params,
                as: :json
          }.to change(Hotel, :count).by(0)

          expect(response).to have_http_status(
            :unprocessable_content
          )

          json = JSON.parse(response.body)

          expect(json["error"]).to eq(
            "宿の登録に失敗しました"
          )

          expect(json["errors"]).to match_array([
            {
              "field" => "hotel.reservation_url",
              "message" => "有効なHTTPまたはHTTPSのURLを入力してください"
            },
            {
              "field" => "hotel.website_url",
              "message" => "有効なHTTPまたはHTTPSのURLを入力してください"
            }
          ])
        end
        it "予約サイトURLと公式サイトURLを同時に登録できる" do
          params = valid_params.deep_merge(
            hotel: {
              reservation_url: "https://example.com/reservation?ref=onevel",
              website_url: "https://example.com"
            }
          )

          expect {
            post "/api/v1/admin/hotels",
                params: params,
                as: :json
          }.to change(Hotel, :count).by(1)

          expect(response).to have_http_status(:created)

          json = JSON.parse(response.body)
          hotel = Hotel.find(json["hotel"]["id"])

          expect(hotel.reservation_url).to eq(
            "https://example.com/reservation?ref=onevel"
          )

          expect(hotel.website_url).to eq(
            "https://example.com"
          )
        end
        it "予約サイトURLと公式サイトURLを省略しても登録できる" do
          expect {
            post "/api/v1/admin/hotels",
                params: valid_params,
                as: :json
          }.to change(Hotel, :count).by(1)

          expect(response).to have_http_status(:created)

          json = JSON.parse(response.body)
          hotel = Hotel.find(json["hotel"]["id"])

          expect(hotel.reservation_url).to be_nil
          expect(hotel.website_url).to be_nil
        end
      end
      context "FAQを登録する場合" do
        before do
          post "/api/v1/login",
              params: {
                email: admin.email,
                password: password
              },
              as: :json

          expect(response).to have_http_status(:ok)
        end

        it "複数のFAQを同時に登録できる" do
          params = valid_params.deep_merge(
            hotel: {
              hotel_faqs: {
                "0" => {
                  question: "駐車場はありますか？",
                  answer: "無料駐車場があります",
                  sort_order: 1
                },
                "1" => {
                  question: "犬用の食器はありますか？",
                  answer: "客室に用意しています",
                  sort_order: 2
                }
              }
            }
          )

          expect {
            post "/api/v1/admin/hotels",
                params: params,
                as: :json
          }.to change(Hotel, :count).by(1)
            .and change(HotelFaq, :count).by(2)

          expect(response).to have_http_status(:created)

          json = JSON.parse(response.body)
          hotel = Hotel.find(json["hotel"]["id"])

          expect(
            hotel.hotel_faqs.order(:sort_order, :id)
              .pluck(:question, :answer, :sort_order)
          ).to eq([
            [ "駐車場はありますか？", "無料駐車場があります", 1 ],
            [ "犬用の食器はありますか？", "客室に用意しています", 2 ]
          ])
        end

        it "表示順を省略した場合は初期値1で登録される" do
          params = valid_params.deep_merge(
            hotel: {
              hotel_faqs: {
                "0" => {
                  question: "駐車場はありますか？",
                  answer: "無料駐車場があります"
                }
              }
            }
          )

          expect {
            post "/api/v1/admin/hotels",
                params: params,
                as: :json
          }.to change(Hotel, :count).by(1)
            .and change(HotelFaq, :count).by(1)

          expect(response).to have_http_status(:created)

          json = JSON.parse(response.body)
          hotel = Hotel.find(json["hotel"]["id"])

          expect(hotel.hotel_faqs.first.sort_order).to eq(1)
        end

        {
          0 => "must be greater than or equal to 1",
          -1 => "must be greater than or equal to 1",
          1.5 => "must be an integer"
        }.each do |value, message|
          it "表示順に#{value}を指定した場合は登録できない" do
            params = valid_params.deep_merge(
              hotel: {
                hotel_faqs: {
                  "0" => {
                    question: "駐車場はありますか？",
                    answer: "無料駐車場があります",
                    sort_order: value
                  }
                }
              }
            )

            expect {
              post "/api/v1/admin/hotels",
                  params: params,
                  as: :json
            }.to change(Hotel, :count).by(0)
              .and change(HotelFaq, :count).by(0)

            expect(response).to have_http_status(
              :unprocessable_content
            )

            json = JSON.parse(response.body)

            expect(json["errors"]).to include(
              {
                "field" => "hotel.hotel_faqs.0.sort_order",
                "message" => message
              }
            )
          end
        end

        it "表示順が重複していても登録できる" do
          params = valid_params.deep_merge(
            hotel: {
              hotel_faqs: {
                "0" => {
                  question: "駐車場はありますか？",
                  answer: "無料駐車場があります",
                  sort_order: 1
                },
                "1" => {
                  question: "犬用の食器はありますか？",
                  answer: "客室に用意しています",
                  sort_order: 1
                }
              }
            }
          )

          expect {
            post "/api/v1/admin/hotels",
                params: params,
                as: :json
          }.to change(Hotel, :count).by(1)
            .and change(HotelFaq, :count).by(2)

          expect(response).to have_http_status(:created)

          json = JSON.parse(response.body)
          hotel = Hotel.find(json["hotel"]["id"])

          expect(
            hotel.hotel_faqs.order(:id).pluck(:sort_order)
          ).to eq([ 1, 1 ])
        end

        it "FAQを配列で送信した場合は400を返す" do
          params = valid_params.deep_merge(
            hotel: {
              hotel_faqs: [
                {
                  question: "駐車場はありますか？",
                  answer: "無料駐車場があります"
                }
              ]
            }
          )

          expect {
            post "/api/v1/admin/hotels",
                params: params,
                as: :json
          }.to change(Hotel, :count).by(0)
            .and change(HotelFaq, :count).by(0)

          expect(response).to have_http_status(:bad_request)

          json = JSON.parse(response.body)

          expect(json["errors"]).to include(
            {
              "field" => "request",
              "message" => "FAQの送信形式が正しくありません"
            }
          )
        end

        it "FAQのインデックスが不正な場合は400を返す" do
          params = valid_params.deep_merge(
            hotel: {
              hotel_faqs: {
                "invalid" => {
                  question: "駐車場はありますか？",
                  answer: "無料駐車場があります"
                }
              }
            }
          )

          expect {
            post "/api/v1/admin/hotels",
                params: params,
                as: :json
          }.to change(Hotel, :count).by(0)
            .and change(HotelFaq, :count).by(0)

          expect(response).to have_http_status(:bad_request)

          json = JSON.parse(response.body)

          expect(json["errors"]).to include(
            {
              "field" => "request",
              "message" => "FAQのデータ形式が正しくありません"
            }
          )
        end

        it "FAQの個別データ形式が不正な場合は400を返す" do
          params = valid_params.deep_merge(
            hotel: {
              hotel_faqs: {
                "0" => "invalid"
              }
            }
          )

          expect {
            post "/api/v1/admin/hotels",
                params: params,
                as: :json
          }.to change(Hotel, :count).by(0)
            .and change(HotelFaq, :count).by(0)

          expect(response).to have_http_status(:bad_request)

          json = JSON.parse(response.body)

          expect(json["errors"]).to include(
            {
              "field" => "request",
              "message" => "FAQのデータ形式が正しくありません"
            }
          )
        end

        it "2件目のFAQ登録に失敗した場合は登録済みの関連データもロールバックする" do
          params = valid_params.deep_merge(
            hotel: {
              hotel_experiences: {
                "0" => {
                  experience_id: dog_run.id,
                  description: "広いドッグランがあります"
                }
              },
              hotel_dog_acceptances: {
                "0" => {
                  dog_breed_id: golden_retriever.id,
                  accepted: true
                }
              },
              hotel_faqs: {
                "0" => {
                  question: "駐車場はありますか？",
                  answer: "無料駐車場があります",
                  sort_order: 1
                },
                "1" => {
                  question: "",
                  answer: "客室に用意しています",
                  sort_order: 2
                }
              }
            }
          )

          expect {
            post "/api/v1/admin/hotels",
                params: params,
                as: :json
          }.to change(Hotel, :count).by(0)
            .and change(HotelExperience, :count).by(0)
            .and change(HotelDogAcceptance, :count).by(0)
            .and change(HotelFaq, :count).by(0)

          expect(response).to have_http_status(
            :unprocessable_content
          )

          json = JSON.parse(response.body)

          expect(json["errors"]).to include(
            {
              "field" => "hotel.hotel_faqs.1.question",
              "message" => "can't be blank"
            }
          )
        end
      end
    end
  end

  describe "周辺スポットの関連付け" do
      let(:spot_category) do
        SpotCategory.create!(
          name: "ドッグラン",
          slug: "dog_run",
          icon: "dog",
          color: "#43836a",
          sort_order: 1
        )
      end

      let!(:first_spot) do
        Spot.create!(
          name: "森のドッグラン",
          prefecture: prefecture,
          spot_category: spot_category,
          published: true
        )
      end

      let!(:second_spot) do
        Spot.create!(
          name: "湖畔のドッグラン",
          prefecture: prefecture,
          spot_category: spot_category,
          published: true
        )
      end

      let!(:unpublished_spot) do
        Spot.create!(
          name: "非公開ドッグラン",
          prefecture: prefecture,
          spot_category: spot_category,
          published: false
        )
      end

      let(:hotel) do
        Hotel.create!(
          name: "森のホテル",
          prefecture: prefecture,
          address: "東京都新宿区",
          accepts_large_dogs: true,
          published: false
        )
      end

      let(:missing_spot_id) do
        Spot.maximum(:id).to_i + 1
      end

      before do
        post "/api/v1/login",
            params: {
              email: admin.email,
              password: password
            },
            as: :json

        expect(response).to have_http_status(:ok)
      end
    describe "POST /api/v1/admin/hotels" do
      it "複数の周辺スポットを指定順に登録できる" do
        params = valid_params.deep_merge(
          hotel: {
            spot_ids: [ second_spot.id, first_spot.id ]
          }
        )

        expect {
          post "/api/v1/admin/hotels",
               params: params,
               as: :json
        }.to change(Hotel, :count).by(1)
          .and change(HotelSpot, :count).by(2)

        expect(response).to have_http_status(:created)

        created_hotel = Hotel.find(
          JSON.parse(response.body)["hotel"]["id"]
        )

        expect(
          created_hotel.hotel_spots.ordered.pluck(
            :spot_id,
            :sort_order
          )
        ).to eq([
          [ second_spot.id, 0 ],
          [ first_spot.id, 1 ]
        ])
      end

      it "非公開スポットを新規登録時に関連付けできない" do
        params = valid_params.deep_merge(
          hotel: {
            spot_ids: [ first_spot.id, unpublished_spot.id ]
          }
        )

        expect {
          post "/api/v1/admin/hotels",
               params: params,
               as: :json
        }.to change(Hotel, :count).by(0)
          .and change(HotelSpot, :count).by(0)

        expect(response).to have_http_status(
          :unprocessable_content
        )

        expect(JSON.parse(response.body)["errors"]).to include(
          a_hash_including("field" => "hotel.spot_ids")
        )
      end

      it "存在しないスポットIDでは宿を登録できない" do
        params = valid_params.deep_merge(
          hotel: {
            spot_ids: [ first_spot.id, missing_spot_id ]
          }
        )

        expect {
          post "/api/v1/admin/hotels",
               params: params,
               as: :json
        }.to change(Hotel, :count).by(0)
          .and change(HotelSpot, :count).by(0)

        expect(response).to have_http_status(
          :unprocessable_content
        )
      end

      it "同じスポットIDを重複して指定できない" do
        params = valid_params.deep_merge(
          hotel: {
            spot_ids: [ first_spot.id, first_spot.id.to_s ]
          }
        )

        expect {
          post "/api/v1/admin/hotels",
               params: params,
               as: :json
        }.to change(Hotel, :count).by(0)
          .and change(HotelSpot, :count).by(0)

        expect(response).to have_http_status(:bad_request)
      end

      it "不正な形式のスポットIDを指定できない" do
        params = valid_params.deep_merge(
          hotel: {
            spot_ids: [ "abc" ]
          }
        )

        expect {
          post "/api/v1/admin/hotels",
               params: params,
               as: :json
        }.not_to change(Hotel, :count)

        expect(response).to have_http_status(:bad_request)
      end

      it "配列以外のspot_idsは指定できない" do
        params = valid_params.deep_merge(
          hotel: {
            spot_ids: first_spot.id
          }
        )

        expect {
          post "/api/v1/admin/hotels",
               params: params,
               as: :json
        }.not_to change(Hotel, :count)

        expect(response).to have_http_status(:bad_request)
      end
    end
    describe "GET /api/v1/admin/hotels/:id" do
      it "関連付け済みのスポットIDを表示順で取得できる" do
        hotel.hotel_spots.create!(
          spot: first_spot,
          sort_order: 1
        )

        hotel.hotel_spots.create!(
          spot: unpublished_spot,
          sort_order: 0
        )

        get "/api/v1/admin/hotels/#{hotel.id}"

        expect(response).to have_http_status(:ok)

        expect(JSON.parse(response.body)["hotel"]["spot_ids"]).to eq(
          [ unpublished_spot.id, first_spot.id ]
        )
      end

      it "関連付けがない場合は空配列を返す" do
        get "/api/v1/admin/hotels/#{hotel.id}"

        expect(response).to have_http_status(:ok)

        expect(
          JSON.parse(response.body)["hotel"]["spot_ids"]
        ).to eq([])
      end
    end
    describe "PATCH /api/v1/admin/hotels/:id" do
        let!(:hotel_spot) do
          hotel.hotel_spots.create!(
            spot: first_spot,
            sort_order: 0
          )
        end

        it "周辺スポットを追加して表示順を変更できる" do
          patch "/api/v1/admin/hotels/#{hotel.id}",
                params: {
                  hotel: {
                    spot_ids: [ second_spot.id, first_spot.id ]
                  }
                },
                as: :json

          expect(response).to have_http_status(:ok)

          expect(
            hotel.hotel_spots.ordered.pluck(:spot_id, :sort_order)
          ).to eq([
            [ second_spot.id, 0 ],
            [ first_spot.id, 1 ]
          ])
        end

        it "既存の周辺スポットを別のスポットに変更できる" do
          patch "/api/v1/admin/hotels/#{hotel.id}",
                params: {
                  hotel: {
                    spot_ids: [ second_spot.id ]
                  }
                },
                as: :json

          expect(response).to have_http_status(:ok)

          expect(hotel.hotel_spots.pluck(:spot_id)).to eq(
            [ second_spot.id ]
          )

          expect(Spot.exists?(first_spot.id)).to be true
        end

        [ [], "" ].each do |value|
          it "#{value.inspect}を送信すると関連付けを全解除できる" do
            expect {
              patch "/api/v1/admin/hotels/#{hotel.id}",
                    params: {
                      hotel: {
                        spot_ids: value
                      }
                    },
                    as: :json
            }.to change(HotelSpot, :count).by(-1)
              .and change(Spot, :count).by(0)

            expect(response).to have_http_status(:ok)
            expect(hotel.hotel_spots.reload).to be_empty
          end
        end

        it "spot_idsを省略した場合は既存の関連付けを保持する" do
          patch "/api/v1/admin/hotels/#{hotel.id}",
                params: {
                  hotel: {
                    name: "変更後のホテル"
                  }
                },
                as: :json

          expect(response).to have_http_status(:ok)
          expect(hotel.reload.name).to eq("変更後のホテル")

          expect(hotel.hotel_spots.pluck(:id)).to eq(
            [ hotel_spot.id ]
          )
        end

        it "関連付け後に非公開となったスポットは保持できる" do
          first_spot.update!(published: false)

          patch "/api/v1/admin/hotels/#{hotel.id}",
                params: {
                  hotel: {
                    spot_ids: [ first_spot.id, second_spot.id ]
                  }
                },
                as: :json

          expect(response).to have_http_status(:ok)

          expect(hotel.hotel_spots.ordered.pluck(:spot_id)).to eq(
            [ first_spot.id, second_spot.id ]
          )
        end

        it "未関連の非公開スポットは追加できない" do
          patch "/api/v1/admin/hotels/#{hotel.id}",
                params: {
                  hotel: {
                    spot_ids: [ first_spot.id, unpublished_spot.id ]
                  }
                },
                as: :json

          expect(response).to have_http_status(
            :unprocessable_content
          )

          expect(hotel.hotel_spots.pluck(:id)).to eq(
            [ hotel_spot.id ]
          )
        end

        it "関連付けに失敗した場合は宿情報もロールバックする" do
          patch "/api/v1/admin/hotels/#{hotel.id}",
                params: {
                  hotel: {
                    name: "変更後のホテル",
                    spot_ids: [ second_spot.id, missing_spot_id ]
                  }
                },
                as: :json

          expect(response).to have_http_status(
            :unprocessable_content
          )

          expect(hotel.reload.name).to eq("森のホテル")

          expect(hotel.hotel_spots.pluck(:id)).to eq(
            [ hotel_spot.id ]
          )

          expect(JSON.parse(response.body)["errors"]).to include(
            a_hash_including("field" => "hotel.spot_ids")
          )
        end
     end
  end
end
