class DogProfile < ApplicationRecord
  MAX_DOGS = 3
  MAX_MEMO_LENGTH = 1000
  MAX_FILE_SIZE = 5.megabytes
  MAX_IMAGE_PIXELS = 40_000_000

  ALLOWED_CONTENT_TYPES = %w[
    image/jpeg
    image/png
    image/webp
  ].freeze

  belongs_to :user
  belongs_to :dog_breed

  has_one_attached :photo

  enum :gender, {
    male: 0,
    female: 1
  }, validate: { allow_nil: true }, prefix: true

  validates :name, presence: true, length: { maximum: 50 }

  validates :birthday, presence: true

  validates :weight,
            numericality: {
              greater_than: 0,
              less_than_or_equal_to: 999.99
            },
            allow_nil: true

  validates :travel_memo, :travel_notes,
            length: { maximum: MAX_MEMO_LENGTH }

  validate :birthday_not_in_future
  validate :within_dog_limit, on: :create
  validate :validate_photo

  private

  def birthday_not_in_future
    return if birthday.blank?

    if birthday > Date.current
      errors.add(:birthday, "は未来の日付を指定できません")
    end
  end

  def within_dog_limit
    return if user.blank?

    if user.dog_profiles.count >= MAX_DOGS
      errors.add(:base, "愛犬プロフィールは最大#{MAX_DOGS}頭まで登録できます")
    end
  end

  def validate_photo
    return unless photo.attached?

    unless ALLOWED_CONTENT_TYPES.include?(photo.content_type)
      errors.add(:photo, "JPEG・PNG・WebP形式で登録してください")
    end

    if photo.byte_size > MAX_FILE_SIZE
      errors.add(:photo, "ファイル容量は5MB以下にしてください")
    end
  end
end
