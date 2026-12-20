require 'rails_helper'

RSpec.describe HotelFaq, type: :model do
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

  let(:hotel_faq) do
    HotelFaq.new(
      hotel: hotel,
      question: "犬の宿泊料金はいくらですか？",
      answer: "1頭につき2,000円です。"
    )
  end

  describe "基本バリデーション" do
    it "正常なFAQデータは有効である" do
      expect(hotel_faq).to be_valid
    end

    it "宿が未指定の場合は無効である" do
      hotel_faq.hotel = nil

      expect(hotel_faq).not_to be_valid
      expect(hotel_faq.errors[:hotel]).to include(
        "must exist"
      )
    end
  end

  describe "質問のバリデーション" do
    [ nil, "", "   " ].each do |value|
      it "質問が#{value.inspect}の場合は無効である" do
        hotel_faq.question = value

        expect(hotel_faq).not_to be_valid
        expect(hotel_faq.errors[:question]).to include(
          "can't be blank"
        )
      end
    end
  end

  describe "回答のバリデーション" do
    [ nil, "", "   " ].each do |value|
      it "回答が#{value.inspect}の場合は無効である" do
        hotel_faq.answer = value

        expect(hotel_faq).not_to be_valid
        expect(hotel_faq.errors[:answer]).to include(
          "can't be blank"
        )
      end
    end
  end

  describe "sort_orderの値の検証" do
    it "表示順を指定しない場合は初期値の1で保存される" do
      expect(hotel_faq.sort_order).to eq(1)

      hotel_faq.save!

      expect(hotel_faq.reload.sort_order).to eq(1)
    end

    [ 1, 2, "3", 2_147_483_647 ].each do |value|
      it "#{value.inspect}は有効である" do
        hotel_faq.sort_order = value

        expect(hotel_faq).to be_valid

        hotel_faq.save!

        expect(
          hotel_faq.reload.sort_order
        ).to eq(value.to_i)
      end
    end

    [ nil, 0, -1, 1.5, 2_147_483_648 ].each do |value|
      it "#{value.inspect}は無効である" do
        hotel_faq.sort_order = value

        expect(hotel_faq).not_to be_valid
        expect(
          hotel_faq.errors[:sort_order]
        ).not_to be_empty
      end
    end
  end

  describe "複数FAQの登録" do
    before do
      hotel_faq.save!
    end

    it "同じ宿に複数のFAQを登録できる" do
      another_faq = HotelFaq.new(
        hotel: hotel,
        question: "駐車場はありますか？",
        answer: "無料駐車場をご利用いただけます。",
        sort_order: 2
      )

      expect {
        another_faq.save!
      }.to change(HotelFaq, :count).by(1)

      expect(hotel.hotel_faqs.reload).to contain_exactly(
        hotel_faq,
        another_faq
      )

      expect(hotel_faq.reload.sort_order).to eq(1)
      expect(another_faq.reload.sort_order).to eq(2)
    end

    it "同じ宿に同じ表示順のFAQを登録できる" do
      another_faq = HotelFaq.new(
        hotel: hotel,
        question: "ワクチン接種証明書は必要ですか？",
        answer: "チェックイン時にご提示ください。",
        sort_order: 1
      )

      expect {
        another_faq.save!
      }.to change(HotelFaq, :count).by(1)

      expect(hotel.hotel_faqs.reload).to contain_exactly(
        hotel_faq,
        another_faq
      )

      expect(hotel_faq.reload.sort_order).to eq(1)
      expect(another_faq.reload.sort_order).to eq(1)
    end
  end

  describe "関連付け" do
    before do
      hotel_faq.save!
    end

    it "関連付けられた宿を取得できる" do
      expect(hotel_faq.reload.hotel).to eq(hotel)
    end
  end

  describe "削除処理" do
    before do
      hotel_faq.save!
    end

    it "FAQのみを削除しても宿と他のFAQは保持される" do
      another_faq = HotelFaq.create!(
        hotel: hotel,
        question: "駐車場はありますか？",
        answer: "無料駐車場があります。",
        sort_order: 2
      )

      expect {
        hotel_faq.destroy!
      }.to change(HotelFaq, :count).by(-1)
        .and change(Hotel, :count).by(0)

      expect(HotelFaq.exists?(hotel_faq.id)).to be false
      expect(Hotel.exists?(hotel.id)).to be true
      expect(HotelFaq.exists?(another_faq.id)).to be true

      expect(hotel.hotel_faqs.reload).to contain_exactly(
        another_faq
      )
    end

    it "宿を削除すると関連するすべてのFAQも削除される" do
      another_faq = HotelFaq.create!(
        hotel: hotel,
        question: "駐車場はありますか？",
        answer: "無料駐車場があります。",
        sort_order: 2
      )

      expect {
        hotel.destroy!
      }.to change(Hotel, :count).by(-1)
        .and change(HotelFaq, :count).by(-2)

      expect(Hotel.exists?(hotel.id)).to be false
      expect(HotelFaq.exists?(hotel_faq.id)).to be false
      expect(HotelFaq.exists?(another_faq.id)).to be false
    end
  end
end
