class Hotel < ApplicationRecord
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
    
    scope :published, -> { where(published: true) }
    scope :unpublished, -> { where(published: false)}

    private

    def validate_published_images
        unless hotel_images.any? { |hotel_image| hotel_image.image.attached? }
            errors.add(
                :published,
                "宿を公開するには最低1枚の画像を登録してください")
        end
    end
end
