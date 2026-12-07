class DogBreed < ApplicationRecord
    enum :size, {
        small: 0,
        medium: 1,
        large: 2,
        giant: 3
    }, validate: true, prefix: true

    validates :name, presence: true, uniqueness: true
end
