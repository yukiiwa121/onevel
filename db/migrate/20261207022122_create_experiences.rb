class CreateExperiences < ActiveRecord::Migration[8.0]
  def change
    create_table :experiences do |t|
      t.string :name, null: false
      t.string :slug, null: false

      t.timestamps
    end

    add_index :experiences, :name, unique: true
    add_index :experiences, :slug, unique: true
  end
end
