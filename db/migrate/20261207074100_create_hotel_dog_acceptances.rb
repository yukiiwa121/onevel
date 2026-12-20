class CreateHotelDogAcceptances < ActiveRecord::Migration[8.0]
  def change
    create_table :hotel_dog_acceptances do |t|
      t.references :hotel, null: false, foreign_key: true, index: false
      t.references :dog_breed, null: false, foreign_key: true
      t.integer :max_dogs
      t.boolean :accepted, null: false
      t.text :weight_limit
      t.text :notes

      t.timestamps
    end

    add_index :hotel_dog_acceptances,
               [ :hotel_id, :dog_breed_id ],
               unique: true

    add_check_constraint :hotel_dog_acceptances,
                          "max_dogs >= 1",
                          name: "hotel_dog_acceptances_max_dogs_check"
  end
end
