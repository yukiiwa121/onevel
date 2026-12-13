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
            experience_id: -1,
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
            dog_breed_id: -1,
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

      [0, -1, 1.5].each do |invalid_max_dogs|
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
      ["invalid", "abc", "1", "0"].each do |invalid_accepted|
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
  end
end