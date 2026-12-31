class Experience < ApplicationRecord
    has_many :hotel_experiences, dependent: :restrict_with_error
    has_many :hotels, through: :hotel_experiences
    has_many :hotel_images, dependent: :restrict_with_error
    has_many :spots, dependent: :restrict_with_error

    validates :name, presence: true, uniqueness: true

    validates :slug, presence: true, uniqueness: true,
                     format: { with: /\A[a-z0-9]+(?:-[a-z0-9]+)*\z/ }
end
