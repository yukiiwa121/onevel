require 'rails_helper'

RSpec.describe HotelExperience, type: :model do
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

  let(:experience) do
    Experience.create!(
      name: "ドッグラン・アジリティ",
      slug: "dog-run"
    )
  end

  let(:hotel_experience) do
    HotelExperience.new(
      hotel: hotel,
      experience: experience,
      description: "広いドッグランを利用できます"
    )
  end

  describe "バリデーション" do
    it "正常な体験カテゴリーの関連付けは有効である" do
      expect(hotel_experience).to be_valid
    end

    it "宿が未指定の場合は無効である" do
      hotel_experience.hotel = nil

      expect(hotel_experience).not_to be_valid
      expect(hotel_experience.errors[:hotel]).to include(
        "must exist"
      )
    end

    it "体験カテゴリーが未指定の場合は無効である" do
      hotel_experience.experience = nil

      expect(hotel_experience).not_to be_valid
      expect(hotel_experience.errors[:experience]).to include(
        "must exist"
      )
    end

    it "説明文がnilの場合は無効である" do
      hotel_experience.description = nil

      expect(hotel_experience).not_to be_valid
      expect(hotel_experience.errors[:description]).to include(
        "can't be blank"
      )
    end

    it "説明文が空文字の場合は無効である" do
      hotel_experience.description = ""

      expect(hotel_experience).not_to be_valid
      expect(hotel_experience.errors[:description]).to include(
        "can't be blank"
      )
    end

    it "説明文が空白のみの場合は無効である" do
      hotel_experience.description = "   "

      expect(hotel_experience).not_to be_valid
      expect(hotel_experience.errors[:description]).to include(
        "can't be blank"
      )
    end
  end

  describe "体験カテゴリーの重複登録制限" do
    before do
      hotel_experience.save!
    end

    it "同じ宿に同じカテゴリーを登録することはできない" do
      duplicate = HotelExperience.new(
        hotel: hotel,
        experience: experience,
        description: "別の説明文です"
      )

      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:experience_id]).to include(
        "has already been taken"
      )
    end

    it "同じ宿に異なるカテゴリーを登録できる" do
      walking = Experience.create!(
        name: "森林散策・ウォーキング",
        slug: "walking"
      )

      another_hotel_experience = HotelExperience.new(
        hotel: hotel,
        experience: walking,
        description: "宿の周辺で森林散策を楽しめます"
      )

      expect {
        another_hotel_experience.save!
      }.to change(HotelExperience, :count).by(1)

      expect(hotel.experiences.reload).to contain_exactly(
        experience,
        walking
      )
    end

    it "異なる宿に同じカテゴリーを登録できる" do
      another_hotel = Hotel.create!(
        prefecture: prefecture,
        name: "別のテストホテル",
        address: "東京都八王子市",
        accepts_small_dogs: true,
        published: false
      )

      another_hotel_experience = HotelExperience.new(
        hotel: another_hotel,
        experience: experience,
        description: "屋内ドッグランを利用できます"
      )

      expect {
        another_hotel_experience.save!
      }.to change(HotelExperience, :count).by(1)

      expect(experience.hotels.reload).to contain_exactly(
        hotel,
        another_hotel
      )
    end
  end

  describe "関連付け" do
    before do
      hotel_experience.save!
    end

    it "関連付けられた宿を取得できる" do
      expect(hotel_experience.reload.hotel).to eq(hotel)
    end

    it "関連付けられた体験カテゴリーを取得できる" do
      expect(hotel_experience.reload.experience).to eq(
        experience
      )
    end
  end

  describe "削除処理" do
    before do
      hotel_experience.save!
    end

    it "関連データを削除しても宿とカテゴリーは保持される" do
      expect {
        hotel_experience.destroy!
      }.to change(HotelExperience, :count).by(-1)
        .and change(Hotel, :count).by(0)
        .and change(Experience, :count).by(0)

      expect(
        HotelExperience.exists?(hotel_experience.id)
      ).to be false

      expect(Hotel.exists?(hotel.id)).to be true
      expect(Experience.exists?(experience.id)).to be true

      expect(hotel.experiences.reload).to be_empty
    end

    it "宿を削除すると関連データも削除される" do
      expect {
        hotel.destroy!
      }.to change(Hotel, :count).by(-1)
        .and change(HotelExperience, :count).by(-1)
        .and change(Experience, :count).by(0)

      expect(Hotel.exists?(hotel.id)).to be false

      expect(
        HotelExperience.exists?(hotel_experience.id)
      ).to be false

      expect(Experience.exists?(experience.id)).to be true
    end
  end
end
