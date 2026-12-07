class HotelDogAcceptance < ApplicationRecord
    belongs_to :hotel
    belongs_to :dog_breed

    validates :dog_breed_id, uniqueness: { scope: :hotel_id }

    validates :accepted, inclusion: { in: [true, false] }

    validates :max_dogs,
               numericality: {
                 only_integer: true,
                 greater_than_or_equal_to: 1
            },
            allow_nil: true
end
