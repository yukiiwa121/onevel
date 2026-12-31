class CreateDogProfiles < ActiveRecord::Migration[8.1]
  def change
    create_table :dog_profiles do |t|
      t.references :user, null: false, foreign_key: true
      t.references :dog_breed, null: false, foreign_key: true

      t.string :name, null: false, limit: 50
      t.integer :gender
      t.date :birthday, null: false
      t.decimal :weight, precision: 5, scale: 2
      t.text :travel_memo
      t.text :travel_notes

      t.timestamps
    end

    add_check_constraint :dog_profiles,
                         "gender IN (0, 1)",
                         name: "dog_profiles_gender_check"

    add_check_constraint :dog_profiles,
                         "weight > 0",
                         name: "dog_profiles_weight_check"
  end
end
