class HotelExperience < ApplicationRecord
    belongs_to :hotel
    belongs_to :experience

    validates :description, presence: true
    validates :experience_id, uniqueness: { scope: :hotel_id }
end
