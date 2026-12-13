module Api
    module V1
        module Admin
            class HotelsController < BaseController
                def create
                    hotel = Hotel.new(hotel_params)

                    if hotel.save
                    render json: {
                        message: "宿を登録しました",
                        hotel: {
                            id: hotel.id,
                            name: hotel.name,
                            published: hotel.published
                        }
                    }, status: :created
                    else
                        render json: {
                            error: "宿の登録に失敗しました",
                            errors: hotel.errors.map do |error|
                            { field: "hotel.#{error.attribute}",
                              message: error.message}
                            end
                        },status: :unprocessable_content
                        end
                    end

                    private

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
