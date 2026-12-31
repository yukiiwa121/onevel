require "uri"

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

    URL_ATTRIBUTES = %i[
        reservation_url
        website_url
    ].freeze

    ALLOWED_URL_SCHEMES = %w[http https].freeze

    DOG_SIZE_ACCEPTANCE_ATTRIBUTES = {
        "small" => :accepts_small_dogs,
        "medium" => :accepts_medium_dogs,
        "large" => :accepts_large_dogs,
        "giant" => :accepts_giant_dogs
    }.freeze

    belongs_to :prefecture

    has_many :hotel_experiences, dependent: :destroy
    has_many :experiences, through: :hotel_experiences
    has_many :hotel_dog_acceptances, dependent: :destroy
    has_many :hotel_faqs, dependent: :destroy
    has_many :hotel_images, dependent: :destroy
    has_many :hotel_spots, dependent: :destroy
    has_many :spots, through: :hotel_spots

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
              inclusion: { in: [ true, false ] }

    validate :validate_published_images, if: :published?
    validate :validate_published_dog_acceptance, if: :published?
    validate :validate_dog_acceptance_values
    validate :validate_coordinate_values
    validate :validate_urls

    scope :published, -> { where(published: true) }
    scope :unpublished, -> { where(published: false) }
    scope :accepting_dog_breed, ->(dog_breed) {
        acceptances = HotelDogAcceptance.where(
            dog_breed_id: dog_breed.id
        )

        size_attribute = DOG_SIZE_ACCEPTANCE_ATTRIBUTES.fetch(
            dog_breed.size
        )

        where(
            id: acceptances.where(accepted: true).select(:hotel_id)
        ).or(
            where.not(
                id: acceptances.select(:hotel_id)
            ).where(size_attribute => true)
        )
    }

    def accepts_dog_breed?(dog_breed)
        acceptance = hotel_dog_acceptances.find_by(
            dog_breed_id: dog_breed.id
        )
        return acceptance.accepted if acceptance

        attribute = DOG_SIZE_ACCEPTANCE_ATTRIBUTES.fetch(
            dog_breed.size
        )

        public_send(attribute)
    end

    def accepts_any_dog?
        acceptances = hotel_dog_acceptances
                        .pluck(:dog_breed_id, :accepted)
                        .to_h
        DogBreed.all.any? do |dog_breed|
            acceptances.fetch(dog_breed.id) do
                attribute = DOG_SIZE_ACCEPTANCE_ATTRIBUTES.fetch(
                    dog_breed.size
                )

            public_send(attribute)
            end
        end
    end

    private

    def validate_urls
        URL_ATTRIBUTES.each do |attribute|
            value = public_send(attribute)

            next if value.nil? || value == ""
            next if valid_http_url?(value)

            errors.add(
                attribute,
                "有効なHTTPまたはHTTPSのURLを入力してください"
            )
        end
    end

    def valid_http_url?(value)
        return false if value.match?(/[[:space:][:cntrl:]\\]/)

        uri = URI.parse(value)

        ALLOWED_URL_SCHEMES.include?(uri.scheme) &&
            uri.host.present? &&
            uri.userinfo.nil?
     rescue URI::InvalidURIError
        false
    end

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

    def validate_published_dog_acceptance
        unless accepts_any_dog?
            errors.add(
                :published,
                "宿を公開するには受け入れ可能な犬種を1種類以上設定してください"
            )
        end
    end

    def validate_dog_acceptance_values
        DOG_ACCEPTANCE_ATTRIBUTES.each do |attribute|
            value = read_attribute_before_type_cast(attribute)

            next if [ true, false, "true", "false" ].include?(value)

            errors.add(
                attribute,
                "受け入れ可否はtrueまたはfalseで指定してください")
        end
    end
end
