require 'rails_helper'

RSpec.describe Spot, type: :model do
  let(:prefecture) do
    Prefecture.create!(
      name: "東京都",
      region: :kanto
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

  let(:experience) do
    Experience.create!(
      name: "ドッグラン・アジリティ",
      slug: "dog-run"
    )
  end

  let(:spot) do
    Spot.new(
      name: "テストドッグラン",
      prefecture: prefecture,
      spot_category: spot_category
    )
  end

  describe "バリデーション" do
    it "必須項目のみでも有効である" do
      expect(spot).to be_valid
    end

    it "スポット名が空欄の場合は無効である" do
      spot.name = ""

      expect(spot).not_to be_valid
      expect(spot.errors[:name]).not_to be_empty
    end

    it "都道府県が未指定の場合は無効である" do
      spot.prefecture = nil

      expect(spot).not_to be_valid
      expect(spot.errors[:prefecture]).not_to be_empty
    end

    it "スポットカテゴリーが未指定の場合は無効である" do
      spot.spot_category = nil

      expect(spot).not_to be_valid
      expect(spot.errors[:spot_category]).not_to be_empty
    end

    it "体験カテゴリーを指定できる" do
      spot.experience = experience
      spot.save!

      expect(spot.reload.experience).to eq(experience)
    end
  end

  describe "緯度・経度" do
    {
      latitude: {
        valid: [ nil, -90, 0, 90 ],
        invalid: [ -90.0000001, 90.0000001, "abc", true, false ]
      },
      longitude: {
        valid: [ nil, -180, 0, 180 ],
        invalid: [ -180.0000001, 180.0000001, "abc", true, false ]
      }
    }.each do |attribute, values|
      values[:valid].each do |value|
        it "#{attribute}の#{value.inspect}は有効である" do
          spot[attribute] = value

          expect(spot).to be_valid
        end
      end

      values[:invalid].each do |value|
        it "#{attribute}の#{value.inspect}は無効である" do
          spot[attribute] = value

          expect(spot).not_to be_valid
          expect(spot.errors[attribute]).not_to be_empty
        end
      end
    end
  end

  describe "公式サイトURL" do
    [
      nil,
      "",
      "https://example.com",
      "http://example.com"
    ].each do |url|
      it "#{url.inspect}は有効である" do
        spot.website_url = url

        expect(spot).to be_valid
      end
    end

    [
      "example.com",
      "ftp://example.com",
      "javascript:alert(1)",
      "https://",
      "https://user:password@example.com",
      "https://example.com/test page",
      "https://example.com\\test",
      "https://example.com\n"
    ].each do |url|
      it "#{url.inspect}は無効である" do
        spot.website_url = url

        expect(spot).not_to be_valid
        expect(spot.errors[:website_url]).not_to be_empty
      end
    end
  end

  describe "公開状態" do
    it "初期状態では非公開である" do
      expect(spot.published).to be false
    end

    it "公開状態をnilにすることはできない" do
      spot.published = nil

      expect(spot).not_to be_valid
      expect(spot.errors[:published]).not_to be_empty
    end

    it "公開済みと非公開のスポットを区別して取得できる" do
      spot.save!

      published_spot = Spot.create!(
        name: "公開ドッグラン",
        prefecture: prefecture,
        spot_category: spot_category,
        published: true
      )

      expect(Spot.published).to contain_exactly(published_spot)
      expect(Spot.unpublished).to contain_exactly(spot)
    end
  end

  describe "関連マスターの削除制限" do
    it "関連するスポットが存在する都道府県は削除できない" do
      spot.save!

      expect(prefecture.destroy).to be false
      expect(Prefecture.exists?(prefecture.id)).to be true
      expect(Spot.exists?(spot.id)).to be true
    end

    it "関連するスポットが存在する体験カテゴリーは削除できない" do
      spot.experience = experience
      spot.save!

      expect(experience.destroy).to be false
      expect(Experience.exists?(experience.id)).to be true
      expect(Spot.exists?(spot.id)).to be true
    end
  end
end
