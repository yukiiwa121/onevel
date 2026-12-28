require 'rails_helper'
require 'tmpdir'
require 'tempfile'

RSpec.describe DogProfile, type: :model do
  around do |example|
    service = ActiveStorage::Blob.service

    unless Rails.env.test? &&
           service.is_a?(ActiveStorage::Service::DiskService) &&
           service.name.to_s == "test"
      raise "テスト用ストレージ以外では実行できません"
    end

    original_root = service.root

    Dir.mktmpdir("onevel-dog-profile-test-") do |directory|
      begin
        service.root = directory
        example.run
      ensure
        service.root = original_root
      end
    end
  end

  let(:user) do
    User.create!(
      name: "テストユーザー",
      email: "dog-profile@example.com",
      password: "TestPassword123"
    )
  end

  let(:dog_breed) do
    DogBreed.create!(
      name: "ゴールデンレトリバー",
      size: :large
    )
  end

  let(:dog_profile) do
    build_dog_profile
  end

  def build_dog_profile(**attributes)
    DogProfile.new(
      {
        user: user,
        dog_breed: dog_breed,
        name: "まろ",
        birthday: Date.current.years_ago(3)
      }.merge(attributes)
    )
  end

  def create_dog_profile(**attributes)
    build_dog_profile(**attributes).tap(&:save!)
  end

  def attach_photo(record, filename:, content_type:)
    path = Rails.root.join(
      "spec/fixtures/files",
      filename
    )

    record.photo.attach(
      io: StringIO.new(File.binread(path)),
      filename: filename,
      content_type: content_type
    )
  end

  describe "基本バリデーション" do
    it "必須項目のみで愛犬プロフィールを登録できる" do
      expect(dog_profile).to be_valid

      dog_profile.save!

      expect(dog_profile.reload).to be_persisted
      expect(dog_profile.user).to eq(user)
      expect(dog_profile.dog_breed).to eq(dog_breed)
    end

    it "会員が未指定の場合は無効である" do
      dog_profile.user = nil

      expect(dog_profile).not_to be_valid
      expect(dog_profile.errors[:user]).not_to be_empty
    end

    it "犬種が未指定の場合は無効である" do
      dog_profile.dog_breed = nil

      expect(dog_profile).not_to be_valid
      expect(dog_profile.errors[:dog_breed]).not_to be_empty
    end
  end

  describe "名前のバリデーション" do
    [ nil, "", "   " ].each do |value|
      it "名前が#{value.inspect}の場合は無効である" do
        dog_profile.name = value

        expect(dog_profile).not_to be_valid
        expect(dog_profile.errors[:name]).not_to be_empty
      end
    end

    it "名前が50文字の場合は保存できる" do
      dog_profile.name = "あ" * 50

      dog_profile.save!

      expect(dog_profile.reload.name.length).to eq(50)
    end

    it "名前が51文字の場合は無効である" do
      dog_profile.name = "あ" * 51

      expect(dog_profile).not_to be_valid
      expect(dog_profile.errors[:name]).not_to be_empty
    end

    it "同じ会員が同じ名前の愛犬を登録できる" do
      create_dog_profile(name: "まろ")

      expect {
        create_dog_profile(name: "まろ")
      }.to change(DogProfile, :count).by(1)
    end
  end

  describe "性別のバリデーション" do
    %w[male female].each do |gender|
      it "#{gender}を指定して保存できる" do
        dog_profile.gender = gender

        dog_profile.save!

        expect(dog_profile.reload.gender).to eq(gender)
      end
    end

    it "性別が未指定でも保存できる" do
      dog_profile.gender = nil

      dog_profile.save!

      expect(dog_profile.reload.gender).to be_nil
    end

    it "存在しない性別を指定した場合は無効である" do
      dog_profile.gender = :invalid

      expect(dog_profile).not_to be_valid
      expect(dog_profile.errors[:gender]).not_to be_empty
    end
  end

  describe "誕生日のバリデーション" do
    it "誕生日が未指定の場合は無効である" do
      dog_profile.birthday = nil

      expect(dog_profile).not_to be_valid
      expect(dog_profile.errors[:birthday]).not_to be_empty
    end

    it "過去の日付を指定して保存できる" do
      dog_profile.birthday = Date.current.yesterday

      dog_profile.save!

      expect(dog_profile.reload.birthday).to eq(
        Date.current.yesterday
      )
    end

    it "当日の日付を指定して保存できる" do
      dog_profile.birthday = Date.current

      dog_profile.save!

      expect(dog_profile.reload.birthday).to eq(
        Date.current
      )
    end

    it "未来の日付を指定した場合は無効である" do
      dog_profile.birthday = Date.current.tomorrow

      expect(dog_profile).not_to be_valid
      expect(dog_profile.errors[:birthday]).to include(
        "は未来の日付を指定できません"
      )
    end
  end

  describe "体重のバリデーション" do
    [ nil, 12.34, 999.99 ].each do |value|
      it "体重が#{value.inspect}の場合は保存できる" do
        dog_profile.weight = value

        dog_profile.save!

        expect(dog_profile.reload.weight).to eq(
          value.nil? ? nil : BigDecimal(value.to_s)
        )
      end
    end

    [ 0, -1, "invalid", 1000 ].each do |value|
      it "体重が#{value.inspect}の場合は無効である" do
        dog_profile.weight = value

        expect(dog_profile).not_to be_valid
        expect(dog_profile.errors[:weight]).not_to be_empty
      end
    end
  end

  describe "旅行メモのバリデーション" do
    [ :travel_memo, :travel_notes ].each do |attribute|
      it "#{attribute}が未指定でも保存できる" do
        dog_profile.public_send("#{attribute}=", nil)

        dog_profile.save!

        expect(
          dog_profile.reload.public_send(attribute)
        ).to be_nil
      end

      it "#{attribute}が1000文字の場合は保存できる" do
        dog_profile.public_send(
          "#{attribute}=",
          "あ" * 1000
        )

        dog_profile.save!

        expect(
          dog_profile.reload.public_send(attribute).length
        ).to eq(1000)
      end

      it "#{attribute}が1001文字の場合は無効である" do
        dog_profile.public_send(
          "#{attribute}=",
          "あ" * 1001
        )

        expect(dog_profile).not_to be_valid
        expect(dog_profile.errors[attribute]).not_to be_empty
      end
    end
  end

  describe "愛犬プロフィールの登録頭数制限" do
    it "1会員につき3頭まで登録できる" do
      2.times do
        create_dog_profile
      end

      expect {
        create_dog_profile
      }.to change(DogProfile, :count).by(1)

      expect(user.dog_profiles.count).to eq(3)
    end

    it "4頭目の愛犬は登録できない" do
      3.times do
        create_dog_profile
      end

      expect(dog_profile).not_to be_valid
      expect(dog_profile.errors[:base]).to include(
        "愛犬プロフィールは最大3頭まで登録できます"
      )

      expect {
        expect(dog_profile.save).to be false
      }.not_to change(DogProfile, :count)

      expect(user.dog_profiles.count).to eq(3)
    end

    it "3頭登録済みでも既存プロフィールを編集できる" do
      records = Array.new(3) do
        create_dog_profile
      end

      record = records.first

      expect {
        record.update!(name: "更新後の名前")
      }.not_to change(DogProfile, :count)

      expect(record.reload.name).to eq("更新後の名前")
      expect(user.dog_profiles.count).to eq(3)
    end

    it "別会員の登録頭数には影響されない" do
      3.times do
        create_dog_profile
      end

      another_user = User.create!(
        name: "別のユーザー",
        email: "another-dog-profile@example.com",
        password: "TestPassword123"
      )

      expect {
        create_dog_profile(user: another_user)
      }.to change(DogProfile, :count).by(1)

      expect(user.dog_profiles.count).to eq(3)
      expect(another_user.dog_profiles.count).to eq(1)
    end

    it "3頭登録後に1頭削除すると再登録できる" do
      records = Array.new(3) do
        create_dog_profile
      end

      records.first.destroy!

      expect {
        create_dog_profile
      }.to change(DogProfile, :count).by(1)

      expect(user.dog_profiles.count).to eq(3)
    end
  end

  describe "愛犬写真のバリデーション" do
    it "写真が未添付でも登録できる" do
      dog_profile.save!

      expect(dog_profile.reload.photo).not_to be_attached
    end

    {
      "valid.jpg" => "image/jpeg",
      "valid.png" => "image/png",
      "valid.webp" => "image/webp"
    }.each do |filename, content_type|
      it "#{content_type}形式の写真を保存できる" do
        attach_photo(
          dog_profile,
          filename: filename,
          content_type: content_type
        )

        dog_profile.save!

        expect(dog_profile.reload.photo).to be_attached
        expect(dog_profile.photo.content_type).to eq(
          content_type
        )
      end
    end

    it "許可されていないファイル形式は無効である" do
      attach_photo(
        dog_profile,
        filename: "invalid.txt",
        content_type: "text/plain"
      )

      expect(dog_profile).not_to be_valid
      expect(dog_profile.errors[:photo]).to include(
        "JPEG・PNG・WebP形式で登録してください"
      )
    end

    [
      [ 5_242_880, true ],
      [ 5_242_881, false ]
    ].each do |byte_size, expected|
      it "#{byte_size}バイトの写真の有効性は#{expected}である" do
        Tempfile.create([ "dog-profile-size", ".jpg" ]) do |file|
          file.binmode

          file.write(
            File.binread(
              Rails.root.join(
                "spec/fixtures/files/valid.jpg"
              )
            )
          )

          file.truncate(byte_size)
          file.rewind

          dog_profile.photo.attach(
            io: file,
            filename: "size-test.jpg",
            content_type: "image/jpeg"
          )

          expect(dog_profile.photo.byte_size).to eq(
            byte_size
          )

          expect(dog_profile.valid?).to eq(expected)

          unless expected
            expect(dog_profile.errors[:photo]).to include(
              "ファイル容量は5MB以下にしてください"
            )
          end
        end
      end
    end
  end

  describe "関連データの削除" do
    it "会員を削除すると関連する愛犬プロフィールも削除される" do
      first_profile = create_dog_profile
      second_profile = create_dog_profile

      expect {
        user.destroy!
      }.to change(DogProfile, :count).by(-2)
        .and change(DogBreed, :count).by(0)

      expect(
        DogProfile.exists?(first_profile.id)
      ).to be false

      expect(
        DogProfile.exists?(second_profile.id)
      ).to be false

      expect(DogBreed.exists?(dog_breed.id)).to be true
    end

    it "愛犬プロフィールで使用中の犬種は削除できない" do
      record = create_dog_profile

      expect {
        expect(dog_breed.destroy).to be false
      }.not_to change(DogBreed, :count)

      expect(dog_breed.errors[:base]).not_to be_empty
      expect(DogBreed.exists?(dog_breed.id)).to be true
      expect(DogProfile.exists?(record.id)).to be true
    end
  end
end
