require 'rails_helper'

RSpec.describe SpotCategory, type: :model do
  let(:spot_category) do
    SpotCategory.new(
      name: "ドッグラン",
      slug: "dog_run",
      icon: "dog",
      color: "#43836a",
      sort_order: 1
    )
  end

  describe "バリデーション" do
    it "正常なスポットカテゴリーデータは有効である" do
      expect(spot_category).to be_valid
    end

    %i[name slug icon color].each do |attribute|
      it "#{attribute}が空欄の場合は無効である" do
        spot_category[attribute] = ""

        expect(spot_category).not_to be_valid
        expect(spot_category.errors[attribute]).not_to be_empty
      end
    end

    it "カテゴリー名が重複している場合は無効である" do
      spot_category.save!

      duplicate = spot_category.dup
      duplicate.slug = "another_category"

      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:name]).to include(
        "has already been taken"
      )
    end

    it "slugが重複している場合は無効である" do
      spot_category.save!

      duplicate = spot_category.dup
      duplicate.name = "別のカテゴリー"

      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:slug]).to include(
        "has already been taken"
      )
    end
  end

  describe "slugの形式" do
    %w[dog_run cafe water_activity].each do |slug|
      it "#{slug.inspect}は有効である" do
        spot_category.slug = slug

        expect(spot_category).to be_valid
      end
    end

    [ "Dog_Run", "dog-run", "dog run", "_dog", "dog_", "dog__run" ].each do |slug|
      it "#{slug.inspect}は無効である" do
        spot_category.slug = slug

        expect(spot_category).not_to be_valid
        expect(spot_category.errors[:slug]).not_to be_empty
      end
    end
  end

  describe "色の形式" do
    [ "#43836a", "#FFFFFF" ].each do |color|
      it "#{color.inspect}は有効である" do
        spot_category.color = color

        expect(spot_category).to be_valid
      end
    end

    [ "43836a", "#fff", "#GGGGGG", "red" ].each do |color|
      it "#{color.inspect}は無効である" do
        spot_category.color = color

        expect(spot_category).not_to be_valid
        expect(spot_category.errors[:color]).not_to be_empty
      end
    end
  end

  describe "表示順" do
    it "0は有効である" do
      spot_category.sort_order = 0

      expect(spot_category).to be_valid
    end

    [ nil, -1, 1.5 ].each do |sort_order|
      it "#{sort_order.inspect}は無効である" do
        spot_category.sort_order = sort_order

        expect(spot_category).not_to be_valid
        expect(spot_category.errors[:sort_order]).not_to be_empty
      end
    end
  end

  describe "削除処理" do
    it "関連するスポットが存在する場合は削除できない" do
      spot_category.save!

      prefecture = Prefecture.create!(
        name: "東京都",
        region: :kanto
      )

      spot = Spot.create!(
        name: "テストドッグラン",
        prefecture: prefecture,
        spot_category: spot_category
      )

      expect(spot_category.destroy).to be false
      expect(SpotCategory.exists?(spot_category.id)).to be true
      expect(Spot.exists?(spot.id)).to be true
    end

    it "関連するスポットが存在しない場合は削除できる" do
      spot_category.save!

      expect {
        spot_category.destroy!
      }.to change(SpotCategory, :count).by(-1)
    end
  end
end
