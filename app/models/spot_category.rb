class SpotCategory < ApplicationRecord
  has_many :spots, dependent: :restrict_with_error

  validates :name, presence: true, uniqueness: true

  validates :slug,
            presence: true,
            uniqueness: true,
            format: { with: /\A[a-z0-9]+(?:_[a-z0-9]+)*\z/ }
            
  validates :icon, presence: true

  validates :color,
            presence: true,
            format: { with: /\A#[0-9a-fA-F]{6}\z/ }

  validates :sort_order,
            numericality: {
              only_integer: true,
              greater_than_or_equal_to: 0
            }
end