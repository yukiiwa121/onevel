require 'rails_helper'

RSpec.describe DogBreed, type: :model do
  let(:dog_breed) do
    DogBreed.new(
      name: "ゴールデンレトリバー",
      size: :large
    )
  end

  describe "バリデーション" do
    it "正常な犬種データは有効である" do
      expect(dog_breed).to be_valid
    end

    it "犬種名が空欄の場合は無効である" do
      dog_breed.name = ""

      expect(dog_breed).not_to be_valid
      expect(dog_breed.errors[:name]).to include(
        "can't be blank"
      )
    end

    it "犬種名が重複している場合は無効である" do
      dog_breed.save!

      duplicate = DogBreed.new(
        name: dog_breed.name,
        size: :medium
      )

      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:name]).to include(
        "has already been taken"
      )
    end

    it "サイズが未指定の場合は無効である" do
      dog_breed.size = nil

      expect(dog_breed).not_to be_valid
      expect(dog_breed.errors[:size]).to include(
        "is not included in the list"
      )
    end

    it "存在しないサイズを指定した場合は無効である" do
      dog_breed.size = :invalid

      expect(dog_breed).not_to be_valid
      expect(dog_breed.errors[:size]).to include(
        "is not included in the list"
      )
    end
  end

  describe "サイズのenum" do
    it "4種類のサイズが正しく定義されている" do
      expect(DogBreed.sizes).to eq({
        "small" => 0,
        "medium" => 1,
        "large" => 2,
        "giant" => 3
      })
    end

    it "サイズ判定メソッドが正常に動作する" do
      expect(dog_breed.size_large?).to be true
      expect(dog_breed.size_small?).to be false

      dog_breed.size = :small

      expect(dog_breed.size_small?).to be true
      expect(dog_breed.size_large?).to be false

      dog_breed.size = :medium

      expect(dog_breed.size_medium?).to be true
      expect(dog_breed.size_small?).to be false

      dog_breed.size = :giant

      expect(dog_breed.size_giant?).to be true
      expect(dog_breed.size_medium?).to be false
    end
  end

  describe "宿の受け入れ条件との関連付け" do
    let!(:saved_dog_breed) do
      dog_breed.tap(&:save!)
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
        accepts_large_dogs: true,
        published: false
      )
    end

    let(:hotel_dog_acceptance) do
      HotelDogAcceptance.create!(
        hotel: hotel,
        dog_breed: saved_dog_breed,
        accepted: true
      )
    end

    it "関連付けられたHotelDogAcceptanceを取得できる" do
      hotel_dog_acceptance

      expect(
        saved_dog_breed.hotel_dog_acceptances
      ).to contain_exactly(hotel_dog_acceptance)
    end

    it "受け入れ可として登録されている場合は削除できない" do
      hotel_dog_acceptance

      expect {
        expect(saved_dog_breed.destroy).to be false
      }.to change(DogBreed, :count).by(0)
        .and change(HotelDogAcceptance, :count).by(0)

      expect(saved_dog_breed.errors[:base]).not_to be_empty
      expect(DogBreed.exists?(saved_dog_breed.id)).to be true
      expect(
        HotelDogAcceptance.exists?(hotel_dog_acceptance.id)
      ).to be true
      expect(Hotel.exists?(hotel.id)).to be true
    end

    it "受け入れ不可として登録されている場合も削除できない" do
      rejected_acceptance = HotelDogAcceptance.create!(
        hotel: hotel,
        dog_breed: saved_dog_breed,
        accepted: false
      )

      expect {
        expect(saved_dog_breed.destroy).to be false
      }.to change(DogBreed, :count).by(0)
        .and change(HotelDogAcceptance, :count).by(0)

      expect(saved_dog_breed.errors[:base]).not_to be_empty
      expect(DogBreed.exists?(saved_dog_breed.id)).to be true
      expect(
        HotelDogAcceptance.exists?(rejected_acceptance.id)
      ).to be true
      expect(rejected_acceptance.reload.accepted).to be false
      expect(Hotel.exists?(hotel.id)).to be true
    end

    it "関連データが存在しない場合は削除できる" do
      expect {
        saved_dog_breed.destroy!
      }.to change(DogBreed, :count).by(-1)

      expect(DogBreed.exists?(saved_dog_breed.id)).to be false
    end
  end
end
