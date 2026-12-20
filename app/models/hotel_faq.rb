class HotelFaq < ApplicationRecord
    belongs_to :hotel

    validates :question, presence: true
    validates :answer, presence: true

    validates :sort_order, numericality: {
        only_integer: true,
        greater_than_or_equal_to: 1,
        less_than_or_equal_to: 2_147_483_647 }
end
