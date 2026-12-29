require 'rails_helper'
require 'tmpdir'
require 'stringio'

RSpec.describe "Dog Profiles API", type: :request do
  include ActiveJob::TestHelper

  around do |example|
    service = ActiveStorage::Blob.service

    unless Rails.env.test? &&
           service.is_a?(ActiveStorage::Service::DiskService) &&
           service.name.to_s == "test"
      raise "テスト用ストレージ以外では実行できません"
    end

    original_root = service.root

    Dir.mktmpdir("onevel-dog-profiles-test-") do |directory|
      begin
        service.root = directory
        example.run
      ensure
        service.root = original_root
      end
    end
  end

  let(:password) { "TestPassword123" }

  let(:member) do
    create_user("member@example.com", :member)
  end

  let(:other_member) do
    create_user("other@example.com", :member)
  end

  let(:admin) do
    create_user("admin@example.com", :admin)
  end

  let(:operator) do
    create_user("operator@example.com", :operator)
  end

  let(:dog_breed) do
    DogBreed.create!(
      name: "ゴールデンレトリバー",
      size: :large
    )
  end

  let(:valid_attributes) do
    {
      name: "マロ",
      dog_breed_id: dog_breed.id,
      gender: "male",
      birthday: "2020-05-01",
      weight: 28.5,
      travel_memo: "自然の中を散歩するのが好き",
      travel_notes: "食事の時間に注意"
    }
  end

  let(:base_path) { "/api/v1/dog_profiles" }

  def create_user(email, role)
    User.create!(
      name: "テストユーザー",
      email: email,
      password: password,
      password_confirmation: password,
      role: role
    )
  end

  def login(user)
    post "/api/v1/login",
         params: {
           email: user.email,
           password: password
         },
         as: :json

    expect(response).to have_http_status(:ok)
  end

  def create_dog_profile(user, **attributes)
    user.dog_profiles.create!(
      valid_attributes.merge(attributes)
    )
  end

  def json
    JSON.parse(response.body)
  end

  def profile_path(profile)
    "#{base_path}/#{profile.id}"
  end

 def upload_photo(filename, content_type)
    Rack::Test::UploadedFile.new(
      Rails.root.join("spec/fixtures/files", filename),
      content_type
    )
  end

  def attach_photo(dog_profile, filename: "valid.jpg",
                   content_type: "image/jpeg")
    path = Rails.root.join(
      "spec/fixtures/files",
      filename
    )

    dog_profile.photo.attach(
      io: StringIO.new(File.binread(path)),
      filename: filename,
      content_type: content_type
    )

    dog_profile.reload
  end

  def stored_photo_files
    Dir.glob(
      File.join(ActiveStorage::Blob.service.root, "**", "*"),
      File::FNM_DOTMATCH
    ).select { |path| File.file?(path) }
  end

  describe "認証・認可" do
    let!(:dog_profile) do
      create_dog_profile(member)
    end

    def request_all_actions(profile)
      get base_path, as: :json
      yield

      get profile_path(profile), as: :json
      yield

      post base_path,
           params: { dog_profile: valid_attributes },
           as: :json
      yield

      patch profile_path(profile),
            params: {
              dog_profile: { name: "変更後" }
            },
            as: :json
      yield

      delete profile_path(profile), as: :json
      yield

      get "#{profile_path(profile)}/photo"
      yield
    end

    it "未ログインの場合はすべての操作を拒否する" do
      expect {
        request_all_actions(dog_profile) do
          expect(response).to have_http_status(:unauthorized)
        end
      }.not_to change(DogProfile, :count)

      expect(dog_profile.reload.name).to eq("マロ")
    end

    it "管理者の場合はすべての操作を拒否する" do
      login(admin)

      expect {
        request_all_actions(dog_profile) do
          expect(response).to have_http_status(:forbidden)
        end
      }.not_to change(DogProfile, :count)

      expect(dog_profile.reload.name).to eq("マロ")
    end

    it "宿運営者の場合はすべての操作を拒否する" do
      login(operator)

      expect {
        request_all_actions(dog_profile) do
          expect(response).to have_http_status(:forbidden)
        end
      }.not_to change(DogProfile, :count)

      expect(dog_profile.reload.name).to eq("マロ")
    end

    it "他会員のプロフィールを取得・更新・削除できない" do
      login(other_member)

      get profile_path(dog_profile), as: :json

      expect(response).to have_http_status(:not_found)

      patch profile_path(dog_profile),
            params: {
              dog_profile: { name: "不正な変更" }
            },
            as: :json

      expect(response).to have_http_status(:not_found)

      expect {
        delete profile_path(dog_profile), as: :json
      }.not_to change(DogProfile, :count)

      expect(response).to have_http_status(:not_found)

      get "#{profile_path(dog_profile)}/photo"

      expect(response).to have_http_status(:not_found)

      expect(dog_profile.reload.name).to eq("マロ")
    end
  end

  describe "GET /api/v1/dog_profiles" do
    before do
      login(member)
    end

    it "自分の愛犬プロフィールのみID順で取得できる" do
      first_profile = create_dog_profile(member)
      second_profile = create_dog_profile(
        member,
        name: "ハナ"
      )

      create_dog_profile(
        other_member,
        name: "他会員の愛犬"
      )

      get base_path, as: :json

      expect(response).to have_http_status(:ok)

      expect(
        json["dog_profiles"].map { |profile| profile["id"] }
      ).to eq([ first_profile.id, second_profile.id ])
    end

    it "未登録の場合は空配列を返す" do
      get base_path, as: :json

      expect(response).to have_http_status(:ok)
      expect(json["dog_profiles"]).to eq([])
    end

    it "プロフィール情報をキャッシュさせない" do
      get base_path, as: :json

      expect(response).to have_http_status(:ok)

      expect(
        response.headers["Cache-Control"]
      ).to include("no-store")
    end
  end

  describe "GET /api/v1/dog_profiles/:id" do
    before do
      login(member)
    end

    it "自分の愛犬プロフィールの詳細を取得できる" do
      dog_profile = create_dog_profile(member)

      get profile_path(dog_profile), as: :json

      expect(response).to have_http_status(:ok)

      expect(json["dog_profile"]).to include(
        "id" => dog_profile.id,
        "name" => "マロ",
        "dog_breed_id" => dog_breed.id,
        "gender" => "male",
        "birthday" => "2020-05-01",
        "weight" => 28.5,
        "travel_memo" => valid_attributes[:travel_memo],
        "travel_notes" => valid_attributes[:travel_notes],
        "photo_url" => nil
      )

      expect(
        json["dog_profile"]["dog_breed"]
      ).to eq(
        {
          "id" => dog_breed.id,
          "name" => dog_breed.name,
          "size" => "large"
        }
      )
    end

    it "存在しないプロフィールの場合は404を返す" do
      get "#{base_path}/0", as: :json

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "POST /api/v1/dog_profiles" do
    before do
      login(member)
    end

    it "愛犬プロフィールを新規登録できる" do
      expect {
        post base_path,
             params: {
               dog_profile: valid_attributes
             },
             as: :json
      }.to change(DogProfile, :count).by(1)

      expect(response).to have_http_status(:created)

      dog_profile = DogProfile.find(
        json["dog_profile"]["id"]
      )

      expect(dog_profile.user_id).to eq(member.id)
      expect(dog_profile.name).to eq("マロ")
      expect(dog_profile.dog_breed_id).to eq(dog_breed.id)
      expect(dog_profile.photo).not_to be_attached
    end

    it "任意項目を指定せずに登録できる" do
      post base_path,
           params: {
             dog_profile: {
               name: "マロ",
               dog_breed_id: dog_breed.id,
               birthday: "2020-05-01"
             }
           },
           as: :json

      expect(response).to have_http_status(:created)

      expect(json["dog_profile"]).to include(
        "gender" => nil,
        "weight" => nil,
        "travel_memo" => nil,
        "travel_notes" => nil,
        "photo_url" => nil
      )
    end

    it "入力エラーの場合は登録せず422を返す" do
      expect {
        post base_path,
             params: {
               dog_profile: valid_attributes.merge(name: "")
             },
             as: :json
      }.not_to change(DogProfile, :count)

      expect(response).to have_http_status(:unprocessable_content)

      expect(json["errors"]).to include(
        a_hash_including("field" => "name")
      )
    end

    it "3頭目まで登録できる" do
      2.times do
        create_dog_profile(member)
      end

      expect {
        post base_path,
             params: {
               dog_profile: valid_attributes
             },
             as: :json
      }.to change { member.dog_profiles.count }.by(1)

      expect(response).to have_http_status(:created)
      expect(member.dog_profiles.count).to eq(3)
    end

    it "4頭目は登録できない" do
      3.times do
        create_dog_profile(member)
      end

      expect {
        post base_path,
             params: {
               dog_profile: valid_attributes
             },
             as: :json
      }.not_to change(DogProfile, :count)

      expect(response).to have_http_status(:unprocessable_content)

      expect(json["errors"]).to include(
        a_hash_including("field" => "base")
      )
    end

    it "他会員の登録頭数に影響されない" do
      3.times do
        create_dog_profile(other_member)
      end

      post base_path,
           params: {
             dog_profile: valid_attributes
           },
           as: :json

      expect(response).to have_http_status(:created)
      expect(member.dog_profiles.count).to eq(1)
      expect(other_member.dog_profiles.count).to eq(3)
    end

    it "user_idを指定しても他会員のプロフィールを登録できない" do
      post base_path,
           params: {
             dog_profile: valid_attributes.merge(
               user_id: other_member.id
             )
           },
           as: :json

      expect(response).to have_http_status(:created)

      dog_profile = DogProfile.find(
        json["dog_profile"]["id"]
      )

      expect(dog_profile.user_id).to eq(member.id)
      expect(other_member.dog_profiles.count).to eq(0)
    end

    it "プロフィールのパラメータがない場合は400を返す" do
      expect {
        post base_path, params: {}, as: :json
      }.not_to change(DogProfile, :count)

      expect(response).to have_http_status(:bad_request)
    end

    [
      [ "配列", [ "マロ" ] ],
      [ "オブジェクト", { value: "マロ" } ]
    ].each do |label, value|
      it "名前に#{label}を指定した場合は400を返す" do
        expect {
          post base_path,
               params: {
                 dog_profile: valid_attributes.merge(
                   name: value
                 )
               },
               as: :json
        }.not_to change(DogProfile, :count)

        expect(response).to have_http_status(:bad_request)
      end
    end
  end

  describe "PATCH /api/v1/dog_profiles/:id" do
    let!(:dog_profile) do
      create_dog_profile(member)
    end

    before do
      login(member)
    end

    it "愛犬プロフィールを部分更新できる" do
      patch profile_path(dog_profile),
            params: {
              dog_profile: {
                name: "マロくん",
                weight: 30.2
              }
            },
            as: :json

      expect(response).to have_http_status(:ok)

      dog_profile.reload

      expect(dog_profile.name).to eq("マロくん")
      expect(dog_profile.weight).to eq(30.2)
      expect(dog_profile.dog_breed_id).to eq(dog_breed.id)
      expect(dog_profile.gender).to eq("male")
      expect(dog_profile.birthday).to eq(Date.new(2020, 5, 1))
    end

    it "任意項目を空にできる" do
      patch profile_path(dog_profile),
            params: {
              dog_profile: {
                gender: nil,
                weight: nil,
                travel_memo: nil,
                travel_notes: nil
              }
            },
            as: :json

      expect(response).to have_http_status(:ok)

      dog_profile.reload

      expect(dog_profile.gender).to be_nil
      expect(dog_profile.weight).to be_nil
      expect(dog_profile.travel_memo).to be_nil
      expect(dog_profile.travel_notes).to be_nil
    end

    it "3頭登録済みでも既存プロフィールを更新できる" do
      2.times do
        create_dog_profile(member)
      end

      patch profile_path(dog_profile),
            params: {
              dog_profile: { name: "変更後" }
            },
            as: :json

      expect(response).to have_http_status(:ok)
      expect(dog_profile.reload.name).to eq("変更後")
      expect(member.dog_profiles.count).to eq(3)
    end

    it "更新に失敗した場合は既存データを維持する" do
      patch profile_path(dog_profile),
            params: {
              dog_profile: {
                name: "",
                weight: 30
              }
            },
            as: :json

      expect(response).to have_http_status(:unprocessable_content)

      dog_profile.reload

      expect(dog_profile.name).to eq("マロ")
      expect(dog_profile.weight).to eq(28.5)
    end

    it "user_idを指定しても所有者を変更できない" do
      patch profile_path(dog_profile),
            params: {
              dog_profile: {
                name: "変更後",
                user_id: other_member.id
              }
            },
            as: :json

      expect(response).to have_http_status(:ok)

      dog_profile.reload

      expect(dog_profile.user_id).to eq(member.id)
      expect(dog_profile.name).to eq("変更後")
    end
  end

  describe "DELETE /api/v1/dog_profiles/:id" do
    let!(:dog_profile) do
      create_dog_profile(member)
    end

    before do
      login(member)
    end

    it "自分の愛犬プロフィールを削除できる" do
      expect {
        delete profile_path(dog_profile), as: :json
      }.to change(DogProfile, :count).by(-1)

      expect(response).to have_http_status(:ok)

      expect(
        DogProfile.exists?(dog_profile.id)
      ).to be false
    end

    it "他の愛犬プロフィールやマスターデータに影響しない" do
      another_profile = create_dog_profile(member)
      other_profile = create_dog_profile(other_member)

      delete profile_path(dog_profile), as: :json

      expect(response).to have_http_status(:ok)

      expect(DogProfile.exists?(another_profile.id)).to be true
      expect(DogProfile.exists?(other_profile.id)).to be true
      expect(DogBreed.exists?(dog_breed.id)).to be true
      expect(User.exists?(member.id)).to be true
    end

    it "削除後に新しい愛犬プロフィールを登録できる" do
      2.times do
        create_dog_profile(member)
      end

      delete profile_path(dog_profile), as: :json

      expect(response).to have_http_status(:ok)

      post base_path,
           params: {
             dog_profile: valid_attributes
           },
           as: :json

      expect(response).to have_http_status(:created)
      expect(member.dog_profiles.count).to eq(3)
    end

    it "存在しないプロフィールの場合は404を返す" do
      expect {
        delete "#{base_path}/0", as: :json
      }.not_to change(DogProfile, :count)

      expect(response).to have_http_status(:not_found)
    end
  end

    describe "写真付き愛犬プロフィールの新規登録" do
    before do
      login(member)
    end

    [
      [ "valid.jpg", "image/jpeg" ],
      [ "valid.png", "image/png" ],
      [ "valid.webp", "image/webp" ]
    ].each do |filename, content_type|
      it "#{content_type}形式の写真を登録できる" do
        expect {
          post base_path,
               params: {
                 dog_profile: valid_attributes.merge(
                   photo: upload_photo(
                     filename,
                     content_type
                   )
                 )
               }
        }.to change(DogProfile, :count).by(1)
          .and change(ActiveStorage::Blob, :count).by(1)
          .and change(ActiveStorage::Attachment, :count).by(1)

        expect(response).to have_http_status(:created)

        dog_profile = DogProfile.find(
          json["dog_profile"]["id"]
        )

        expect(dog_profile.photo).to be_attached
        expect(dog_profile.photo.content_type).to eq(content_type)
        expect(dog_profile.photo.filename.to_s).to eq(filename)

        blob = dog_profile.photo.blob

        expect(blob.service.exist?(blob.key)).to be true

        expect(blob.download).to eq(
          File.binread(
            Rails.root.join("spec/fixtures/files", filename)
          )
        )

        expect(json["dog_profile"]["photo_url"]).to eq(
          "#{profile_path(dog_profile)}/photo"
        )
      end
    end
  end

    describe "愛犬プロフィールの写真更新" do
    let!(:dog_profile) do
      create_dog_profile(member)
    end

    before do
      login(member)
    end

    it "写真未登録のプロフィールに写真を追加できる" do
      expect {
        patch profile_path(dog_profile),
              params: {
                dog_profile: {
                  photo: upload_photo(
                    "valid.jpg",
                    "image/jpeg"
                  )
                }
              }
      }.to change(ActiveStorage::Blob, :count).by(1)
        .and change(ActiveStorage::Attachment, :count).by(1)

      expect(response).to have_http_status(:ok)

      dog_profile.reload

      expect(dog_profile.photo).to be_attached
      expect(dog_profile.name).to eq("マロ")

      expect(json["dog_profile"]["photo_url"]).to eq(
        "#{profile_path(dog_profile)}/photo"
      )
    end

    it "写真を差し替えると旧写真が削除される" do
      attach_photo(dog_profile)

      old_blob = dog_profile.photo.blob
      old_blob_id = old_blob.id
      old_key = old_blob.key
      service = old_blob.service

      expect(service.exist?(old_key)).to be true

      perform_enqueued_jobs(
        only: ActiveStorage::PurgeJob
      ) do
        patch profile_path(dog_profile),
              params: {
                dog_profile: {
                  photo: upload_photo(
                    "valid.png",
                    "image/png"
                  )
                }
              }
      end

      expect(response).to have_http_status(:ok)

      dog_profile.reload

      expect(dog_profile.photo).to be_attached
      expect(dog_profile.photo.content_type).to eq("image/png")
      expect(dog_profile.photo.blob.id).not_to eq(old_blob_id)

      expect(
        ActiveStorage::Blob.exists?(old_blob_id)
      ).to be false

      expect(service.exist?(old_key)).to be false

      new_blob = dog_profile.photo.blob

      expect(
        new_blob.service.exist?(new_blob.key)
      ).to be true
    end

    it "プロフィールを維持したまま写真のみ削除できる" do
      attach_photo(dog_profile)

      blob = dog_profile.photo.blob
      blob_id = blob.id
      key = blob.key
      service = blob.service

      perform_enqueued_jobs(
        only: ActiveStorage::PurgeJob
      ) do
        expect {
          patch profile_path(dog_profile),
                params: {
                  dog_profile: {
                    remove_photo: true
                  }
                },
                as: :json
        }.not_to change(DogProfile, :count)
      end

      expect(response).to have_http_status(:ok)

      dog_profile.reload

      expect(dog_profile.photo).not_to be_attached
      expect(dog_profile.name).to eq("マロ")
      expect(json["dog_profile"]["photo_url"]).to be_nil

      expect(
        ActiveStorage::Blob.exists?(blob_id)
      ).to be false

      expect(service.exist?(key)).to be false
    end

    it "写真を指定しない更新では既存写真を維持する" do
      attach_photo(dog_profile)

      blob_id = dog_profile.photo.blob.id

      patch profile_path(dog_profile),
            params: {
              dog_profile: {
                name: "マロくん"
              }
            },
            as: :json

      expect(response).to have_http_status(:ok)

      dog_profile.reload

      expect(dog_profile.name).to eq("マロくん")
      expect(dog_profile.photo).to be_attached
      expect(dog_profile.photo.blob.id).to eq(blob_id)
    end

    it "remove_photoがfalseの場合は既存写真を維持する" do
      attach_photo(dog_profile)

      blob_id = dog_profile.photo.blob.id

      patch profile_path(dog_profile),
            params: {
              dog_profile: {
                remove_photo: false
              }
            },
            as: :json

      expect(response).to have_http_status(:ok)

      dog_profile.reload

      expect(dog_profile.photo).to be_attached
      expect(dog_profile.photo.blob.id).to eq(blob_id)
    end
  end

    describe "愛犬プロフィール削除時の写真削除" do
    before do
      login(member)
    end

    it "プロフィール削除時に関連する写真も削除される" do
      dog_profile = create_dog_profile(member)

      attach_photo(dog_profile)

      attachment_id = dog_profile.photo.attachment.id
      blob = dog_profile.photo.blob
      blob_id = blob.id
      key = blob.key
      service = blob.service

      expect(service.exist?(key)).to be true

      perform_enqueued_jobs(
        only: ActiveStorage::PurgeJob
      ) do
        expect {
          delete profile_path(dog_profile), as: :json
        }.to change(DogProfile, :count).by(-1)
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
  end

    describe "不正な愛犬写真の登録" do
    before do
      login(member)
    end

    [
      [
        "非対応形式",
        "invalid.txt",
        "text/plain",
        "JPEG・PNG・WebP形式で登録してください"
      ],
      [
        "偽装画像",
        "fake.jpg",
        "image/jpeg",
        "JPEG・PNG・WebP形式で登録してください"
      ],
      [
        "破損画像",
        "corrupted.jpg",
        "image/jpeg",
        "正常な画像ファイルを添付してください"
      ],
      [
        "4000万画素超過",
        "oversized_pixels.png",
        "image/png",
        "画像は4000万画素以下にしてください"
      ]
    ].each do |label, filename, content_type, message|
      it "#{label}の写真を登録できない" do
        expect {
          post base_path,
               params: {
                 dog_profile: valid_attributes.merge(
                   photo: upload_photo(
                     filename,
                     content_type
                   )
                 )
               }
        }.to change(DogProfile, :count).by(0)
          .and change(ActiveStorage::Blob, :count).by(0)
          .and change(ActiveStorage::Attachment, :count).by(0)

        expect(response).to have_http_status(
          :unprocessable_content
        )

        expect(json["errors"]).to include(
          a_hash_including(
            "field" => "photo",
            "message" => message
          )
        )

        expect(stored_photo_files).to be_empty
      end
    end

    it "5MBを超える写真を登録できない" do
      Tempfile.create([ "oversized-photo", ".jpg" ]) do |file|
        file.binmode

        file.write(
          File.binread(
            Rails.root.join("spec/fixtures/files/valid.jpg")
          )
        )

        file.truncate(DogProfile::MAX_FILE_SIZE + 1)
        file.flush

        oversized_photo = Rack::Test::UploadedFile.new(
          file.path,
          "image/jpeg"
        )

        expect {
          post base_path,
               params: {
                 dog_profile: valid_attributes.merge(
                   photo: oversized_photo
                 )
               }
        }.to change(DogProfile, :count).by(0)
          .and change(ActiveStorage::Blob, :count).by(0)
          .and change(ActiveStorage::Attachment, :count).by(0)

        expect(response).to have_http_status(
          :unprocessable_content
        )

        expect(json["errors"]).to include(
          a_hash_including(
            "field" => "photo",
            "message" => "ファイル容量は5MB以下にしてください"
          )
        )

        expect(stored_photo_files).to be_empty
      end
    end
  end

    describe "不正な写真操作パラメータ" do
    before do
      login(member)
    end

    it "新規登録時に写真削除を指定できない" do
      expect {
        post base_path,
             params: {
               dog_profile: valid_attributes.merge(
                 remove_photo: true
               )
             },
             as: :json
      }.not_to change(DogProfile, :count)

      expect(response).to have_http_status(
        :unprocessable_content
      )

      expect(json["errors"]).to include(
        a_hash_including(
          "field" => "photo",
          "message" => "新規登録時に写真の削除は指定できません"
        )
      )
    end

    it "写真の差し替えと削除を同時に指定できない" do
      dog_profile = create_dog_profile(member)

      attach_photo(dog_profile)

      old_blob_id = dog_profile.photo.blob.id

      expect {
        patch profile_path(dog_profile),
              params: {
                dog_profile: {
                  photo: upload_photo(
                    "valid.png",
                    "image/png"
                  ),
                  remove_photo: "true"
                }
              }
      }.to change(ActiveStorage::Blob, :count).by(0)
        .and change(ActiveStorage::Attachment, :count).by(0)

      expect(response).to have_http_status(
        :unprocessable_content
      )

      expect(json["errors"]).to include(
        a_hash_including(
          "field" => "photo",
          "message" => "写真の登録と削除を同時に指定することはできません"
        )
      )

      expect(
        dog_profile.reload.photo.blob.id
      ).to eq(old_blob_id)
    end

    [ "invalid", 1, nil ].each do |value|
      it "remove_photoに#{value.inspect}を指定できない" do
        dog_profile = create_dog_profile(member)

        attach_photo(dog_profile)

        old_blob_id = dog_profile.photo.blob.id

        patch profile_path(dog_profile),
              params: {
                dog_profile: {
                  remove_photo: value
                }
              },
              as: :json

        expect(response).to have_http_status(:bad_request)

        expect(
          dog_profile.reload.photo.blob.id
        ).to eq(old_blob_id)
      end
    end

    it "他会員の署名付きBlob IDを写真として登録できない" do
      other_profile = create_dog_profile(other_member)

      attach_photo(other_profile)

      signed_id = other_profile.photo.blob.signed_id

      expect {
        post base_path,
             params: {
               dog_profile: valid_attributes.merge(
                 photo: signed_id
               )
             },
             as: :json
      }.to change(DogProfile, :count).by(0)
        .and change(ActiveStorage::Blob, :count).by(0)
        .and change(ActiveStorage::Attachment, :count).by(0)

      expect(response).to have_http_status(
        :unprocessable_content
      )

      expect(json["errors"]).to include(
        a_hash_including(
          "field" => "photo",
          "message" => "画像ファイルを添付してください"
        )
      )

      expect(other_profile.reload.photo).to be_attached
    end
  end

    describe "GET /api/v1/dog_profiles/:id/photo" do
    let!(:dog_profile) do
      create_dog_profile(member)
    end

    it "本人は登録済みの写真を取得できる" do
      attach_photo(dog_profile)

      login(member)

      get "#{profile_path(dog_profile)}/photo"

      expect(response).to have_http_status(:ok)

      expect(response.media_type).to eq("image/jpeg")

      expect(response.body.b).to eq(
        File.binread(
          Rails.root.join("spec/fixtures/files/valid.jpg")
        )
      )

      expect(
        response.headers["Content-Disposition"]
      ).to include("inline")

      expect(
        response.headers["Cache-Control"]
      ).to include("no-store")

      expect(
        response.headers["X-Content-Type-Options"]
      ).to eq("nosniff")
    end

    it "他会員は登録済みの写真を取得できない" do
      attach_photo(dog_profile)

      login(other_member)

      get "#{profile_path(dog_profile)}/photo"

      expect(response).to have_http_status(:not_found)
      expect(response.media_type).to eq("application/json")
    end

    it "未ログインの場合は登録済みの写真を取得できない" do
      attach_photo(dog_profile)

      get "#{profile_path(dog_profile)}/photo"

      expect(response).to have_http_status(:unauthorized)
      expect(response.media_type).to eq("application/json")
    end

    it "写真が未登録の場合は404を返す" do
      login(member)

      get "#{profile_path(dog_profile)}/photo"

      expect(response).to have_http_status(:not_found)

      expect(json["error"]).to eq(
        "愛犬写真が見つかりません"
      )
    end

    it "ストレージ上の実ファイルが存在しない場合は404を返す" do
      attach_photo(dog_profile)

      blob = dog_profile.photo.blob

      blob.service.delete(blob.key)

      expect(blob.service.exist?(blob.key)).to be false

      login(member)

      get "#{profile_path(dog_profile)}/photo"

      expect(response).to have_http_status(:not_found)

      expect(json["error"]).to eq(
        "愛犬写真が見つかりません"
      )
    end
  end

    describe "愛犬写真のストレージ障害" do
    let(:storage_service) do
      ActiveStorage::Blob.service
    end

    before do
      login(member)
    end

    it "新規登録時に写真保存が失敗した場合はデータを残さない" do
      allow(storage_service).to receive(:upload)
        .and_raise(Errno::EIO)

      expect {
        post base_path,
             params: {
               dog_profile: valid_attributes.merge(
                 photo: upload_photo(
                   "valid.jpg",
                   "image/jpeg"
                 )
               )
             }
      }.to change(DogProfile, :count).by(0)
        .and change(ActiveStorage::Blob, :count).by(0)
        .and change(ActiveStorage::Attachment, :count).by(0)

      expect(response).to have_http_status(
        :service_unavailable
      )

      expect(json["errors"]).to include(
        a_hash_including(
          "field" => "photo",
          "message" => "写真の保存に失敗しました。時間をおいて再度お試しください"
        )
      )

      expect(stored_photo_files).to be_empty
    end

    it "写真差し替えに失敗した場合は既存データを維持する" do
      dog_profile = create_dog_profile(member)

      attach_photo(dog_profile)

      old_blob = dog_profile.photo.blob
      old_blob_id = old_blob.id
      old_key = old_blob.key
      old_content = old_blob.download
      old_files = stored_photo_files

      allow(storage_service).to receive(:upload)
        .and_raise(Errno::EIO)

      expect {
        patch profile_path(dog_profile),
              params: {
                dog_profile: {
                  name: "変更後の名前",
                  weight: 30,
                  photo: upload_photo(
                    "valid.png",
                    "image/png"
                  )
                }
              }
      }.to change(ActiveStorage::Blob, :count).by(0)
        .and change(ActiveStorage::Attachment, :count).by(0)

      expect(response).to have_http_status(
        :service_unavailable
      )

      dog_profile.reload

      expect(dog_profile.name).to eq("マロ")
      expect(dog_profile.weight).to eq(28.5)
      expect(dog_profile.photo).to be_attached
      expect(dog_profile.photo.blob.id).to eq(old_blob_id)

      expect(storage_service.exist?(old_key)).to be true
      expect(dog_profile.photo.blob.download).to eq(old_content)

      expect(stored_photo_files).to match_array(old_files)
    end

    it "ファイル保存後に障害が発生しても不要なファイルを残さない" do
      allow(storage_service).to receive(:upload)
        .and_wrap_original do |original, *args, **kwargs|
          original.call(*args, **kwargs)

          raise Errno::EIO
        end

      expect {
        post base_path,
             params: {
               dog_profile: valid_attributes.merge(
                 photo: upload_photo(
                   "valid.jpg",
                   "image/jpeg"
                 )
               )
             }
      }.to change(DogProfile, :count).by(0)
        .and change(ActiveStorage::Blob, :count).by(0)
        .and change(ActiveStorage::Attachment, :count).by(0)

      expect(response).to have_http_status(
        :service_unavailable
      )

      expect(stored_photo_files).to be_empty
    end
  end

    describe "愛犬写真更新時のデータ整合性" do
    let!(:dog_profile) do
      create_dog_profile(member)
    end

    before do
      login(member)
      attach_photo(dog_profile)
    end

    it "写真差し替え時に入力エラーがある場合は既存データを維持する" do
      old_blob = dog_profile.photo.blob
      old_blob_id = old_blob.id
      old_key = old_blob.key
      old_content = old_blob.download
      old_files = stored_photo_files

      expect {
        patch profile_path(dog_profile),
              params: {
                dog_profile: {
                  name: "",
                  weight: 30,
                  photo: upload_photo(
                    "valid.png",
                    "image/png"
                  )
                }
              }
      }.to change(DogProfile, :count).by(0)
        .and change(ActiveStorage::Blob, :count).by(0)
        .and change(ActiveStorage::Attachment, :count).by(0)

      expect(response).to have_http_status(
        :unprocessable_content
      )

      expect(json["errors"]).to include(
        a_hash_including(
          "field" => "name"
        )
      )

      dog_profile.reload

      expect(dog_profile.name).to eq("マロ")
      expect(dog_profile.weight).to eq(28.5)
      expect(dog_profile.photo).to be_attached
      expect(dog_profile.photo.blob.id).to eq(old_blob_id)

      expect(old_blob.service.exist?(old_key)).to be true
      expect(dog_profile.photo.blob.download).to eq(old_content)

      expect(stored_photo_files).to match_array(old_files)
    end

    it "写真削除時に入力エラーがある場合は既存写真を維持する" do
      old_blob = dog_profile.photo.blob
      old_blob_id = old_blob.id
      old_key = old_blob.key
      old_files = stored_photo_files

      perform_enqueued_jobs(
        only: ActiveStorage::PurgeJob
      ) do
        expect {
          patch profile_path(dog_profile),
                params: {
                  dog_profile: {
                    name: "",
                    remove_photo: true
                  }
                },
                as: :json
        }.to change(ActiveStorage::Blob, :count).by(0)
          .and change(ActiveStorage::Attachment, :count).by(0)
      end

      expect(response).to have_http_status(
        :unprocessable_content
      )

      expect(json["errors"]).to include(
        a_hash_including(
          "field" => "name"
        )
      )

      dog_profile.reload

      expect(dog_profile.name).to eq("マロ")
      expect(dog_profile.photo).to be_attached
      expect(dog_profile.photo.blob.id).to eq(old_blob_id)

      expect(old_blob.service.exist?(old_key)).to be true

      expect(stored_photo_files).to match_array(old_files)
    end
  end
end
