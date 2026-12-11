class CreateHotelImages < ActiveRecord::Migration[8.0]
  def change
    create_table :hotel_images do |t|
      t.references :hotel, null: false, foreign_key: true, index: false
      t.references :experience, foreign_key: true
      t.text :caption
      t.integer :sort_order, null: false, default: 1
      t.boolean :is_primary, null: false, default: false
      t.timestamps
    end

    add_index :hotel_images, [:hotel_id, :sort_order]

    add_index :hotel_images,
              :hotel_id,
              unique: true,
              where: "is_primary = TRUE",
              name: "index_hotel_images_on_primary_hotel"
    
    add_check_constraint :hotel_images,
                         "sort_order >= 1",
                         name: "hotel_images_sort_order_check"
  end
end
