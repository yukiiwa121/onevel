class CreateSpots < ActiveRecord::Migration[8.1]
  def change
    create_table :spots do |t|
      t.references :prefecture, null: false, foreign_key: true
      t.references :experience, null: true, foreign_key: true
      t.references :spot_category, null: false, foreign_key: true

      t.string :name, null: false
      t.string :address
      t.decimal :latitude, precision: 10, scale: 7
      t.decimal :longitude, precision: 10, scale: 7
      t.text :description
      t.string :website_url
      t.boolean :published, null: false, default: false

      t.timestamps
    end
  end
end
