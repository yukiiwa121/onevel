class HotelSpot < ApplicationRecord
  belongs_to :hotel
  belongs_to :spot

  validates :spot_id, uniqueness: { scope: :hotel_id }

  validates :sort_order,
            numericality: {
              only_integer: true,
              greater_than_or_equal_to: 0
            }

  scope :ordered, -> { order(:sort_order, :id) }
end
