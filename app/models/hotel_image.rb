class HotelImage < ApplicationRecord
    MAX_IMAGES = 20
    MAX_FILE_SIZE = 5.megabytes
    MAX_IMAGE_PIXELS = 40_000_000
    ALLOWED_CONTENT_TYPES = %w[
      image/jpeg
      image/png
      image/webp
    ].freeze

    belongs_to :hotel
    belongs_to :experience, optional: true

    has_one_attached :image

    validates :sort_order, numericality: {
        only_integer: true,
        greater_than_or_equal_to: 1,
        less_than_or_equal_to: 2_147_483_647 }

    validates :is_primary, inclusion: { in: [ true, false ] }
    validate :validate_is_primary_value

    validates :hotel_id,
               uniqueness: {
                    conditions: -> { where(is_primary: true) },
                    message: "メイン画像はすでに登録されています" },
                    if: :is_primary?

    validate :validate_image
    validate :validate_image_count
    validate :validate_experience

    private

    def validate_image
        unless image.attached?
            errors.add(:image, "を添付してください")
            return
        end

        unless ALLOWED_CONTENT_TYPES.include?(image.content_type)
         errors.add(:image, "JPEG・PNG・WebP形式で登録してください")
        end

        if image.byte_size > MAX_FILE_SIZE
          errors.add(:image, "ファイル容量は5MB以下にしてください")
        end
    end

    def validate_image_count
        return unless hotel
        existing_images = hotel.hotel_images.where.not(id: id)
        if existing_images.count >= MAX_IMAGES
            errors.add(:base, "画像は1宿につき最大#{MAX_IMAGES}枚まで登録できます")
        end
    end

    def validate_experience
        return if experience_id.nil? || hotel.nil?

        unless hotel.hotel_experiences.exists?(experience_id: experience_id)
            errors.add(:experience, "は宿に登録されているカテゴリーから選択してください")
        end
    end

    def validate_is_primary_value
        return if [ true, false, "true", "false" ].include?(
            is_primary_before_type_cast)

        errors.add(
            :is_primary,
            "メイン画像の指定はtrueまたはfalseで指定してください")
    end
end
