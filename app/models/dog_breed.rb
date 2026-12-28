class DogBreed < ApplicationRecord
    has_many :hotel_dog_acceptances, dependent: :restrict_with_error
    has_many :dog_profiles, dependent: :restrict_with_error

    enum :size, {
        small: 0,
        medium: 1,
        large: 2,
        giant: 3
    }, validate: true, prefix: true

    validates :name, presence: true, uniqueness: true
end
