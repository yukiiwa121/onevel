class Hotel < ApplicationRecord
    DOG_ACCEPTANCE_ATTRIBUTES = %i[
        accepts_small_dogs
        accepts_medium_dogs
        accepts_large_dogs
        accepts_giant_dogs
    ].freeze

    COORDINATE_ATTRIBUTES = %i[
        latitude
        longitude
    ].freeze

    belongs_to :prefecture

    has_many :hotel_experiences, dependent: :destroy
    has_many :experiences, through: :hotel_experiences
    has_many :hotel_dog_acceptances, dependent: :destroy
    has_many :hotel_faqs, dependent: :destroy
    has_many :hotel_images, dependent: :destroy

    validates :name, presence: true
    validates :address, presence: true

    validates :latitude,
               numericality: {
                    greater_than_or_equal_to: -90,
                    less_than_or_equal_to: 90
                },
                allow_nil: true

    validates :longitude,
               numericality: {
                    greater_than_or_equal_to: -180,
                    less_than_or_equal_to: 180
                },
                allow_nil: true

    validates :accepts_small_dogs,
              :accepts_medium_dogs,
              :accepts_large_dogs,
              :accepts_giant_dogs,
              :published,
              inclusion: { in: [true, false] }
    
    validate :validate_published_images, if: :published?
    validate :validate_dog_acceptance_values
    validate :validate_coordinate_values
    
    scope :published, -> { where(published: true) }
    scope :unpublished, -> { where(published: false)}

    private

    def validate_coordinate_values
        COORDINATE_ATTRIBUTES.each do |attribute|
            value = read_attribute_before_type_cast(attribute)

            next unless value == true || value == false

            errors.add(
                attribute,
                "数値で入力してください"
            )
        end
    end

    def validate_published_images
        unless hotel_images.any? { |hotel_image| hotel_image.image.attached? }
            errors.add(
                :published,
                "宿を公開するには最低1枚の画像を登録してください")
        end
    end

    def validate_dog_acceptance_values
        DOG_ACCEPTANCE_ATTRIBUTES.each do |attribute|
            value = read_attribute_before_type_cast(attribute)

            next if [true, false, "true", "false"].include?(value)

            errors.add(
                attribute,
                "受け入れ可否はtrueまたはfalseで指定してください")
        end
    end

end
