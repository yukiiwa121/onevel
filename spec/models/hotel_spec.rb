require 'rails_helper'
require 'tmpdir'
require 'stringio'

RSpec.describe Hotel, type: :model do
  around do |example|
    service = ActiveStorage::Blob.service

    unless Rails.env.test? &&
           service.is_a?(ActiveStorage::Service::DiskService) &&
           service.name.to_s == "test"
      raise "テスト用ストレージ以外では実行できません"
    end

    original_root = service.root

    Dir.mktmpdir("onevel-hotel-test-") do |directory|
      begin
        service.root = directory
        example.run
      ensure
        service.root = original_root
      end
    end
  end

  let(:prefecture) do
    Prefecture.create!(
      name: "東京都",
      region: :kanto
    )
  end

  let(:hotel) do
    Hotel.new(
      prefecture: prefecture,
      name: "テストホテル",
      address: "東京都新宿区"
    )
  end

  let(:experience) do
    Experience.create!(
      name: "ドッグラン・アジリティ",
      slug: "dog-run"
    )
  end

  let(:small_dog) do
    DogBreed.create!(
      name: "チワワ",
      size: :small
    )
  end

  let(:medium_dog) do
    DogBreed.create!(
      name: "柴犬",
      size: :medium
    )
  end

  let(:large_dog) do
    DogBreed.create!(
      name: "ゴールデンレトリバー",
      size: :large
    )
  end

  let(:giant_dog) do
    DogBreed.create!(
      name: "グレートデーン",
      size: :giant
    )
  end

  def create_hotel_image(target_hotel, **attributes)
    record = HotelImage.new(
      hotel: target_hotel,
      **attributes
    )

    path = Rails.root.join(
      "spec/fixtures/files/valid.jpg"
    )

    record.image.attach(
      io: StringIO.new(File.binread(path)),
      filename: "valid.jpg",
      content_type: "image/jpeg"
    )

    record.save!
    record
  end

  describe "基本バリデーション" do
    it "正常な宿データは有効である" do
      expect(hotel).to be_valid
    end

    it "都道府県が未指定の場合は無効である" do
      hotel.prefecture = nil

      expect(hotel).not_to be_valid
      expect(hotel.errors[:prefecture]).to include(
        "must exist"
      )
    end

    [ nil, "", "   " ].each do |value|
      it "宿名が#{value.inspect}の場合は無効である" do
        hotel.name = value

        expect(hotel).not_to be_valid
        expect(hotel.errors[:name]).to include(
          "can't be blank"
        )
      end

      it "住所が#{value.inspect}の場合は無効である" do
        hotel.address = value

        expect(hotel).not_to be_valid
        expect(hotel.errors[:address]).to include(
          "can't be blank"
        )
      end
    end

    it "同じ宿名の宿を登録できる" do
      hotel.save!

      another_hotel = Hotel.new(
        prefecture: prefecture,
        name: hotel.name,
        address: "東京都八王子市"
      )

      expect {
        another_hotel.save!
      }.to change(Hotel, :count).by(1)
    end

    it "任意項目が未入力でも保存できる" do
      optional_attributes = %i[
        description
        phone
        latitude
        longitude
        price_summary
        dog_additional_fee
        check_in
        check_out
        dog_stay_conditions
        facilities
        amenities
        parking_info
        access_info
        dog_facilities
        dog_amenities
        reservation_url
        website_url
      ]

      optional_attributes.each do |attribute|
        hotel.public_send("#{attribute}=", nil)
      end

      hotel.save!
      hotel.reload

      optional_attributes.each do |attribute|
        expect(hotel.public_send(attribute)).to be_nil
      end
    end
  end

  describe "緯度・経度の検証" do
    {
      latitude: 90,
      longitude: 180
    }.each do |attribute, limit|
      [ nil, -limit, 0, limit, "35.1234567" ].each do |value|
        it "#{attribute}の#{value.inspect}は有効である" do
          hotel.public_send("#{attribute}=", value)

          expect(hotel).to be_valid

          hotel.save!

          expected = value.nil? ? nil : BigDecimal(value.to_s)

          expect(
            hotel.reload.public_send(attribute)
          ).to eq(expected)
        end
      end

      [
        -limit - 0.0000001,
        limit + 0.0000001,
        "invalid",
        "abc",
        "12abc"
      ].each do |value|
        it "#{attribute}の#{value.inspect}は無効である" do
          hotel.public_send("#{attribute}=", value)

          expect(hotel).not_to be_valid
          expect(
            hotel.errors[attribute]
          ).not_to be_empty
        end
      end

      [ true, false ].each do |value|
        it "#{attribute}に#{value}を指定できない" do
          hotel.public_send("#{attribute}=", value)

          expect(hotel).not_to be_valid
          expect(hotel.errors[attribute]).to include(
            "数値で入力してください"
          )
        end
      end
    end
  end

  describe "サイズ別受け入れ可否の検証" do
    attributes = %i[
      accepts_small_dogs
      accepts_medium_dogs
      accepts_large_dogs
      accepts_giant_dogs
    ]

    it "すべてのサイズ別受け入れ可否の初期値はfalseである" do
      attributes.each do |attribute|
        expect(
          hotel.public_send(attribute)
        ).to be false
      end

      hotel.save!
      hotel.reload

      attributes.each do |attribute|
        expect(
          hotel.public_send(attribute)
        ).to be false
      end
    end

    attributes.each do |attribute|
      [
        [ true, true ],
        [ false, false ],
        [ "true", true ],
        [ "false", false ]
      ].each do |value, expected|
        it "#{attribute}の#{value.inspect}は有効である" do
          hotel.public_send("#{attribute}=", value)

          expect(hotel).to be_valid

          hotel.save!

          expect(
            hotel.reload.public_send(attribute)
          ).to eq(expected)
        end
      end

      [ nil, "", "invalid", "1", 0 ].each do |value|
        it "#{attribute}の#{value.inspect}は無効である" do
          hotel.public_send("#{attribute}=", value)

          expect(hotel).not_to be_valid
          expect(hotel.errors[attribute]).to include(
            "受け入れ可否はtrueまたはfalseで指定してください"
          )
        end
      end
    end
  end

  describe "URLの検証" do
    [ :reservation_url, :website_url ].each do |attribute|
      [
        nil,
        "",
        "http://example.com",
        "https://example.com",
        "https://example.com/hotels/1?plan=2#details"
      ].each do |value|
        it "#{attribute}の#{value.inspect}は有効である" do
          hotel.public_send("#{attribute}=", value)

          expect(hotel).to be_valid

          hotel.save!

          expect(
            hotel.reload.public_send(attribute)
          ).to eq(value)
        end
      end

      [
        "example.com",
        "//example.com",
        "ftp://example.com",
        "javascript:alert(1)",
        "https://",
        "https://user:password@example.com",
        "https://example.com/invalid path",
        "https://example.com\\path"
      ].each do |value|
        it "#{attribute}の#{value.inspect}は無効である" do
          hotel.public_send("#{attribute}=", value)

          expect(hotel).not_to be_valid
          expect(hotel.errors[attribute]).to include(
            "有効なHTTPまたはHTTPSのURLを入力してください"
          )
        end
      end
    end
  end

  describe "公開条件の検証" do
    let(:image_error) do
      "宿を公開するには最低1枚の画像を登録してください"
    end

    let(:dog_acceptance_error) do
      "宿を公開するには受け入れ可能な犬種を1種類以上設定してください"
    end

    it "publishedの初期値はfalseである" do
      expect(hotel.published).to be false

      hotel.save!

      expect(hotel.reload.published).to be false
    end

    it "publishedがnilの場合は無効である" do
      hotel.published = nil

      expect(hotel).not_to be_valid
      expect(hotel.errors[:published]).to include(
        "is not included in the list"
      )
    end

    it "画像も受け入れ可能な犬種もない宿を非公開で保存できる" do
      hotel.save!

      expect(hotel.reload.published).to be false
      expect(hotel.hotel_images).to be_empty
      expect(hotel.accepts_any_dog?).to be false
    end

    it "画像がなく受け入れ可能な犬種もない場合は公開できない" do
      hotel.published = true

      expect(hotel).not_to be_valid
      expect(hotel.errors[:published]).to include(
        image_error,
        dog_acceptance_error
      )
    end

    it "受け入れ可能な犬種がいても画像がなければ公開できない" do
      large_dog

      hotel.accepts_large_dogs = true
      hotel.published = true

      expect(hotel).not_to be_valid
      expect(hotel.errors[:published]).to include(
        image_error
      )
      expect(hotel.errors[:published]).not_to include(
        dog_acceptance_error
      )
    end

    it "画像があっても受け入れ可能な犬種がいなければ公開できない" do
      large_dog
      hotel.save!

      create_hotel_image(hotel)

      hotel.reload
      hotel.published = true

      expect(hotel).not_to be_valid
      expect(hotel.errors[:published]).to include(
        dog_acceptance_error
      )
      expect(hotel.errors[:published]).not_to include(
        image_error
      )
    end

    it "画像とサイズ別の受け入れ条件を満たせば公開できる" do
      large_dog

      hotel.accepts_large_dogs = true
      hotel.save!

      create_hotel_image(hotel)

      hotel.reload
      hotel.update!(published: true)

      expect(hotel.reload.published).to be true
    end

    it "犬種別の受け入れ可設定によって公開できる" do
      hotel.save!

      HotelDogAcceptance.create!(
        hotel: hotel,
        dog_breed: large_dog,
        accepted: true
      )

      create_hotel_image(hotel)

      hotel.reload
      hotel.update!(published: true)

      expect(hotel.reload.published).to be true
      expect(hotel.accepts_large_dogs).to be false
    end

    it "サイズ別で受け入れ可でも全対象犬種が個別に不可なら公開できない" do
      hotel.accepts_large_dogs = true
      hotel.save!

      HotelDogAcceptance.create!(
        hotel: hotel,
        dog_breed: large_dog,
        accepted: false
      )

      create_hotel_image(hotel)

      hotel.reload
      hotel.published = true

      expect(hotel).not_to be_valid
      expect(hotel.errors[:published]).to include(
        dog_acceptance_error
      )
    end
  end

  describe ".accepting_dog_breed" do
      it "個別設定を優先し、未設定の場合はサイズ別設定で絞り込む" do
          size_accepted_hotel = Hotel.create!(
              prefecture: prefecture,
              name: "サイズ別受け入れ可の宿",
              address: "東京都新宿区",
              accepts_large_dogs: true
          )

          individually_rejected_hotel = Hotel.create!(
              prefecture: prefecture,
              name: "犬種別受け入れ不可の宿",
              address: "東京都新宿区",
              accepts_large_dogs: true
          )

          individually_accepted_hotel = Hotel.create!(
              prefecture: prefecture,
              name: "犬種別受け入れ可の宿",
              address: "東京都新宿区"
          )

          rejected_hotel = Hotel.create!(
              prefecture: prefecture,
              name: "受け入れ不可の宿",
              address: "東京都新宿区"
          )

          HotelDogAcceptance.create!(
              hotel: individually_rejected_hotel,
              dog_breed: large_dog,
              accepted: false
          )

          HotelDogAcceptance.create!(
              hotel: individually_accepted_hotel,
              dog_breed: large_dog,
              accepted: true
          )

          result = Hotel.accepting_dog_breed(large_dog)

          expect(result).to contain_exactly(
              size_accepted_hotel,
              individually_accepted_hotel
          )

          expect(result).not_to include(
              individually_rejected_hotel,
              rejected_hotel
          )
      end

      it "同じサイズの別犬種の個別設定に影響されない" do
          hotel.accepts_large_dogs = true
          hotel.save!

          labrador = DogBreed.create!(
              name: "ラブラドールレトリバー",
              size: :large
          )

          HotelDogAcceptance.create!(
              hotel: hotel,
              dog_breed: large_dog,
              accepted: false
          )

          expect(
              Hotel.accepting_dog_breed(large_dog)
          ).to be_empty

          expect(
              Hotel.accepting_dog_breed(labrador)
          ).to contain_exactly(hotel)
      end
  end

  describe "#accepts_dog_breed?" do
    {
      small_dog: :accepts_small_dogs,
      medium_dog: :accepts_medium_dogs,
      large_dog: :accepts_large_dogs,
      giant_dog: :accepts_giant_dogs
    }.each do |breed_name, attribute|
      [ true, false ].each do |accepted|
        it "#{breed_name}の個別設定がなければサイズ別の#{accepted}を返す" do
          dog_breed = public_send(breed_name)

          hotel.public_send("#{attribute}=", accepted)
          hotel.save!

          expect(
            hotel.accepts_dog_breed?(dog_breed)
          ).to eq(accepted)
        end
      end
    end

    it "大型犬が受け入れ可でもゴールデンレトリバーが個別に不可ならfalseを返す" do
      hotel.accepts_large_dogs = true
      hotel.save!

      HotelDogAcceptance.create!(
        hotel: hotel,
        dog_breed: large_dog,
        accepted: false
      )

      expect(
        hotel.accepts_dog_breed?(large_dog)
      ).to be false
    end

    it "大型犬が受け入れ不可でもゴールデンレトリバーが個別に可ならtrueを返す" do
      hotel.save!

      HotelDogAcceptance.create!(
        hotel: hotel,
        dog_breed: large_dog,
        accepted: true
      )

      expect(
        hotel.accepts_dog_breed?(large_dog)
      ).to be true
    end

    it "ある犬種の個別設定は同じサイズの別の犬種に影響しない" do
      hotel.accepts_large_dogs = true
      hotel.save!

      labrador = DogBreed.create!(
        name: "ラブラドールレトリバー",
        size: :large
      )

      HotelDogAcceptance.create!(
        hotel: hotel,
        dog_breed: large_dog,
        accepted: false
      )

      expect(
        hotel.accepts_dog_breed?(large_dog)
      ).to be false

      expect(
        hotel.accepts_dog_breed?(labrador)
      ).to be true
    end

    it "別の宿の犬種別設定は判定に影響しない" do
      hotel.accepts_large_dogs = true
      hotel.save!

      another_hotel = Hotel.create!(
        prefecture: prefecture,
        name: "別のテストホテル",
        address: "東京都八王子市"
      )

      HotelDogAcceptance.create!(
        hotel: another_hotel,
        dog_breed: large_dog,
        accepted: false
      )

      expect(
        hotel.accepts_dog_breed?(large_dog)
      ).to be true

      expect(
        another_hotel.accepts_dog_breed?(large_dog)
      ).to be false
    end
  end

  describe "#accepts_any_dog?" do
    it "犬種マスターが存在しない場合はfalseを返す" do
      hotel.accepts_large_dogs = true
      hotel.save!

      expect(DogBreed.count).to eq(0)
      expect(hotel.accepts_any_dog?).to be false
    end

    it "すべてのサイズ別設定が不可で個別設定もなければfalseを返す" do
      small_dog
      medium_dog
      large_dog
      giant_dog

      hotel.save!

      expect(hotel.accepts_any_dog?).to be false
    end

    it "サイズ別設定で受け入れ可能な犬種が存在すればtrueを返す" do
      large_dog

      hotel.accepts_large_dogs = true
      hotel.save!

      expect(hotel.accepts_any_dog?).to be true
    end

    it "受け入れ可のサイズに該当する犬種が存在しなければfalseを返す" do
      small_dog

      hotel.accepts_large_dogs = true
      hotel.save!

      expect(hotel.accepts_any_dog?).to be false
    end

    it "サイズ別設定がすべて不可でも個別に受け入れ可ならtrueを返す" do
      hotel.save!

      HotelDogAcceptance.create!(
        hotel: hotel,
        dog_breed: large_dog,
        accepted: true
      )

      expect(hotel.accepts_any_dog?).to be true
    end

    it "サイズ別設定が可でも該当犬種がすべて個別に不可ならfalseを返す" do
      hotel.accepts_large_dogs = true
      hotel.save!

      labrador = DogBreed.create!(
        name: "ラブラドールレトリバー",
        size: :large
      )

      [ large_dog, labrador ].each do |dog_breed|
        HotelDogAcceptance.create!(
          hotel: hotel,
          dog_breed: dog_breed,
          accepted: false
        )
      end

      expect(hotel.accepts_any_dog?).to be false
    end

    it "受け入れ可と不可が混在していても1種類以上受け入れ可ならtrueを返す" do
      hotel.save!

      HotelDogAcceptance.create!(
        hotel: hotel,
        dog_breed: large_dog,
        accepted: false
      )

      HotelDogAcceptance.create!(
        hotel: hotel,
        dog_breed: medium_dog,
        accepted: true
      )

      expect(hotel.accepts_any_dog?).to be true
    end
  end

  describe "公開・非公開scope" do
    let!(:unpublished_hotel) do
      hotel.tap(&:save!)
    end

    let!(:published_hotel) do
      small_dog

      record = Hotel.create!(
        prefecture: prefecture,
        name: "公開テストホテル",
        address: "東京都八王子市",
        accepts_small_dogs: true
      )

      create_hotel_image(record)

      record.reload
      record.update!(published: true)

      record
    end

    it "publishedは公開済みの宿のみを取得する" do
      expect(Hotel.published).to contain_exactly(
        published_hotel
      )
    end

    it "unpublishedは非公開の宿のみを取得する" do
      expect(Hotel.unpublished).to contain_exactly(
        unpublished_hotel
      )
    end
  end

  describe "関連付け" do
    before do
      hotel.save!
    end

    it "関連する都道府県を取得できる" do
      expect(hotel.reload.prefecture).to eq(
        prefecture
      )
    end

    it "関連するHotelExperienceを取得できる" do
      hotel_experience = HotelExperience.create!(
        hotel: hotel,
        experience: experience,
        description: "ドッグランを利用できます"
      )

      expect(
        hotel.hotel_experiences.reload
      ).to contain_exactly(hotel_experience)
    end

    it "中間テーブルを通じてExperienceを取得できる" do
      HotelExperience.create!(
        hotel: hotel,
        experience: experience,
        description: "ドッグランを利用できます"
      )

      expect(
        hotel.experiences.reload
      ).to contain_exactly(experience)
    end

    it "関連するHotelDogAcceptanceを取得できる" do
      acceptance = HotelDogAcceptance.create!(
        hotel: hotel,
        dog_breed: large_dog,
        accepted: true
      )

      expect(
        hotel.hotel_dog_acceptances.reload
      ).to contain_exactly(acceptance)
    end

    it "関連するHotelFaqを取得できる" do
      faq = HotelFaq.create!(
        hotel: hotel,
        question: "駐車場はありますか？",
        answer: "無料駐車場があります。"
      )

      expect(
        hotel.hotel_faqs.reload
      ).to contain_exactly(faq)
    end

    it "関連するHotelImageを取得できる" do
      hotel_image = create_hotel_image(hotel)

      expect(
        hotel.hotel_images.reload
      ).to contain_exactly(hotel_image)
    end
  end

  describe "削除処理" do
    it "宿の関連データを削除しマスターデータと別の宿を保持する" do
      hotel.save!

      hotel_experience = HotelExperience.create!(
        hotel: hotel,
        experience: experience,
        description: "ドッグランを利用できます"
      )

      acceptance = HotelDogAcceptance.create!(
        hotel: hotel,
        dog_breed: large_dog,
        accepted: true
      )

      faq = HotelFaq.create!(
        hotel: hotel,
        question: "駐車場はありますか？",
        answer: "無料駐車場があります。"
      )

      hotel_image = create_hotel_image(
        hotel,
        experience: experience
      )

      another_hotel = Hotel.create!(
        prefecture: prefecture,
        name: "別のテストホテル",
        address: "東京都八王子市"
      )

      another_experience = HotelExperience.create!(
        hotel: another_hotel,
        experience: experience,
        description: "別の宿のドッグランです"
      )

      another_acceptance = HotelDogAcceptance.create!(
        hotel: another_hotel,
        dog_breed: large_dog,
        accepted: false
      )

      another_faq = HotelFaq.create!(
        hotel: another_hotel,
        question: "駐車場はありますか？",
        answer: "有料駐車場があります。"
      )

      another_image = create_hotel_image(
        another_hotel,
        experience: experience
      )

      expect {
        hotel.destroy!
      }.to change(Hotel, :count).by(-1)
        .and change(HotelExperience, :count).by(-1)
        .and change(HotelDogAcceptance, :count).by(-1)
        .and change(HotelFaq, :count).by(-1)
        .and change(HotelImage, :count).by(-1)
        .and change(ActiveStorage::Attachment, :count).by(-1)
        .and change(Prefecture, :count).by(0)
        .and change(Experience, :count).by(0)
        .and change(DogBreed, :count).by(0)

      expect(Hotel.exists?(hotel.id)).to be false
      expect(HotelExperience.exists?(hotel_experience.id)).to be false
      expect(HotelDogAcceptance.exists?(acceptance.id)).to be false
      expect(HotelFaq.exists?(faq.id)).to be false
      expect(HotelImage.exists?(hotel_image.id)).to be false

      expect(Prefecture.exists?(prefecture.id)).to be true
      expect(Experience.exists?(experience.id)).to be true
      expect(DogBreed.exists?(large_dog.id)).to be true

      expect(Hotel.exists?(another_hotel.id)).to be true
      expect(HotelExperience.exists?(another_experience.id)).to be true
      expect(HotelDogAcceptance.exists?(another_acceptance.id)).to be true
      expect(HotelFaq.exists?(another_faq.id)).to be true
      expect(HotelImage.exists?(another_image.id)).to be true

      expect(another_image.reload.image).to be_attached
    end
  end
end
