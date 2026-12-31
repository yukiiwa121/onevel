require 'rails_helper'

RSpec.describe HotelSpot, type: :model do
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

  let(:spot_category) do
    SpotCategory.create!(
      name: "ドッグラン",
      slug: "dog_run",
      icon: "dog",
      color: "#43836a",
      sort_order: 1
    )
  end

  let(:spot) do
    Spot.create!(
      name: "テストドッグラン",
      prefecture: prefecture,
      spot_category: spot_category,
      published: true
    )
  end

  let(:another_spot) do
    Spot.create!(
      name: "別のドッグラン",
      prefecture: prefecture,
      spot_category: spot_category,
      published: true
    )
  end

  let(:hotel_spot) do
    HotelSpot.new(
      hotel: hotel,
      spot: spot,
      sort_order: 0
    )
  end

  describe "バリデーション" do
    it "正常な関連付けは有効である" do
      expect(hotel_spot).to be_valid
    end

    it "宿が未指定の場合は無効である" do
      hotel_spot.hotel = nil

      expect(hotel_spot).not_to be_valid
      expect(hotel_spot.errors[:hotel]).not_to be_empty
    end

    it "スポットが未指定の場合は無効である" do
      hotel_spot.spot = nil

      expect(hotel_spot).not_to be_valid
      expect(hotel_spot.errors[:spot]).not_to be_empty
    end

    [ nil, -1, 1.5 ].each do |sort_order|
      it "表示順の#{sort_order.inspect}は無効である" do
        hotel_spot.sort_order = sort_order

        expect(hotel_spot).not_to be_valid
        expect(hotel_spot.errors[:sort_order]).not_to be_empty
      end
    end
  end

  describe "重複登録制限" do
    before do
      hotel_spot.save!
    end

    it "同じ宿に同じスポットを重複登録できない" do
      duplicate = hotel_spot.dup

      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:spot_id]).to include(
        "has already been taken"
      )
    end

    it "同じ宿に異なるスポットを登録できる" do
      HotelSpot.create!(
        hotel: hotel,
        spot: another_spot,
        sort_order: 1
      )

      expect(hotel.spots.reload).to contain_exactly(
        spot,
        another_spot
      )
    end

    it "異なる宿に同じスポットを登録できる" do
      another_hotel = Hotel.create!(
        prefecture: prefecture,
        name: "別のテストホテル",
        address: "東京都八王子市",
        accepts_small_dogs: true,
        published: false
      )

      HotelSpot.create!(
        hotel: another_hotel,
        spot: spot,
        sort_order: 0
      )

      expect(spot.hotels.reload).to contain_exactly(
        hotel,
        another_hotel
      )
    end
  end

  describe "表示順" do
    it "sort_orderの昇順で取得できる" do
      hotel_spot.sort_order = 2
      hotel_spot.save!

      first_hotel_spot = HotelSpot.create!(
        hotel: hotel,
        spot: another_spot,
        sort_order: 1
      )

      expect(hotel.hotel_spots.ordered.to_a).to eq(
        [ first_hotel_spot, hotel_spot ]
      )
    end

    it "sort_orderが同じ場合はIDの昇順で取得できる" do
      hotel_spot.save!

      second_hotel_spot = HotelSpot.create!(
        hotel: hotel,
        spot: another_spot,
        sort_order: 0
      )

      expect(hotel.hotel_spots.ordered.to_a).to eq(
        [ hotel_spot, second_hotel_spot ]
      )
    end
  end

  describe "削除処理" do
    before do
      hotel_spot.save!
    end

    it "関連付けを削除しても宿とスポットは保持される" do
      expect {
        hotel_spot.destroy!
      }.to change(HotelSpot, :count).by(-1)
        .and change(Hotel, :count).by(0)
        .and change(Spot, :count).by(0)

      expect(hotel.spots.reload).to be_empty
    end

    it "宿を削除すると関連付けも削除される" do
      expect {
        hotel.destroy!
      }.to change(Hotel, :count).by(-1)
        .and change(HotelSpot, :count).by(-1)
        .and change(Spot, :count).by(0)

      expect(Spot.exists?(spot.id)).to be true
    end

    it "スポットを削除すると関連付けも削除される" do
      expect {
        spot.destroy!
      }.to change(Spot, :count).by(-1)
        .and change(HotelSpot, :count).by(-1)
        .and change(Hotel, :count).by(0)

      expect(Hotel.exists?(hotel.id)).to be true
    end
  end
end
