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
                ].freeze

                MAX_BIGINT_ID = 9_223_372_036_854_775_807

                def create
                    hotel = Hotel.new(hotel_params)
                    error_prefix = "hotel"

                    Hotel.transaction do
                        hotel.save!

                        hotel_experiences_params.each_pair do |index, attributes|
                            error_prefix = "hotel.hotel_experiences.#{index}"

                            hotel.hotel_experiences.create!(attributes)
                        end

                        hotel_dog_acceptances_params.each_pair do |index, attributes|
                            error_prefix = "hotel.hotel_dog_acceptances.#{index}"

                            hotel.hotel_dog_acceptances.create!(attributes)
                        end

                        hotel_faqs_params.each_pair do |index, attributes|
                            error_prefix = "hotel.hotel_faqs.#{index}"

                            hotel.hotel_faqs.create!(attributes)
                        end

                        hotel_images_params.each_pair do |index, attributes|
                            error_prefix = "hotel.hotel_images.#{index}"

                            hotel_image = hotel.hotel_images.build(
                                attributes.except(:image)
                            )
                            uploaded_image = attributes[:image]

                            validate_uploaded_image!(hotel_image, uploaded_image)

                            hotel_image.image.attach(uploaded_image)
                            hotel_image.save!
                        end

                        error_prefix = "hotel"

                        update_published!(hotel)
                    end

                    render json: {
                        message: "宿を登録しました",
                        hotel: {
                            id: hotel.id,
                            name: hotel.name,
                            published: hotel.published
                        }
                    }, status: :created

                    rescue ActiveRecord::RecordInvalid => e
                        render json: {
                            error: "宿の登録に失敗しました",
                            errors: e.record.errors.map do |error|
                            { field: "#{error_prefix}.#{error.attribute}",
                              message: error.message}
                            end
                        },status: :unprocessable_content
                end

                private

                def validate_id_param!(payload, attribute,prefix, allow_blank: false)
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

                def published_param
                    hotel_payload.fetch(:published, false)
                end

                def update_published!(hotel)
                    case published_param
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
                            :notes]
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
                            :sort_order]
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
                            :is_primary]
                            ).fetch(
                                :hotel_images,
                                ActionController::Parameters.new)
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

                def hotel_params
                 validate_scalar_params!(
                    hotel_payload,
                    "hotel",
                    except: NESTED_ATTRIBUTES
                    )
                 validate_id_param!(
                    hotel_payload,
                    :prefecture_id,
                    "hotel"
                    )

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
            end
        end
    end
end
