class CreateSpotCategories < ActiveRecord::Migration[8.1]
  def change
    create_table :spot_categories do |t|
      t.string :name, null: false
      t.string :slug, null: false
      t.string :icon, null: false
      t.string :color, null: false
      t.integer :sort_order, null: false, default: 0

      t.timestamps
    end

    add_index :spot_categories, :name, unique: true
    add_index :spot_categories, :slug, unique: true
  end
end
