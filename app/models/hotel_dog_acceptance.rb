class HotelDogAcceptance < ApplicationRecord
    belongs_to :hotel
    belongs_to :dog_breed

    validates :dog_breed_id, uniqueness: { scope: :hotel_id }
    validates :accepted, inclusion: { in: [true, false] }
    validate :validate_accepted_value

    validates :max_dogs,
               numericality: {
                 only_integer: true,
                 greater_than_or_equal_to: 1,
                 less_than_or_equal_to: 2_147_483_647
            },
            allow_nil: true
    
    validates :max_dogs, :weight_limit, :notes,
              absence: {
                message: "受け入れ不可の場合は入力できません"},
              if: -> { accepted == false }

    private

    def validate_accepted_value
      return if [true, false, "true", "false"].include?(
        accepted_before_type_cast)
      
      errors.add(:accepted, "受け入れ可否はtrueまたはfalseで指定してください")
    end

end
