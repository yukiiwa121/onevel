class CreateHotelExperiences < ActiveRecord::Migration[8.0]
  def change
    create_table :hotel_experiences do |t|
      t.references :hotel, null: false, foreign_key: true, index: false
      t.references :experience, null: false, foreign_key: true

      t.text :description, null: false

      t.timestamps
    end

    add_index :hotel_experiences,
               [ :hotel_id, :experience_id ],
               unique: true
  end
end
