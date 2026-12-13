module Api
    module V1
        module Admin
            class HotelsController < BaseController
                def create
                    hotel = Hotel.new(hotel_params)
                    error_prefix = "hotel"

                    Hotel.transaction do
                        hotel.save!

                        hotel_experiences_params.each_pair do |index, attributes|
                            error_prefix = "hotel.hotel_experiences.#{index}"

                            hotel.hotel_experiences.create!(attributes)
                        end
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

                def hotel_experiences_params
                    experiences = params.require(:hotel)[:hotel_experiences]

                    return ActionController::Parameters.new if experiences.nil?

                    unless experiences.is_a?(ActionController::Parameters)
                        raise ActionController::BadRequest,
                                "体験カテゴリーの送信形式が正しくありません "
                    end

                    experiences.each_pair do |index, attributes|
                        unless index.match?(/\A[0-9]+\z/) &&
                            attributes.is_a?(ActionController::Parameters)
                         raise ActionController::BadRequest,
                            "体験カテゴリーのデータ形式が正しくありません"
                        end
                    end

                    params.require(:hotel).permit(
                        hotel_experiences: [
                            :experience_id,
                            :description
                        ]).fetch(
                            :hotel_experiences,
                            ActionController::Parameters.new
                            )
                end

                def hotel_params
                 params.require(:hotel).permit(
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
