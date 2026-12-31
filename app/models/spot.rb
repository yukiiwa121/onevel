require "uri"

class Spot < ApplicationRecord
  COORDINATE_ATTRIBUTES = %i[
    latitude
    longitude
  ].freeze

  ALLOWED_URL_SCHEMES = %w[http https].freeze

  belongs_to :prefecture
  belongs_to :experience, optional: true
  belongs_to :spot_category

  has_many :hotel_spots, dependent: :destroy
  has_many :hotels, through: :hotel_spots

  validates :name, presence: true

  validates :latitude,
            numericality: {
              greater_than_or_equal_to: -90,
              less_than_or_equal_to: 90
            },
            allow_nil: true

  validates :longitude,
            numericality: {
              greater_than_or_equal_to: -180,
              less_than_or_equal_to: 180
            },
            allow_nil: true

  validates :published, inclusion: { in: [ true, false ] }

  validate :validate_coordinate_values
  validate :validate_website_url

  scope :published, -> { where(published: true) }
  scope :unpublished, -> { where(published: false) }

  private

  def validate_coordinate_values
    COORDINATE_ATTRIBUTES.each do |attribute|
      value = read_attribute_before_type_cast(attribute)
      next unless value == true || value == false

      errors.add(attribute, "数値で入力してください")
    end
  end

  def validate_website_url
    return if website_url.nil? || website_url == ""
    return if valid_http_url?(website_url)

    errors.add(
      :website_url,
      "有効なHTTPまたはHTTPSのURLを入力してください"
    )
  end

  def valid_http_url?(value)
    return false if value.match?(/[[:space:][:cntrl:]\\]/)

    uri = URI.parse(value)

    ALLOWED_URL_SCHEMES.include?(uri.scheme) &&
      uri.host.present? &&
      uri.userinfo.nil?
  rescue URI::InvalidURIError
    false
  end
end
