require 'rails_helper'
require 'tmpdir'

RSpec.describe Experience, type: :model do
  let(:experience) do
    Experience.new(
      name: "ドッグラン・アジリティ",
      slug: "dog-run"
    )
  end

  describe "バリデーション" do
    it "正常な体験カテゴリーデータは有効である" do
      expect(experience).to be_valid
    end

    it "カテゴリー名が空欄の場合は無効である" do
      experience.name = ""

      expect(experience).not_to be_valid
      expect(experience.errors[:name]).to include(
        "can't be blank"
      )
    end

    it "カテゴリー名が重複している場合は無効である" do
      experience.save!

      duplicate = Experience.new(
        name: experience.name,
        slug: "another-experience"
      )

      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:name]).to include(
        "has already been taken"
      )
    end

    it "slugが空欄の場合は無効である" do
      experience.slug = ""

      expect(experience).not_to be_valid
      expect(experience.errors[:slug]).to include(
        "can't be blank"
      )
    end

    it "slugが重複している場合は無効である" do
      experience.save!

      duplicate = Experience.new(
        name: "別の体験カテゴリー",
        slug: experience.slug
      )

      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:slug]).to include(
        "has already been taken"
      )
    end
  end

  describe "slugの形式" do
    valid_slugs = [
      "water",
      "dog-run",
      "dog-run-agility",
      "dog-run2",
      "123"
    ]

    valid_slugs.each do |slug|
      it "#{slug.inspect}は有効である" do
        experience.slug = slug

        expect(experience).to be_valid
      end
    end

    invalid_slugs = [
      "Dog-Run",
      "DOG-RUN",
      "dog_run",
      "dog run",
      "-dog-run",
      "dog-run-",
      "dog--run",
      "ドッグラン",
      "dog/run",
      "dog-run\n"
    ]

    invalid_slugs.each do |slug|
      it "#{slug.inspect}は無効である" do
        experience.slug = slug

        expect(experience).not_to be_valid
        expect(experience.errors[:slug]).to include(
          "is invalid"
        )
      end
    end
  end

  describe "宿との関連付け" do
    let!(:saved_experience) do
      experience.tap(&:save!)
    end

    let(:prefecture) do
      Prefecture.create!(
        name: "東京都",
        region: :kanto
      )
    end

    let(:hotel) do
      Hotel.create!(
        prefecture: prefecture,
        name: "テストホテル",
        address: "東京都新宿区",
        accepts_small_dogs: true,
        published: false
      )
    end

    let(:hotel_experience) do
      HotelExperience.create!(
        hotel: hotel,
        experience: saved_experience,
        description: "ドッグランを利用できます"
      )
    end

    it "関連付けられたHotelExperienceを取得できる" do
      hotel_experience

      expect(
        saved_experience.hotel_experiences
      ).to contain_exactly(hotel_experience)
    end

    it "中間テーブルを経由して宿を取得できる" do
      hotel_experience

      expect(
        saved_experience.hotels
      ).to contain_exactly(hotel)
    end

    it "HotelExperienceが存在する場合は削除できない" do
      hotel_experience

      expect {
        expect(saved_experience.destroy).to be false
      }.to change(Experience, :count).by(0)
        .and change(HotelExperience, :count).by(0)

      expect(saved_experience.errors[:base]).not_to be_empty
      expect(Experience.exists?(saved_experience.id)).to be true
      expect(HotelExperience.exists?(hotel_experience.id)).to be true
      expect(Hotel.exists?(hotel.id)).to be true
    end

    it "関連データが存在しない場合は削除できる" do
      expect {
        saved_experience.destroy!
      }.to change(Experience, :count).by(-1)

      expect(Experience.exists?(saved_experience.id)).to be false
    end

    context "宿画像が関連付けられている場合" do
      around do |example|
        service = ActiveStorage::Blob.service

        unless Rails.env.test? &&
               service.is_a?(ActiveStorage::Service::DiskService) &&
               service.name.to_s == "test"
          raise "テスト用ストレージ以外では実行できません"
        end

        original_root = service.root

        begin
          Dir.mktmpdir("onevel-experience-test-") do |directory|
            service.root = directory
            example.run
          end
        ensure
          service.root = original_root
        end
      end

      let(:hotel_image) do
        hotel_experience

        record = HotelImage.new(
          hotel: hotel,
          experience: saved_experience,
          sort_order: 1,
          is_primary: false
        )

        File.open(
          Rails.root.join("spec/fixtures/files/valid.jpg"),
          "rb"
        ) do |file|
          record.image.attach(
            io: file,
            filename: "valid.jpg",
            content_type: "image/jpeg"
          )

          record.save!
        end

        record
      end

      it "関連付けられたHotelImageを取得できる" do
        hotel_image

        expect(
          saved_experience.hotel_images
        ).to contain_exactly(hotel_image)
      end

      it "HotelImageが存在する場合は削除できない" do
        hotel_image

        hotel_experience.destroy!

        saved_experience.reload

        expect(saved_experience.hotel_experiences).to be_empty

        expect {
          expect(saved_experience.destroy).to be false
        }.to change(Experience, :count).by(0)
          .and change(HotelImage, :count).by(0)

        expect(saved_experience.errors[:base]).not_to be_empty
        expect(Experience.exists?(saved_experience.id)).to be true
        expect(HotelImage.exists?(hotel_image.id)).to be true
      end
    end
  end
end
