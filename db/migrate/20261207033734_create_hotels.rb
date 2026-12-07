class CreateHotels < ActiveRecord::Migration[8.0]
  def change
    create_table :hotels do |t|
      t.references :prefecture, null: false, foreign_key: true

      t.string :name, null: false
      t.text :description
      t.string :address, null: false
      t.string :phone

      t.decimal :latitude, precision: 10, scale: 7
      t.decimal :longitude, precision: 10, scale: 7

      t.text :price_summary
      t.text :dog_additional_fee

      t.string :check_in
      t.string :check_out

      t.text :dog_stay_conditions

      t.boolean :accepts_small_dogs, null: false, default: false
      t.boolean :accepts_medium_dogs, null: false, default: false
      t.boolean :accepts_large_dogs, null: false, default: false
      t.boolean :accepts_giant_dogs, null: false, default: false

      t.text :facilities
      t.text :amenities
      t.text :parking_info
      t.text :access_info

      t.text :dog_facilities
      t.text :dog_amenities

      t.boolean :published, null: false, default: false

      t.string :reservation_url
      t.string :website_url

      t.timestamps
    end

    add_check_constraint :hotels,
                          "latitude BETWEEN -90 AND 90",
                          name: "hotels_latitude_check"

    add_check_constraint :hotels,
                          "longitude BETWEEN -180 AND 180",
                          name: "hotels_longitude_check"
  end
end
