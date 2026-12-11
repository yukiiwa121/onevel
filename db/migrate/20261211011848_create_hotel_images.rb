class CreateHotelImages < ActiveRecord::Migration[8.0]
  def change
    create_table :hotel_images do |t|
      t.timestamps
    end
  end
end
