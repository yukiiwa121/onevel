require 'rails_helper'

RSpec.describe Prefecture, type: :model do
  let(:prefecture) do
    Prefecture.new(
      name: "東京都",
      region: :kanto
    )
  end

  describe "バリデーション" do
    it "正常な都道府県データは有効である" do
      expect(prefecture).to be_valid
    end

    it "都道府県名が空欄の場合は無効である" do
      prefecture.name = ""

      expect(prefecture).not_to be_valid
      expect(prefecture.errors[:name]).to include(
        "can't be blank"
      )
    end

    it "都道府県名が重複している場合は無効である" do
      prefecture.save!

      duplicate = Prefecture.new(
        name: "東京都",
        region: :kanto
      )

      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:name]).to include(
        "has already been taken"
      )
    end

    it "地方が未指定の場合は無効である" do
      prefecture.region = nil

      expect(prefecture).not_to be_valid
      expect(prefecture.errors[:region]).to include(
        "is not included in the list"
      )
    end

    it "存在しない地方を指定した場合は無効である" do
      prefecture.region = :invalid

      expect(prefecture).not_to be_valid
      expect(prefecture.errors[:region]).to include(
        "is not included in the list"
      )
    end
  end

  describe "地方のenum" do
    it "8種類の地方が正しく定義されている" do
      expect(Prefecture.regions).to eq({
        "hokkaido" => 0,
        "tohoku" => 1,
        "kanto" => 2,
        "chubu" => 3,
        "kinki" => 4,
        "chugoku" => 5,
        "shikoku" => 6,
        "kyusyu_okinawa" => 7
      })
    end

    it "地方判定メソッドが正常に動作する" do
      expect(prefecture.region_kanto?).to be true
      expect(prefecture.region_hokkaido?).to be false

      prefecture.region = :kyusyu_okinawa

      expect(prefecture.region_kyusyu_okinawa?).to be true
      expect(prefecture.region_kanto?).to be false
    end
  end

  describe "宿との関連付け" do
    let!(:saved_prefecture) do
      prefecture.tap(&:save!)
    end

    let(:hotel) do
      Hotel.create!(
        prefecture: saved_prefecture,
        name: "テストホテル",
        address: "東京都新宿区",
        accepts_small_dogs: true,
        published: false
      )
    end

    it "関連付けられた宿を取得できる" do
      hotel

      expect(saved_prefecture.hotels).to contain_exactly(
        hotel
      )
    end

    it "宿が関連付けられている場合は削除できない" do
      hotel

      expect {
        expect(saved_prefecture.destroy).to be false
      }.to change(Prefecture, :count).by(0)
        .and change(Hotel, :count).by(0)

      expect(saved_prefecture.errors[:base]).not_to be_empty
      expect(Prefecture.exists?(saved_prefecture.id)).to be true
      expect(Hotel.exists?(hotel.id)).to be true
    end

    it "宿が関連付けられていない場合は削除できる" do
      expect {
        saved_prefecture.destroy!
      }.to change(Prefecture, :count).by(-1)

      expect(Prefecture.exists?(saved_prefecture.id)).to be false
    end
  end
end
