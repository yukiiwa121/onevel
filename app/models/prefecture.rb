class Prefecture < ApplicationRecord
    has_many :hotels, dependent: :restrict_with_error
    has_many :spots, dependent: :restrict_with_error

    enum :region, {
        hokkaido: 0,
        tohoku: 1,
        kanto: 2,
        chubu: 3,
        kinki: 4,
        chugoku: 5,
        shikoku: 6,
        kyusyu_okinawa: 7
    }, validate: true, prefix: true

    validates :name, presence: true, uniqueness: true
end
