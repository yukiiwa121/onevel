class Api::V1::PrefecturesController < ApplicationController
    def index
        prefectures = Prefecture.order(:region, :id)

        render json: {
            prefectures: prefectures.as_json(
                only: [ :id, :name, :region ])
            }, status: :ok
    end
end
