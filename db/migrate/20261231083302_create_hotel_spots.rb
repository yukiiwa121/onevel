class CreateHotelSpots < ActiveRecord::Migration[8.1]
  def change
    create_table :hotel_spots do |t|
      t.references :hotel, null: false, foreign_key: true
      t.references :spot, null: false, foreign_key: true
      t.integer :sort_order, null: false, default: 0

      t.timestamps
    end

    add_index :hotel_spots, [ :hotel_id, :spot_id ], unique: true
  end
end
