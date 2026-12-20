require 'rails_helper'

RSpec.describe HotelDogAcceptance, type: :model do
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

  let(:dog_breed) do
    DogBreed.create!(
      name: "ゴールデンレトリバー",
      size: :large
    )
  end

  let(:hotel_dog_acceptance) do
    HotelDogAcceptance.new(
      hotel: hotel,
      dog_breed: dog_breed,
      accepted: true
    )
  end

  describe "基本バリデーション" do
    it "正常な受け入れ可のデータは有効である" do
      expect(hotel_dog_acceptance).to be_valid
    end

    it "正常な受け入れ不可のデータは保存できる" do
      hotel_dog_acceptance.accepted = false
      hotel_dog_acceptance.save!

      expect(hotel_dog_acceptance.reload.accepted).to be false
      expect(hotel_dog_acceptance.max_dogs).to be_nil
      expect(hotel_dog_acceptance.weight_limit).to be_nil
      expect(hotel_dog_acceptance.notes).to be_nil
    end

    it "宿が未指定の場合は無効である" do
      hotel_dog_acceptance.hotel = nil

      expect(hotel_dog_acceptance).not_to be_valid
      expect(hotel_dog_acceptance.errors[:hotel]).to include(
        "must exist"
      )
    end

    it "犬種が未指定の場合は無効である" do
      hotel_dog_acceptance.dog_breed = nil

      expect(hotel_dog_acceptance).not_to be_valid
      expect(hotel_dog_acceptance.errors[:dog_breed]).to include(
        "must exist"
      )
    end
  end

  describe "犬種の重複登録制限" do
    before do
      hotel_dog_acceptance.save!
    end

    it "同じ宿に同じ犬種を重複登録できない" do
      duplicate = HotelDogAcceptance.new(
        hotel: hotel,
        dog_breed: dog_breed,
        accepted: false
      )

      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:dog_breed_id]).to include(
        "has already been taken"
      )
    end

    it "同じ宿に異なる犬種を登録できる" do
      shiba = DogBreed.create!(
        name: "柴犬",
        size: :medium
      )

      another_acceptance = HotelDogAcceptance.new(
        hotel: hotel,
        dog_breed: shiba,
        accepted: true
      )

      expect {
        another_acceptance.save!
      }.to change(HotelDogAcceptance, :count).by(1)

      expect(
        hotel.hotel_dog_acceptances.reload
      ).to contain_exactly(
        hotel_dog_acceptance,
        another_acceptance
      )
    end

    it "異なる宿に同じ犬種を登録できる" do
      another_hotel = Hotel.create!(
        prefecture: prefecture,
        name: "別のテストホテル",
        address: "東京都八王子市",
        published: false
      )

      another_acceptance = HotelDogAcceptance.new(
        hotel: another_hotel,
        dog_breed: dog_breed,
        accepted: false
      )

      expect {
        another_acceptance.save!
      }.to change(HotelDogAcceptance, :count).by(1)

      expect(
        dog_breed.hotel_dog_acceptances.reload
      ).to contain_exactly(
        hotel_dog_acceptance,
        another_acceptance
      )
    end
  end

  describe "acceptedの値の検証" do
    [
      [ true, true ],
      [ false, false ],
      [ "true", true ],
      [ "false", false ]
    ].each do |value, expected|
      it "#{value.inspect}は有効である" do
        hotel_dog_acceptance.accepted = value

        expect(hotel_dog_acceptance).to be_valid

        hotel_dog_acceptance.save!

        expect(
          hotel_dog_acceptance.reload.accepted
        ).to eq(expected)
      end
    end

    [
      nil,
      "",
      "invalid",
      "abc",
      "1",
      "0",
      1,
      0,
      "TRUE"
    ].each do |value|
      it "#{value.inspect}は無効である" do
        hotel_dog_acceptance.accepted = value

        expect(hotel_dog_acceptance).not_to be_valid
        expect(
          hotel_dog_acceptance.errors[:accepted]
        ).to include(
          "受け入れ可否はtrueまたはfalseで指定してください"
        )
      end
    end
  end

  describe "max_dogsの値の検証" do
    it "頭数制限が未指定でも有効である" do
      hotel_dog_acceptance.max_dogs = nil

      expect(hotel_dog_acceptance).to be_valid
    end

    [ 1, 2, "3", 2_147_483_647 ].each do |value|
      it "#{value.inspect}は有効である" do
        hotel_dog_acceptance.max_dogs = value

        expect(hotel_dog_acceptance).to be_valid

        hotel_dog_acceptance.save!

        expect(
          hotel_dog_acceptance.reload.max_dogs
        ).to eq(value.to_i)
      end
    end

    [ 0, -1, 1.5, 2_147_483_648 ].each do |value|
      it "#{value.inspect}は無効である" do
        hotel_dog_acceptance.max_dogs = value

        expect(hotel_dog_acceptance).not_to be_valid
        expect(
          hotel_dog_acceptance.errors[:max_dogs]
        ).not_to be_empty
      end
    end
  end

  describe "受け入れ可否による補足項目の制限" do
    it "受け入れ可の場合は補足項目が未指定でも有効である" do
      hotel_dog_acceptance.assign_attributes(
        accepted: true,
        max_dogs: nil,
        weight_limit: nil,
        notes: nil
      )

      expect(hotel_dog_acceptance).to be_valid
    end

    it "受け入れ可の場合はすべての補足項目を保存できる" do
      hotel_dog_acceptance.assign_attributes(
        accepted: true,
        max_dogs: 2,
        weight_limit: "30kg以下",
        notes: "客室内で一緒に過ごせます"
      )

      hotel_dog_acceptance.save!
      hotel_dog_acceptance.reload

      expect(hotel_dog_acceptance.max_dogs).to eq(2)
      expect(hotel_dog_acceptance.weight_limit).to eq(
        "30kg以下"
      )
      expect(hotel_dog_acceptance.notes).to eq(
        "客室内で一緒に過ごせます"
      )
    end

    {
      max_dogs: 2,
      weight_limit: "30kg以下",
      notes: "補足事項です"
    }.each do |attribute, value|
      it "受け入れ不可の場合は#{attribute}を指定できない" do
        hotel_dog_acceptance.accepted = false

        hotel_dog_acceptance.assign_attributes(
          attribute => value
        )

        expect(hotel_dog_acceptance).not_to be_valid
        expect(
          hotel_dog_acceptance.errors[attribute]
        ).to include(
          "受け入れ不可の場合は入力できません"
        )
      end
    end

    it "補足項目を残したまま受け入れ不可に変更できない" do
      hotel_dog_acceptance.assign_attributes(
        accepted: true,
        max_dogs: 2,
        weight_limit: "30kg以下",
        notes: "補足事項です"
      )

      hotel_dog_acceptance.save!

      hotel_dog_acceptance.accepted = false

      expect(hotel_dog_acceptance).not_to be_valid

      [ :max_dogs, :weight_limit, :notes ].each do |attribute|
        expect(
          hotel_dog_acceptance.errors[attribute]
        ).to include(
          "受け入れ不可の場合は入力できません"
        )
      end

      hotel_dog_acceptance.assign_attributes(
        max_dogs: nil,
        weight_limit: nil,
        notes: nil
      )

      expect(hotel_dog_acceptance).to be_valid

      hotel_dog_acceptance.save!

      expect(hotel_dog_acceptance.reload.accepted).to be false
      expect(hotel_dog_acceptance.max_dogs).to be_nil
      expect(hotel_dog_acceptance.weight_limit).to be_nil
      expect(hotel_dog_acceptance.notes).to be_nil
    end
  end

  describe "関連付け" do
    before do
      hotel_dog_acceptance.save!
    end

    it "関連付けられた宿を取得できる" do
      expect(
        hotel_dog_acceptance.reload.hotel
      ).to eq(hotel)
    end

    it "関連付けられた犬種を取得できる" do
      expect(
        hotel_dog_acceptance.reload.dog_breed
      ).to eq(dog_breed)
    end
  end

  describe "削除処理" do
    before do
      hotel_dog_acceptance.save!
    end

    it "関連データを削除しても宿と犬種は保持される" do
      expect {
        hotel_dog_acceptance.destroy!
      }.to change(HotelDogAcceptance, :count).by(-1)
        .and change(Hotel, :count).by(0)
        .and change(DogBreed, :count).by(0)

      expect(
        HotelDogAcceptance.exists?(hotel_dog_acceptance.id)
      ).to be false

      expect(Hotel.exists?(hotel.id)).to be true
      expect(DogBreed.exists?(dog_breed.id)).to be true
    end

    it "宿を削除すると関連データも削除される" do
      expect {
        hotel.destroy!
      }.to change(Hotel, :count).by(-1)
        .and change(HotelDogAcceptance, :count).by(-1)
        .and change(DogBreed, :count).by(0)

      expect(Hotel.exists?(hotel.id)).to be false

      expect(
        HotelDogAcceptance.exists?(hotel_dog_acceptance.id)
      ).to be false

      expect(DogBreed.exists?(dog_breed.id)).to be true
    end
  end
end
