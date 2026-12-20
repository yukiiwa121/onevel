class CreateDogBreeds < ActiveRecord::Migration[8.0]
  def change
    create_table :dog_breeds do |t|
      t.string :name, null: false
      t.integer :size, null: false

      t.timestamps
    end

    add_index :dog_breeds, :name, unique: true

    add_check_constraint :dog_breeds,
                          "size IN (0, 1, 2, 3)",
                          name: "dog_breeds_size_check"
  end
end
