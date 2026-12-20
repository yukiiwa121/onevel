class CreateHotelFaqs < ActiveRecord::Migration[8.0]
  def change
    create_table :hotel_faqs do |t|
      t.references :hotel, null: false, foreign_key: true, index: false
      t.text :question, null: false
      t.text :answer, null: false
      t.integer :sort_order, null: false, default: 1

      t.timestamps
    end

    add_index :hotel_faqs, [ :hotel_id, :sort_order ]

    add_check_constraint :hotel_faqs,
                          "sort_order >= 1",
                          name: "hotel_faqs_sort_order_check"
  end
end
