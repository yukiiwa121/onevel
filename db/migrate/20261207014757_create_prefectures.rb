class CreatePrefectures < ActiveRecord::Migration[8.0]
  def change
    create_table :prefectures do |t|
      t.string :name, null: false
      t.integer :region, null: false

      t.timestamps
    end

    add_index :prefectures, :name, unique: true

    add_check_constraint :prefectures,
                         "region IN (0, 1, 2, 3, 4, 5, 6, 7)",
                         name: "prefectures_region_check"
  end
end
