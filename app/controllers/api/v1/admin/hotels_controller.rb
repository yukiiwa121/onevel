require "vips"
module Api
    module V1
        module Admin
            class HotelsController < BaseController
                NESTED_ATTRIBUTES = %i[
                    hotel_experiences
                    hotel_dog_acceptances
                    hotel_faqs
                    hotel_images
                    spot_ids
                ].freeze

                UPDATE_NESTED_ATTRIBUTES = (
                    NESTED_ATTRIBUTES + %i[
                        existing_hotel_images
                        deleted_hotel_image_ids
                    ]
                ).freeze

                MAX_BIGINT_ID = 9_223_372_036_854_775_807

                class ImageUploadError < StandardError
                end

                def index
                    hotels = Hotel.includes(:prefecture)
                                .order(updated_at: :desc, id: :desc)

                    if params[:keyword].present?
                        keyword = ActiveRecord::Base.sanitize_sql_like(
                            params[:keyword].to_s.strip
                        )

                        hotels = hotels.where(
                            "hotels.name ILIKE ?", "%#{keyword}%"
                        )
                    end

                    case params[:published]
                    when "true"
                        hotels = hotels.published
                    when "false"
                        hotels = hotels.unpublished
                    end

                    page = [ params[:page].to_s.to_i, 1 ].max

                    hotels = hotels.page(page).per(20)

                    render json: {
                        hotels: hotels.map do |hotel|
                            {
                                id: hotel.id,
                                name: hotel.name,
                                prefecture_name: hotel.prefecture.name,
                                address: hotel.address,
                                published: hotel.published,
                                updated_at: hotel.updated_at
                            }
                        end,
                        pagination: {
                            current_page: hotels.current_page,
                            per_page: hotels.limit_value,
                            total_count: hotels.total_count,
                            total_pages: hotels.total_pages
                        }
                    }, status: :ok
                end

                def show
                    hotel = Hotel.includes(
                        :hotel_experiences,
                        :hotel_dog_acceptances,
                        :hotel_faqs,
                        hotel_images: { image_attachment: :blob }
                    ).find(params[:id])

                    render json: {
                        hotel: hotel_detail_json(hotel)
                    }, status: :ok
                 rescue ActiveRecord::RecordNotFound
                    render json: {
                        error: "宿が見つかりませんでした"
                    }, status: :not_found
                end

                def create
                    uploaded_blobs =[]
                    registration_completed = false
                    error_prefix = "hotel"

                    hotel = Hotel.new(hotel_params)

                    hotel_experiences = hotel_experiences_params
                    hotel_dog_acceptances = hotel_dog_acceptances_params
                    hotel_faqs = hotel_faqs_params
                    hotel_images = hotel_images_params
                    spot_ids = hotel_spot_ids_params

                    prepared_images = prepare_uploaded_images!(
                        hotel_images,
                        uploaded_blobs
                    ) do |index|
                        error_prefix = "hotel.hotel_images.#{index}"
                    end

                    Hotel.transaction do
                        error_prefix = "hotel"

                        hotel.save!

                        hotel_experiences.each_pair do |index, attributes|
                            error_prefix = "hotel.hotel_experiences.#{index}"

                            hotel.hotel_experiences.create!(attributes)
                        end

                        hotel_dog_acceptances.each_pair do |index, attributes|
                            error_prefix = "hotel.hotel_dog_acceptances.#{index}"

                            hotel.hotel_dog_acceptances.create!(attributes)
                        end

                        hotel_faqs.each_pair do |index, attributes|
                            error_prefix = "hotel.hotel_faqs.#{index}"

                            hotel.hotel_faqs.create!(attributes)
                        end

                        error_prefix = "hotel"

                        replace_hotel_spots!(hotel, spot_ids)

                        prepared_images.each_pair do |index, prepared_image|
                            error_prefix = "hotel.hotel_images.#{index}"

                            hotel_image = hotel.hotel_images.build(
                                prepared_image.fetch(:attributes)
                            )

                            hotel_image.image.attach(
                                prepared_image.fetch(:blob)
                            )

                            hotel_image.save!
                        end

                        error_prefix = "hotel"

                        update_published!(hotel)
                    end

                    registration_completed = true

                    render json: {
                        message: "宿を登録しました",
                        hotel: {
                            id: hotel.id,
                            name: hotel.name,
                            published: hotel.published
                        }
                    }, status: :created

                    rescue ImageUploadError => e
                        render json: {
                            error: "宿の登録に失敗しました",
                            errors: [
                                {
                                        field: "#{error_prefix}.image",
                                        message: e.message
                                }
                                ]
                            }, status: :service_unavailable

                    rescue ActiveRecord::RecordInvalid => e
                        render json: {
                            error: "宿の登録に失敗しました",
                            errors: e.record.errors.map do |error|
                            { field: "#{error_prefix}.#{error.attribute}",
                              message: error.message }
                            end
                        }, status: :unprocessable_content
                        ensure
                            unless registration_completed
                                cleanup_uploaded_blobs(uploaded_blobs)
                            end
                        end

                def update
                    uploaded_blobs = []
                    update_completed = false
                    error_prefix = "hotel"

                    hotel = Hotel.find(params[:id])

                    attributes = hotel_params(partial: true)

                    hotel_experiences = hotel_experiences_update_params
                    hotel_dog_acceptances = hotel_dog_acceptances_update_params
                    hotel_faqs = hotel_faqs_update_params
                    spot_ids = hotel_spot_ids_params

                    existing_images = existing_hotel_images_params
                    deleted_ids = deleted_hotel_image_ids_params
                    new_images = hotel_images_params

                    prepared_images = prepare_uploaded_images!(
                        new_images,
                        uploaded_blobs
                    ) do |index|
                        error_prefix = "hotel.hotel_images.#{index}"
                    end

                    hotel.with_lock do
                        error_prefix = "hotel.hotel_images"

                        validate_image_update_targets!(
                            hotel,
                            existing_images,
                            deleted_ids,
                            new_images
                        )

                        error_prefix = "hotel"

                        original_published = hotel.published

                        hotel.assign_attributes(attributes)
                        hotel.published = false
                        hotel.save!

                        replace_hotel_experiences!(
                            hotel,
                            hotel_experiences
                        ) do |index|
                            error_prefix = "hotel.hotel_experiences.#{index}"
                        end

                        replace_hotel_dog_acceptances!(
                            hotel,
                            hotel_dog_acceptances
                        ) do |index|
                            error_prefix = "hotel.hotel_dog_acceptances.#{index}"
                        end

                        replace_hotel_faqs!(
                            hotel,
                            hotel_faqs
                        ) do |index|
                            error_prefix = "hotel.hotel_faqs.#{index}"
                        end

                        error_prefix = "hotel"

                        replace_hotel_spots!(hotel, spot_ids)

                        error_prefix = "hotel.deleted_hotel_image_ids"

                        delete_hotel_images!(hotel, deleted_ids)

                        update_existing_hotel_images!(
                            hotel,
                            existing_images
                        ) do |index|
                            error_prefix = "hotel.existing_hotel_images.#{index}"
                        end

                        create_uploaded_hotel_images!(
                            hotel,
                            prepared_images
                        ) do |index|
                            error_prefix = "hotel.hotel_images.#{index}"
                        end

                        error_prefix = "hotel"

                        hotel.reload

                        update_published!(
                            hotel,
                            default: original_published
                        )
                    end

                    update_completed = true

                    render json: {
                        message: "宿情報を更新しました",
                        hotel: {
                            id: hotel.id,
                            name: hotel.name,
                            published: hotel.published
                        }
                    }, status: :ok

                 rescue ImageUploadError => e
                    render json: {
                        error: "宿情報の更新に失敗しました",
                        errors: [
                            {
                                field: "#{error_prefix}.image",
                                message: e.message
                            }
                        ]
                    }, status: :service_unavailable

                 rescue ActiveRecord::RecordNotFound
                    render json: {
                        error: "宿が見つかりませんでした"
                    }, status: :not_found

                 rescue ActiveRecord::RecordInvalid => e
                    render json: {
                        error: "宿情報の更新に失敗しました",
                        errors: e.record.errors.map do |error|
                            {
                                field: "#{error_prefix}.#{error.attribute}",
                                message: error.message
                            }
                        end
                    }, status: :unprocessable_content

                 ensure
                    unless update_completed
                        cleanup_uploaded_blobs(uploaded_blobs)
                    end
                end

                def destroy
                    hotel = Hotel.find(params[:id])

                    hotel.with_lock do
                        hotel.destroy!
                    end

                    render json: {
                        message: "宿情報を削除しました"
                    }, status: :ok

                 rescue ActiveRecord::RecordNotFound
                    render json: {
                        error: "宿が見つかりませんでした"
                    }, status: :not_found

                 rescue ActiveRecord::RecordNotDestroyed
                    render json: {
                        error: "宿情報の削除に失敗しました"
                    }, status: :unprocessable_content
                end

                private

                def hotel_detail_json(hotel)
                    hotel.as_json(
                        only: %i[
                            id
                            name
                            prefecture_id
                            address
                            description
                            phone
                            latitude
                            longitude
                            price_summary
                            dog_additional_fee
                            check_in
                            check_out
                            dog_stay_conditions
                            accepts_small_dogs
                            accepts_medium_dogs
                            accepts_large_dogs
                            accepts_giant_dogs
                            facilities
                            amenities
                            parking_info
                            access_info
                            dog_facilities
                            dog_amenities
                            reservation_url
                            website_url
                            published
                        ]
                    ).merge(
                        spot_ids: hotel.hotel_spots.ordered.pluck(:spot_id),

                        hotel_experiences: hotel.hotel_experiences.as_json(
                            only: %i[id experience_id description]
                        ),
                        hotel_dog_acceptances: hotel.hotel_dog_acceptances.as_json(
                            only: %i[
                                id
                                dog_breed_id
                                accepted
                                max_dogs
                                weight_limit
                                notes
                            ]
                        ),
                        hotel_faqs: hotel.hotel_faqs.sort_by { |faq|
                            [ faq.sort_order, faq.id ]
                        }.as_json(
                            only: %i[id question answer sort_order]
                        ),
                        hotel_images: hotel.hotel_images.sort_by { |hotel_image|
                            [ hotel_image.sort_order, hotel_image.id ]
                        }.map do |hotel_image|
                            {
                                id: hotel_image.id,
                                image_url: rails_blob_path(
                                    hotel_image.image,
                                    only_path: true
                                ),
                                experience_id: hotel_image.experience_id,
                                caption: hotel_image.caption,
                                sort_order: hotel_image.sort_order,
                                is_primary: hotel_image.is_primary
                            }
                        end
                    )
                end

                def validate_id_param!(payload, attribute, prefix, allow_blank: false)
                    value = payload[attribute]

                    return if allow_blank && (value.nil? || value == "")

                    valid = case value
                    when Integer
                                value.between?(1, MAX_BIGINT_ID)
                    when String
                                value.match?(/\A[1-9][0-9]{0,18}\z/) &&
                                value.to_i <= MAX_BIGINT_ID
                    else
                                false
                    end
                    return if valid

                    raise ActionController::BadRequest,
                            "#{prefix}.#{attribute}は正の整数で指定してください"
                end

                def validate_scalar_params!(payload, prefix, except: [])
                    payload.each_pair do |key, value|
                        next if except.include?(key.to_sym)

                        if value.is_a?(Array) ||
                            value.is_a?(ActionController::Parameters)

                            raise ActionController::BadRequest,
                                "#{prefix}.#{key}の送信形式が正しくありません"
                        end
                    end
                end

                def hotel_payload
                    payload = params.require(:hotel)

                    unless payload.is_a?(ActionController::Parameters)
                        raise ActionController::BadRequest
                            "宿情報の送信形式が正しくありません"
                    end

                    payload
                end

                def published_param(default: false)
                    hotel_payload.fetch(:published, default)
                end

                def update_published!(hotel, default: false)
                    case published_param(default: default)
                    when true, "true"
                        hotel.update!(published: true)
                    when false, "false"
                        hotel.update!(published: false)
                    else
                        hotel.errors.add(
                            :published,
                            "公開状態はtrueまたはfalseで指定してください")

                        raise ActiveRecord::RecordInvalid.new(hotel)
                    end
                end

                def hotel_experiences_params
                    experiences = hotel_payload[:hotel_experiences]

                    return ActionController::Parameters.new if experiences.nil?

                    unless experiences.is_a?(ActionController::Parameters)
                        raise ActionController::BadRequest,
                                "体験カテゴリーの送信形式が正しくありません"
                    end

                    experiences.each_pair do |index, attributes|
                        unless index.match?(/\A[0-9]+\z/) &&
                            attributes.is_a?(ActionController::Parameters)
                         raise ActionController::BadRequest,
                            "体験カテゴリーのデータ形式が正しくありません"
                        end

                        validate_scalar_params!(
                            attributes,
                            "hotel.hotel_experiences.#{index}"
                        )

                        validate_id_param!(
                            attributes,
                            :experience_id,
                            "hotel.hotel_experiences.#{index}"
                        )
                    end

                    hotel_payload.permit(
                        hotel_experiences: [
                            :experience_id,
                            :description
                        ]).fetch(
                            :hotel_experiences,
                            ActionController::Parameters.new
                            )
                end

                def hotel_dog_acceptances_params
                    acceptances = hotel_payload[:hotel_dog_acceptances]

                    return ActionController::Parameters.new if acceptances.nil?

                    unless acceptances.is_a?(ActionController::Parameters)
                        raise ActionController::BadRequest,
                            "犬種別受け入れ条件の送信形式が正しくありません"
                    end

                    acceptances.each_pair do |index, attributes|
                        unless index.match?(/\A[0-9]+\z/) &&
                            attributes.is_a?(ActionController::Parameters)
                         raise ActionController::BadRequest,
                            "犬種別受け入れ条件のデータ形式が正しくありません"
                        end

                        validate_scalar_params!(
                            attributes,
                            "hotel.hotel_dog_acceptances.#{index}"
                        )

                        validate_id_param!(
                            attributes,
                            :dog_breed_id,
                            "hotel.hotel_dog_acceptances.#{index}"
                        )
                    end

                    hotel_payload.permit(
                        hotel_dog_acceptances: [
                            :dog_breed_id,
                            :accepted,
                            :max_dogs,
                            :weight_limit,
                            :notes ]
                        ).fetch(
                            :hotel_dog_acceptances,
                            ActionController::Parameters.new)
                end

                def hotel_faqs_params
                    faqs = hotel_payload[:hotel_faqs]

                    return ActionController::Parameters.new if faqs.nil?

                    unless faqs.is_a?(ActionController::Parameters)
                        raise ActionController::BadRequest,
                            "FAQの送信形式が正しくありません"
                    end

                    faqs.each_pair do |index, attributes|
                        unless index.match?(/\A[0-9]+\z/) &&
                            attributes.is_a?(ActionController::Parameters)
                         raise ActionController::BadRequest,
                            "FAQのデータ形式が正しくありません"
                        end

                        validate_scalar_params!(
                            attributes,
                            "hotel.hotel_faqs.#{index}"
                        )
                    end

                    hotel_payload.permit(
                        hotel_faqs: [
                            :question,
                            :answer,
                            :sort_order ]
                            ).fetch(
                                :hotel_faqs,
                                ActionController::Parameters.new)
                end

                def hotel_images_params
                    images = hotel_payload[:hotel_images]

                    return ActionController::Parameters.new if images.nil?

                    unless images.is_a?(ActionController::Parameters)
                        raise ActionController::BadRequest,
                            "宿画像の送信形式が正しくありません"
                    end

                    images.each_pair do |index, attributes|
                        unless index.match?(/\A[0-9]+\z/) &&
                            attributes.is_a?(ActionController::Parameters)
                         raise ActionController::BadRequest,
                            "宿画像のデータ形式が正しくありません"
                        end

                        validate_scalar_params!(
                            attributes,
                            "hotel.hotel_images.#{index}"
                        )

                        validate_id_param!(
                            attributes,
                            :experience_id,
                            "hotel.hotel_images.#{index}",
                            allow_blank: true
                        )
                    end

                    hotel_payload.permit(
                        hotel_images: [
                            :image,
                            :experience_id,
                            :caption,
                            :sort_order,
                            :is_primary ]
                            ).fetch(
                                :hotel_images,
                                ActionController::Parameters.new)
                end

                def cleanup_uploaded_blobs(uploaded_blobs)
                    uploaded_blobs.reverse_each do |blob|
                        begin
                            next if blob.attachments.exists?

                            blob.delete
                            blob.destroy!
                        rescue StandardError => e
                            Rails.logger.error(
                                "[HotelImageCleanup] " \
                                "blob_id=#{blob.id} "\
                                "key=#{blob.key} "\
                                "error=#{e.class.name}"
                            )
                        end
                    end
                end

                def validate_image_count!(images_params)
                    return if images_params.keys.size <= HotelImage::MAX_IMAGES

                    hotel_image = HotelImage.new

                    hotel_image.errors.add(
                        :base,
                        "画像は1宿につき最大#{HotelImage::MAX_IMAGES}枚まで登録できます"
                    )

                    raise ActiveRecord::RecordInvalid.new(hotel_image)
                end

                def prepare_uploaded_images!(images_params, uploaded_blobs)
                    if images_params.keys.size > HotelImage::MAX_IMAGES
                        yield images_params.keys.fetch(HotelImage::MAX_IMAGES)

                        validate_image_count!(images_params)
                    end

                    prepared_images = {}

                    images_params.each_pair do |index, attributes|
                        yield index

                        hotel_image = HotelImage.new(
                            attributes.except(:image)
                        )
                        uploaded_image = attributes[:image]

                        validate_uploaded_image!(hotel_image, uploaded_image)

                        prepared_images[index] = attributes.except(:image)
                    end

                    images_params.each_pair do |index, attributes|
                        yield index

                        blob = upload_image_blob!(
                            attributes[:image],
                            uploaded_blobs
                        )

                        prepared_images[index] = {
                            attributes: prepared_images.fetch(index),
                            blob: blob
                        }
                    end

                    prepared_images
                end

                def upload_image_blob!(uploaded_image, uploaded_blobs)
                    io = uploaded_image.tempfile

                    begin
                        io.rewind

                        blob = ActiveStorage::Blob.create_after_unfurling!(
                            io: io,
                            filename: uploaded_image.original_filename,
                            content_type: uploaded_image.content_type
                        )

                        uploaded_blobs << blob

                        io.rewind

                        begin
                        blob.upload_without_unfurling(io)
                        rescue StandardError => e
                            Rails.logger.error(
                                "[HotelImageUpload] " \
                                "blob_id=#{blob.id} "\
                                "key=#{blob.key} " \
                                "error=#{e.class.name}"
                            )

                         raise ImageUploadError,
                            "画像の保存に失敗しました。時間をおいて再度お試しください"
                        end

                        blob
                    ensure
                        io.rewind
                    end
                end

                def validate_uploaded_image!(hotel_image, uploaded_image)
                    unless uploaded_image.is_a?(ActionDispatch::Http::UploadedFile)
                        hotel_image.errors.add(
                            :image,
                            "画像ファイルを添付してください")
                         raise ActiveRecord::RecordInvalid.new(hotel_image)
                    end

                    if uploaded_image.size > HotelImage::MAX_FILE_SIZE
                        hotel_image.errors.add(
                            :image,
                            "ファイル容量は5MB以下にしてください")

                        raise ActiveRecord::RecordInvalid.new(hotel_image)
                    end

                    io = uploaded_image.tempfile

                    begin
                        io.rewind

                        detected_type = Marcel::MimeType.for(io)

                        unless HotelImage::ALLOWED_CONTENT_TYPES.include?(detected_type)
                            hotel_image.errors.add(
                                :image,
                                "JPEG・PNG・WebP形式で登録してください")

                                raise ActiveRecord::RecordInvalid.new(hotel_image)
                        end

                        io.rewind

                        decoded_image = Vips::Image.new_from_buffer(
                            io.read,
                            "",
                            access: :sequential,
                            fail_on: :warning)

                        if decoded_image.width * decoded_image.height >
                            HotelImage::MAX_IMAGE_PIXELS

                          hotel_image.errors.add(
                            :image,
                            "画像は4000万画素以下にしてください")

                            raise ActiveRecord::RecordInvalid.new(hotel_image)
                        end

                        decoded_image.avg

                    rescue Vips::Error
                        hotel_image.errors.add(
                            :image,
                            "正常な画像ファイルを添付してください")

                         raise ActiveRecord::RecordInvalid.new(hotel_image)

                    ensure
                        io.rewind
                    end
                end

                def hotel_params(partial: false)
                 validate_scalar_params!(
                    hotel_payload,
                    "hotel",
                    except: partial ? UPDATE_NESTED_ATTRIBUTES : NESTED_ATTRIBUTES
                    )

                    if !partial || hotel_payload.key?(:prefecture_id)
                        validate_id_param!(
                            hotel_payload,
                            :prefecture_id,
                            "hotel"
                        )
                    end

                 hotel_payload.permit(
                    :name,
                    :prefecture_id,
                    :address,
                    :description,
                    :phone,
                    :latitude,
                    :longitude,
                    :price_summary,
                    :dog_additional_fee,
                    :check_in,
                    :check_out,
                    :dog_stay_conditions,
                    :accepts_small_dogs,
                    :accepts_medium_dogs,
                    :accepts_large_dogs,
                    :accepts_giant_dogs,
                    :facilities,
                    :amenities,
                    :parking_info,
                    :access_info,
                    :dog_facilities,
                    :dog_amenities,
                    :reservation_url,
                    :website_url
                    )
                end

                def hotel_experiences_update_params
                    return nil unless hotel_payload.key?(:hotel_experiences)

                    return ActionController::Parameters.new if
                        hotel_payload[:hotel_experiences] == ""

                    hotel_experiences_params
                end

                def hotel_dog_acceptances_update_params
                    return nil unless hotel_payload.key?(:hotel_dog_acceptances)

                    return ActionController::Parameters.new if
                        hotel_payload[:hotel_dog_acceptances] == ""

                    hotel_dog_acceptances_params
                end

                def hotel_faqs_update_params
                    return nil unless hotel_payload.key?(:hotel_faqs)

                    return ActionController::Parameters.new if
                        hotel_payload[:hotel_faqs] == ""

                    hotel_faqs_params
                end

                def replace_hotel_experiences!(hotel, experiences)
                    return if experiences.nil?

                    hotel.hotel_experiences.destroy_all

                    experiences.each_pair do |index, attributes|
                        yield index

                        hotel.hotel_experiences.create!(attributes)
                    end

                    experience_ids = hotel.hotel_experiences.pluck(:experience_id)

                    hotel.hotel_images
                        .where.not(experience_id: nil)
                        .where.not(experience_id: experience_ids)
                        .update_all(experience_id: nil)
                end

                def replace_hotel_dog_acceptances!(hotel, acceptances)
                    return if acceptances.nil?

                    hotel.hotel_dog_acceptances.destroy_all

                    acceptances.each_pair do |index, attributes|
                        yield index

                        hotel.hotel_dog_acceptances.create!(attributes)
                    end
                end

                def replace_hotel_faqs!(hotel, faqs)
                    return if faqs.nil?

                    hotel.hotel_faqs.destroy_all

                    faqs.each_pair do |index, attributes|
                        yield index

                        hotel.hotel_faqs.create!(attributes)
                    end
                end

                def existing_hotel_images_params
                    images = hotel_payload[:existing_hotel_images]

                    return ActionController::Parameters.new if images.nil?

                    unless images.is_a?(ActionController::Parameters)
                        raise ActionController::BadRequest,
                            "既存画像の送信形式が正しくありません"
                    end

                    images.each_pair do |index, attributes|
                        unless index.match?(/\A[0-9]+\z/) &&
                            attributes.is_a?(ActionController::Parameters)
                            raise ActionController::BadRequest,
                                "既存画像のデータ形式が正しくありません"
                        end

                        validate_scalar_params!(
                            attributes,
                            "hotel.existing_hotel_images.#{index}"
                        )

                        validate_id_param!(
                            attributes,
                            :id,
                            "hotel.existing_hotel_images.#{index}"
                        )

                        if attributes.key?(:experience_id)
                            validate_id_param!(
                                attributes,
                                :experience_id,
                                "hotel.existing_hotel_images.#{index}",
                                allow_blank: true
                            )
                        end
                    end

                    hotel_payload.permit(
                        existing_hotel_images: [
                            :id,
                            :experience_id,
                            :caption,
                            :sort_order,
                            :is_primary
                        ]
                    ).fetch(
                        :existing_hotel_images,
                        ActionController::Parameters.new
                    )
                end

                def deleted_hotel_image_ids_params
                    ids = hotel_payload[:deleted_hotel_image_ids]

                    return [] if ids.nil?

                    unless ids.is_a?(Array)
                        raise ActionController::BadRequest,
                            "削除対象画像の送信形式が正しくありません"
                    end

                    ids.map.with_index do |id, index|
                        validate_id_param!(
                            { id: id },
                            :id,
                            "hotel.deleted_hotel_image_ids.#{index}"
                        )

                        id.to_i
                    end.uniq
                end

                def validate_image_update_targets!(
                    hotel,
                    existing_images,
                    deleted_ids,
                    new_images
                 )
                    current_ids = hotel.hotel_images.pluck(:id)

                    update_ids = existing_images.values.map do |attributes|
                        attributes[:id].to_i
                    end

                    if update_ids.size != update_ids.uniq.size
                        raise ActionController::BadRequest,
                            "同じ画像が複数回指定されています"
                    end

                    unless (update_ids & deleted_ids).empty?
                        raise ActionController::BadRequest,
                            "更新対象と削除対象の画像が重複しています"
                    end

                    unless ((update_ids + deleted_ids) - current_ids).empty?
                        raise ActionController::BadRequest,
                            "対象の宿に登録されていない画像が指定されています"
                    end

                    final_count = current_ids.size -
                                deleted_ids.size +
                                new_images.keys.size

                    if final_count > HotelImage::MAX_IMAGES
                        hotel_image = HotelImage.new

                        hotel_image.errors.add(
                            :base,
                            "画像は1宿につき最大#{HotelImage::MAX_IMAGES}枚まで登録できます"
                        )

                        raise ActiveRecord::RecordInvalid.new(hotel_image)
                    end
                end

                def delete_hotel_images!(hotel, deleted_ids)
                    return if deleted_ids.empty?

                    hotel.hotel_images
                        .where(id: deleted_ids)
                        .each(&:destroy!)
                end

                def update_existing_hotel_images!(hotel, existing_images)
                    ordered_images = existing_images.each_pair.to_a.sort_by do |_, attributes|
                        [ true, "true" ].include?(attributes[:is_primary]) ? 1 : 0
                    end

                    ordered_images.each do |index, attributes|
                        yield index

                        hotel_image = hotel.hotel_images.find(
                            attributes[:id]
                        )

                        hotel_image.update!(
                            attributes.except(:id)
                        )
                    end
                end

                def create_uploaded_hotel_images!(hotel, prepared_images)
                    prepared_images.each_pair do |index, prepared_image|
                        yield index

                        hotel_image = hotel.hotel_images.build(
                            prepared_image.fetch(:attributes)
                        )

                        hotel_image.image.attach(
                            prepared_image.fetch(:blob)
                        )

                        hotel_image.save!
                    end
                end

                def replace_hotel_spots!(hotel, spot_ids)
                        return if spot_ids.nil?

                        existing_ids = hotel.hotel_spots.pluck(:spot_id)

                        available_ids = Spot.where(id: spot_ids)
                                            .where(
                                                "published = ? OR id IN (?)",
                                                true,
                                                existing_ids
                                            )
                                            .pluck(:id)

                        unless (spot_ids - available_ids).empty?
                            hotel.errors.add(
                                :spot_ids,
                                "選択できない周辺スポットが含まれています"
                            )

                            raise ActiveRecord::RecordInvalid.new(hotel)
                        end

                        hotel.hotel_spots.destroy_all
                            spot_ids.each_with_index do |spot_id, index|
                              hotel.hotel_spots.create!(
                                spot_id: spot_id,
                                sort_order: index
                            )
                        end
                end

                def hotel_spot_ids_params
                    payload = hotel_payload

                    return nil unless payload.key?(:spot_ids)

                    spot_ids = payload[:spot_ids]

                    return [] if spot_ids == ""

                    unless spot_ids.is_a?(Array)
                        raise ActionController::BadRequest,
                            "hotel.spot_idsは配列で指定してください"
                    end

                    ids = spot_ids.map do |value|
                        validate_id_param!(
                            { spot_id: value },
                            :spot_id,
                            "hotel.spot_ids"
                        )

                        value.to_i
                    end

                    if ids.uniq.length != ids.length
                        raise ActionController::BadRequest,
                            "周辺スポットが重複しています"
                    end

                    ids
                end
            end
        end
    end
end
