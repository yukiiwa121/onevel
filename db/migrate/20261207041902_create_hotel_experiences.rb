class CreateHotelExperiences < ActiveRecord::Migration[8.0]
  def change
    create_table :hotel_experiences do |t|
      t.references :hotel, null: false, foreign_key: true, index: false
      t.references :hetels,
      t.timestamps
    end
  end
end
