# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_31_083302) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "dog_breeds", force: :cascade do |t|
    t.string "name", null: false
    t.integer "size", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_dog_breeds_on_name", unique: true
    t.check_constraint "size = ANY (ARRAY[0, 1, 2, 3])", name: "dog_breeds_size_check"
  end

  create_table "dog_profiles", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "dog_breed_id", null: false
    t.string "name", limit: 50, null: false
    t.integer "gender"
    t.date "birthday", null: false
    t.decimal "weight", precision: 5, scale: 2
    t.text "travel_memo"
    t.text "travel_notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["dog_breed_id"], name: "index_dog_profiles_on_dog_breed_id"
    t.index ["user_id"], name: "index_dog_profiles_on_user_id"
    t.check_constraint "gender = ANY (ARRAY[0, 1])", name: "dog_profiles_gender_check"
    t.check_constraint "weight > 0::numeric", name: "dog_profiles_weight_check"
  end

  create_table "experiences", force: :cascade do |t|
    t.string "name", null: false
    t.string "slug", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_experiences_on_name", unique: true
    t.index ["slug"], name: "index_experiences_on_slug", unique: true
  end

  create_table "hotel_dog_acceptances", force: :cascade do |t|
    t.bigint "hotel_id", null: false
    t.bigint "dog_breed_id", null: false
    t.integer "max_dogs"
    t.boolean "accepted", null: false
    t.text "weight_limit"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["dog_breed_id"], name: "index_hotel_dog_acceptances_on_dog_breed_id"
    t.index ["hotel_id", "dog_breed_id"], name: "index_hotel_dog_acceptances_on_hotel_id_and_dog_breed_id", unique: true
    t.check_constraint "max_dogs >= 1", name: "hotel_dog_acceptances_max_dogs_check"
  end

  create_table "hotel_experiences", force: :cascade do |t|
    t.bigint "hotel_id", null: false
    t.bigint "experience_id", null: false
    t.text "description", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["experience_id"], name: "index_hotel_experiences_on_experience_id"
    t.index ["hotel_id", "experience_id"], name: "index_hotel_experiences_on_hotel_id_and_experience_id", unique: true
  end

  create_table "hotel_faqs", force: :cascade do |t|
    t.bigint "hotel_id", null: false
    t.text "question", null: false
    t.text "answer", null: false
    t.integer "sort_order", default: 1, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["hotel_id", "sort_order"], name: "index_hotel_faqs_on_hotel_id_and_sort_order"
    t.check_constraint "sort_order >= 1", name: "hotel_faqs_sort_order_check"
  end

  create_table "hotel_images", force: :cascade do |t|
    t.bigint "hotel_id", null: false
    t.bigint "experience_id"
    t.text "caption"
    t.integer "sort_order", default: 1, null: false
    t.boolean "is_primary", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["experience_id"], name: "index_hotel_images_on_experience_id"
    t.index ["hotel_id", "sort_order"], name: "index_hotel_images_on_hotel_id_and_sort_order"
    t.index ["hotel_id"], name: "index_hotel_images_on_primary_hotel", unique: true, where: "(is_primary = true)"
    t.check_constraint "sort_order >= 1", name: "hotel_images_sort_order_check"
  end

  create_table "hotel_spots", force: :cascade do |t|
    t.bigint "hotel_id", null: false
    t.bigint "spot_id", null: false
    t.integer "sort_order", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["hotel_id", "spot_id"], name: "index_hotel_spots_on_hotel_id_and_spot_id", unique: true
    t.index ["hotel_id"], name: "index_hotel_spots_on_hotel_id"
    t.index ["spot_id"], name: "index_hotel_spots_on_spot_id"
  end

  create_table "hotels", force: :cascade do |t|
    t.bigint "prefecture_id", null: false
    t.string "name", null: false
    t.text "description"
    t.string "address", null: false
    t.string "phone"
    t.decimal "latitude", precision: 10, scale: 7
    t.decimal "longitude", precision: 10, scale: 7
    t.text "price_summary"
    t.text "dog_additional_fee"
    t.string "check_in"
    t.string "check_out"
    t.text "dog_stay_conditions"
    t.boolean "accepts_small_dogs", default: false, null: false
    t.boolean "accepts_medium_dogs", default: false, null: false
    t.boolean "accepts_large_dogs", default: false, null: false
    t.boolean "accepts_giant_dogs", default: false, null: false
    t.text "facilities"
    t.text "amenities"
    t.text "parking_info"
    t.text "access_info"
    t.text "dog_facilities"
    t.text "dog_amenities"
    t.boolean "published", default: false, null: false
    t.string "reservation_url"
    t.string "website_url"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["prefecture_id"], name: "index_hotels_on_prefecture_id"
    t.check_constraint "latitude >= '-90'::integer::numeric AND latitude <= 90::numeric", name: "hotels_latitude_check"
    t.check_constraint "longitude >= '-180'::integer::numeric AND longitude <= 180::numeric", name: "hotels_longitude_check"
  end

  create_table "prefectures", force: :cascade do |t|
    t.string "name", null: false
    t.integer "region", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_prefectures_on_name", unique: true
    t.check_constraint "region = ANY (ARRAY[0, 1, 2, 3, 4, 5, 6, 7])", name: "prefectures_region_check"
  end

  create_table "spot_categories", force: :cascade do |t|
    t.string "name", null: false
    t.string "slug", null: false
    t.string "icon", null: false
    t.string "color", null: false
    t.integer "sort_order", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_spot_categories_on_name", unique: true
    t.index ["slug"], name: "index_spot_categories_on_slug", unique: true
  end

  create_table "spots", force: :cascade do |t|
    t.bigint "prefecture_id", null: false
    t.bigint "experience_id"
    t.bigint "spot_category_id", null: false
    t.string "name", null: false
    t.string "address"
    t.decimal "latitude", precision: 10, scale: 7
    t.decimal "longitude", precision: 10, scale: 7
    t.text "description"
    t.string "website_url"
    t.boolean "published", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["experience_id"], name: "index_spots_on_experience_id"
    t.index ["prefecture_id"], name: "index_spots_on_prefecture_id"
    t.index ["spot_category_id"], name: "index_spots_on_spot_category_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "name", null: false
    t.string "email", null: false
    t.string "password_digest", null: false
    t.integer "role", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.check_constraint "role = ANY (ARRAY[0, 1, 2])", name: "users_role_check"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "dog_profiles", "dog_breeds"
  add_foreign_key "dog_profiles", "users"
  add_foreign_key "hotel_dog_acceptances", "dog_breeds"
  add_foreign_key "hotel_dog_acceptances", "hotels"
  add_foreign_key "hotel_experiences", "experiences"
  add_foreign_key "hotel_experiences", "hotels"
  add_foreign_key "hotel_faqs", "hotels"
  add_foreign_key "hotel_images", "experiences"
  add_foreign_key "hotel_images", "hotels"
  add_foreign_key "hotel_spots", "hotels"
  add_foreign_key "hotel_spots", "spots"
  add_foreign_key "hotels", "prefectures"
  add_foreign_key "spots", "experiences"
  add_foreign_key "spots", "prefectures"
  add_foreign_key "spots", "spot_categories"
end
