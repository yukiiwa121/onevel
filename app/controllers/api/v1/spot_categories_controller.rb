class Api::V1::SpotCategoriesController < ApplicationController
    def index
        spot_categories = SpotCategory.order(:sort_order, :id)

        render json: {
            spot_categories: spot_categories.as_json(
                only: %i[
                    id
                    name
                    slug
                    icon
                    color
                    sort_order
                ]
            )
        }, status: :ok
    end
end
