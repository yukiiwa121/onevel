require 'rails_helper'
require 'tmpdir'
require 'tempfile'

RSpec.describe HotelImage, type: :model do
  around do |example|
    service = ActiveStorage::Blob.service

    unless Rails.env.test? &&
           service.is_a?(ActiveStorage::Service::DiskService) &&
           service.name.to_s == "test"
      raise "テスト用ストレージ以外では実行できません"
    end

    original_root = service.root

    Dir.mktmpdir("onevel-hotel-image-test-") do |directory|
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

  let(:hotel_image) do
    build_hotel_image
  end

  def build_hotel_image(
    target_hotel: hotel,
    filename: "valid.jpg",
    content_type: "image/jpeg",
    **attributes
  )
    record = HotelImage.new(
      hotel: target_hotel,
      **attributes
    )

    path = Rails.root.join(
      "spec/fixtures/files",
      filename
    )

    record.image.attach(
      io: StringIO.new(File.binread(path)),
      filename: filename,
      content_type: content_type
    )

    record
  end

  def create_hotel_image(**attributes)
    build_hotel_image(**attributes).tap(&:save!)
  end

  describe "基本バリデーション" do
    it "正常な画像データは有効である" do
      expect(hotel_image).to be_valid
    end

    it "宿が未指定の場合は無効である" do
      hotel_image.hotel = nil

      expect(hotel_image).not_to be_valid
      expect(hotel_image.errors[:hotel]).to include(
        "must exist"
      )
    end

    it "キャプションが未指定でも有効である" do
      hotel_image.caption = nil

      expect(hotel_image).to be_valid
    end

    it "画像ファイルが未添付の場合は無効である" do
      record = HotelImage.new(hotel: hotel)

      expect(record).not_to be_valid
      expect(record.errors[:image]).to include(
        "を添付してください"
      )
    end
  end

  describe "ファイル形式の検証" do
    {
      "valid.jpg" => "image/jpeg",
      "valid.png" => "image/png",
      "valid.webp" => "image/webp"
    }.each do |filename, content_type|
      it "#{content_type}形式の画像を保存できる" do
        record = build_hotel_image(
          filename: filename,
          content_type: content_type
        )

        expect(record).to be_valid

        record.save!

        expect(record.reload.image).to be_attached
        expect(record.image.content_type).to eq(
          content_type
        )
      end
    end

    it "許可されていないファイル形式は無効である" do
      record = build_hotel_image(
        filename: "invalid.txt",
        content_type: "text/plain"
      )

      expect(record).not_to be_valid
      expect(record.errors[:image]).to include(
        "JPEG・PNG・WebP形式で登録してください"
      )
    end
  end

  describe "ファイル容量の検証" do
    it "最大ファイル容量が5MBに設定されている" do
      expect(HotelImage::MAX_FILE_SIZE).to eq(
        5_242_880
      )
    end

    [
      [ 5_242_880, true ],
      [ 5_242_881, false ]
    ].each do |byte_size, expected|
      it "#{byte_size}バイトの画像の有効性は#{expected}である" do
        Tempfile.create([ "hotel-image-size", ".jpg" ]) do |file|
          file.binmode

          file.write(
            File.binread(
              Rails.root.join(
                "spec/fixtures/files/valid.jpg"
              )
            )
          )

          file.truncate(byte_size)
          file.rewind

          record = HotelImage.new(hotel: hotel)

          record.image.attach(
            io: file,
            filename: "size-test.jpg",
            content_type: "image/jpeg"
          )

          expect(record.image.byte_size).to eq(byte_size)
          expect(record.valid?).to eq(expected)

          unless expected
            expect(record.errors[:image]).to include(
              "ファイル容量は5MB以下にしてください"
            )
          end
        end
      end
    end
  end

describe "画像登録枚数の制限" do
  it "最大登録枚数が20枚に設定されている" do
    expect(HotelImage::MAX_IMAGES).to eq(20)
  end

  it "1宿につき最大枚数まで画像を登録できる" do
    (HotelImage::MAX_IMAGES - 1).times do
      create_hotel_image
    end

    expect {
      create_hotel_image
    }.to change(HotelImage, :count).by(1)

    expect(hotel.hotel_images.count).to eq(HotelImage::MAX_IMAGES)
  end

  it "最大枚数を超える画像は登録できない" do
    HotelImage::MAX_IMAGES.times do
      create_hotel_image
    end

    record = build_hotel_image

    expect(record).not_to be_valid
    expect(record.errors[:base]).to include(
      "画像は1宿につき最大#{HotelImage::MAX_IMAGES}枚まで登録できます"
    )

    expect {
      expect(record.save).to be false
    }.not_to change(HotelImage, :count)

    expect(hotel.hotel_images.count).to eq(HotelImage::MAX_IMAGES)
  end

  it "最大枚数登録済みでも既存画像を編集できる" do
    records = Array.new(HotelImage::MAX_IMAGES) do
      create_hotel_image
    end

    record = records.first

    record.assign_attributes(
      caption: "更新後のキャプション",
      sort_order: 3
    )

    expect(record).to be_valid

    expect {
      record.save!
    }.not_to change(HotelImage, :count)

    expect(record.reload.caption).to eq(
      "更新後のキャプション"
    )

    expect(record.sort_order).to eq(3)
    expect(hotel.hotel_images.count).to eq(HotelImage::MAX_IMAGES)
  end
end

  describe "sort_orderの値の検証" do
    it "表示順を指定しない場合は初期値の1で保存される" do
      expect(hotel_image.sort_order).to eq(1)

      hotel_image.save!

      expect(hotel_image.reload.sort_order).to eq(1)
    end

    [ 1, 2, "3", 2_147_483_647 ].each do |value|
      it "#{value.inspect}は有効である" do
        hotel_image.sort_order = value

        expect(hotel_image).to be_valid

        hotel_image.save!

        expect(
          hotel_image.reload.sort_order
        ).to eq(value.to_i)
      end
    end

    [ nil, 0, -1, 1.5, 2_147_483_648 ].each do |value|
      it "#{value.inspect}は無効である" do
        hotel_image.sort_order = value

        expect(hotel_image).not_to be_valid
        expect(
          hotel_image.errors[:sort_order]
        ).not_to be_empty
      end
    end

    it "同じ宿に同じ表示順の画像を登録できる" do
      first_image = create_hotel_image(sort_order: 1)

      second_image = build_hotel_image(sort_order: 1)

      expect {
        second_image.save!
      }.to change(HotelImage, :count).by(1)

      expect(first_image.reload.sort_order).to eq(1)
      expect(second_image.reload.sort_order).to eq(1)
    end
  end

  describe "is_primaryの値の検証" do
    it "メイン画像を指定しない場合はfalseで保存される" do
      expect(hotel_image.is_primary).to be false

      hotel_image.save!

      expect(hotel_image.reload.is_primary).to be false
    end

    [
      [ true, true ],
      [ false, false ],
      [ "true", true ],
      [ "false", false ]
    ].each do |value, expected|
      it "#{value.inspect}は有効である" do
        hotel_image.is_primary = value

        expect(hotel_image).to be_valid

        hotel_image.save!

        expect(
          hotel_image.reload.is_primary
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
        hotel_image.is_primary = value

        expect(hotel_image).not_to be_valid
        expect(
          hotel_image.errors[:is_primary]
        ).to include(
          "メイン画像の指定はtrueまたはfalseで指定してください"
        )
      end
    end
  end

  describe "メイン画像の重複登録制限" do
    it "同じ宿に複数のメイン画像を登録できない" do
      create_hotel_image(is_primary: true)

      second_image = build_hotel_image(
        is_primary: true
      )

      expect(second_image).not_to be_valid
      expect(
        second_image.errors[:hotel_id]
      ).to include(
        "メイン画像はすでに登録されています"
      )
    end

    it "メイン画像と通常画像を同じ宿に登録できる" do
      create_hotel_image(is_primary: true)

      normal_image = build_hotel_image(
        is_primary: false
      )

      expect {
        normal_image.save!
      }.to change(HotelImage, :count).by(1)

      expect(
        hotel.hotel_images.where(is_primary: true).count
      ).to eq(1)

      expect(
        hotel.hotel_images.where(is_primary: false).count
      ).to eq(1)
    end

    it "異なる宿にそれぞれメイン画像を登録できる" do
      first_image = create_hotel_image(
        is_primary: true
      )

      another_hotel = Hotel.create!(
        prefecture: prefecture,
        name: "別のテストホテル",
        address: "東京都八王子市",
        published: false
      )

      second_image = build_hotel_image(
        target_hotel: another_hotel,
        is_primary: true
      )

      expect {
        second_image.save!
      }.to change(HotelImage, :count).by(1)

      expect(first_image.reload.is_primary).to be true
      expect(second_image.reload.is_primary).to be true
    end

    it "メイン画像を登録しなくても有効である" do
      2.times do
        create_hotel_image(is_primary: false)
      end

      expect(hotel.hotel_images.count).to eq(2)

      expect(
        hotel.hotel_images.where(is_primary: true)
      ).to be_empty
    end

    it "既存のメイン画像を編集できる" do
      record = create_hotel_image(
        is_primary: true
      )

      record.caption = "更新後のメイン画像"

      expect(record).to be_valid

      expect {
        record.save!
      }.not_to change(HotelImage, :count)

      expect(record.reload.caption).to eq(
        "更新後のメイン画像"
      )
      expect(record.is_primary).to be true
    end
  end

  describe "体験カテゴリーとの関連付け" do
    it "体験カテゴリーが未指定でも有効である" do
      hotel_image.experience = nil

      expect(hotel_image).to be_valid

      hotel_image.save!

      expect(hotel_image.reload.experience).to be_nil
    end

    it "宿に登録済みの体験カテゴリーを指定できる" do
      HotelExperience.create!(
        hotel: hotel,
        experience: experience,
        description: "ドッグランを利用できます"
      )

      hotel_image.experience = experience

      expect(hotel_image).to be_valid

      hotel_image.save!

      expect(hotel_image.reload.experience).to eq(
        experience
      )
    end

    it "宿に未登録の体験カテゴリーは指定できない" do
      hotel_image.experience = experience

      expect(hotel_image).not_to be_valid
      expect(
        hotel_image.errors[:experience]
      ).to include(
        "は宿に登録されているカテゴリーから選択してください"
      )
    end

    it "別の宿にのみ登録されているカテゴリーは指定できない" do
      another_hotel = Hotel.create!(
        prefecture: prefecture,
        name: "別のテストホテル",
        address: "東京都八王子市",
        published: false
      )

      HotelExperience.create!(
        hotel: another_hotel,
        experience: experience,
        description: "ドッグランを利用できます"
      )

      hotel_image.experience = experience

      expect(hotel_image).not_to be_valid
      expect(
        hotel_image.errors[:experience]
      ).to include(
        "は宿に登録されているカテゴリーから選択してください"
      )
    end
  end

  describe "画像ファイルの保存・取得" do
    it "関連する宿と保存された画像ファイルを取得できる" do
      hotel_image.save!
      hotel_image.reload

      expect(hotel_image.hotel).to eq(hotel)
      expect(hotel_image.image).to be_attached

      blob = hotel_image.image.blob

      expect(blob.filename.to_s).to eq("valid.jpg")
      expect(blob.content_type).to eq("image/jpeg")

      expect(blob.service.exist?(blob.key)).to be true

      expect(blob.download).to eq(
        File.binread(
          Rails.root.join(
            "spec/fixtures/files/valid.jpg"
          )
        )
      )
    end
  end

  describe "削除処理" do
    before do
      HotelExperience.create!(
        hotel: hotel,
        experience: experience,
        description: "ドッグランを利用できます"
      )
    end

    it "画像のみを削除しても宿・カテゴリー・他の画像は保持される" do
      first_image = create_hotel_image(
        experience: experience
      )

      second_image = create_hotel_image(
        experience: experience
      )

      expect {
        first_image.destroy!
      }.to change(HotelImage, :count).by(-1)
        .and change(Hotel, :count).by(0)
        .and change(Experience, :count).by(0)
        .and change(HotelExperience, :count).by(0)
        .and change(ActiveStorage::Attachment, :count).by(-1)

      expect(HotelImage.exists?(first_image.id)).to be false
      expect(HotelImage.exists?(second_image.id)).to be true
      expect(Hotel.exists?(hotel.id)).to be true
      expect(Experience.exists?(experience.id)).to be true

      expect(second_image.reload.image).to be_attached
    end

    it "宿を削除すると関連する画像も削除される" do
      first_image = create_hotel_image(
        experience: experience
      )

      second_image = create_hotel_image

      expect {
        hotel.destroy!
      }.to change(Hotel, :count).by(-1)
        .and change(HotelImage, :count).by(-2)
        .and change(Experience, :count).by(0)
        .and change(HotelExperience, :count).by(-1)
        .and change(ActiveStorage::Attachment, :count).by(-2)

      expect(Hotel.exists?(hotel.id)).to be false
      expect(HotelImage.exists?(first_image.id)).to be false
      expect(HotelImage.exists?(second_image.id)).to be false
      expect(Experience.exists?(experience.id)).to be true
    end
  end
end
